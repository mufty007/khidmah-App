// send-fcm-push: delivers one row of public.notifications to the recipient's
// phones through Firebase Cloud Messaging (HTTP v1).
//
// Called only by the notifications_dispatch_mobile_push trigger (see
// supabase/migrations/20261213010000_mobile_push.sql) with
//   POST { "notification_id": "<uuid>" }   header x-push-secret: <vault secret>
//
// Secrets (Supabase -> Edge Functions -> Secrets):
//   FCM_SERVICE_ACCOUNT  the Firebase service-account JSON (raw or base64)
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided automatically.
//
// Deploy with JWT verification off (the trigger authenticates with the secret):
//   supabase functions deploy send-fcm-push --no-verify-jwt

import { createClient } from "npm:@supabase/supabase-js@2";

const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });

// ------------------------------------------------------------ Google auth --

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

let serviceAccount: ServiceAccount | null = null;
function loadServiceAccount(): ServiceAccount {
  if (serviceAccount) return serviceAccount;
  const raw = Deno.env.get("FCM_SERVICE_ACCOUNT")?.trim();
  if (!raw) throw new Error("FCM_SERVICE_ACCOUNT secret is not set");
  const text = raw.startsWith("{") ? raw : atob(raw);
  const parsed = JSON.parse(text) as ServiceAccount;
  if (!parsed.project_id || !parsed.client_email || !parsed.private_key) {
    throw new Error("FCM_SERVICE_ACCOUNT is not a Firebase service-account JSON");
  }
  serviceAccount = parsed;
  return parsed;
}

function base64url(input: Uint8Array | string): string {
  const bytes = typeof input === "string"
    ? new TextEncoder().encode(input)
    : input;
  let bin = "";
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

let accessToken: { value: string; expiresAt: number } | null = null;

async function googleAccessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (accessToken && accessToken.expiresAt - 120 > now) return accessToken.value;

  const header = base64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = base64url(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const unsigned = `${header}.${claims}`;

  const pem = sa.private_key
    .replace(/-----[^-]+-----/g, "")
    .replace(/\\n/g, "")
    .replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = new Uint8Array(
    await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      key,
      new TextEncoder().encode(unsigned),
    ),
  );

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${unsigned}.${base64url(signature)}`,
    }),
  });
  if (!res.ok) {
    throw new Error(`Google token exchange failed: ${res.status} ${await res.text()}`);
  }
  const body = await res.json();
  accessToken = {
    value: body.access_token as string,
    expiresAt: now + Number(body.expires_in ?? 3600),
  };
  return accessToken.value;
}

// ------------------------------------------------------------- formatting --

function plainText(html: string, max: number): string {
  const text = html
    .replace(/<br\s*\/?>/gi, " ")
    .replace(/<[^>]*>/g, "")
    .replace(/&nbsp;/g, " ")
    .replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/\s+/g, " ")
    .trim();
  return text.length > max ? `${text.slice(0, max - 1)}…` : text;
}

/** The Settings toggle (notification_preferences key) that governs a type. */
function preferenceFor(type: string): string | null {
  const t = type.toLowerCase();
  if (t === "message" || t.includes("chat")) return "message_alerts";
  if (t.includes("reminder")) return "shift_reminders";
  if (t.includes("prayer")) return "prayer_alerts";
  if (/kudos|point|reward|badge|level|redemption/.test(t)) return "points_alerts";
  return null;
}

// ------------------------------------------------------------------ main --

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const secret = req.headers.get("x-push-secret") ?? "";
  const { data: authorized } = await admin.rpc("verify_push_dispatch_secret", {
    p_secret: secret,
  });
  if (authorized !== true) return json({ error: "Unauthorized" }, 401);

  let notificationId: string | undefined;
  try {
    notificationId = (await req.json())?.notification_id;
  } catch {
    // fall through
  }
  if (!notificationId) return json({ error: "notification_id is required" }, 400);

  const { data: n, error: nErr } = await admin
    .from("notifications")
    .select("id, user_id, type, title, message, link")
    .eq("id", notificationId)
    .maybeSingle();
  if (nErr) return json({ error: nErr.message }, 500);
  if (!n?.user_id) return json({ skipped: "notification not found" });

  // Respect the user's toggles (missing keys mean "on").
  const { data: profile } = await admin
    .from("profiles")
    .select("notification_preferences")
    .eq("user_id", n.user_id)
    .maybeSingle();
  const prefs = (profile?.notification_preferences ?? {}) as Record<string, unknown>;
  if (prefs.mobile_push === false) return json({ skipped: "push off" });
  const pref = preferenceFor(n.type ?? "");
  if (pref && prefs[pref] === false) return json({ skipped: `${pref} off` });

  const { data: devices } = await admin
    .from("push_devices")
    .select("token, platform")
    .eq("user_id", n.user_id);
  if (!devices?.length) return json({ skipped: "no devices" });

  const { count: unread } = await admin
    .from("notifications")
    .select("id", { count: "exact", head: true })
    .eq("user_id", n.user_id)
    .eq("is_read", false);

  const sa = loadServiceAccount();
  const token = await googleAccessToken(sa);
  const title = plainText(n.title ?? "Khidmah", 100) || "Khidmah";
  const body = plainText(n.message ?? "", 240);

  let sent = 0;
  const dead: string[] = [];

  await Promise.all(devices.map(async (d) => {
    const res = await fetch(
      `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${token}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token: d.token,
            notification: { title, body },
            // Data values must be strings.
            data: {
              notification_id: String(n.id),
              type: String(n.type ?? ""),
              link: String(n.link ?? ""),
            },
            android: {
              priority: "HIGH",
              notification: {
                channel_id: "khidmah_alerts",
                icon: "ic_stat_khidmah",
                color: "#FFB23E",
                default_sound: true,
              },
            },
            apns: {
              headers: { "apns-priority": "10" },
              payload: { aps: { sound: "default", badge: unread ?? 0 } },
            },
          },
        }),
      },
    );
    if (res.ok) {
      sent++;
      return;
    }
    const err = await res.json().catch(() => ({}));
    const codes: string[] = (err?.error?.details ?? [])
      .map((x: { errorCode?: string }) => x.errorCode)
      .filter(Boolean);
    if (
      res.status === 404 ||
      codes.includes("UNREGISTERED") ||
      (res.status === 400 && codes.includes("INVALID_ARGUMENT") &&
        /token/i.test(err?.error?.message ?? ""))
    ) {
      dead.push(d.token);
    } else {
      console.error(`FCM ${res.status}: ${JSON.stringify(err).slice(0, 300)}`);
    }
  }));

  if (dead.length) {
    await admin.from("push_devices").delete().in("token", dead);
  }

  return json({ sent, removed: dead.length, devices: devices.length });
});
