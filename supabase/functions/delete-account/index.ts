// delete-account: permanently deletes the signed-in user's Khidmah account.
//
// Google Play requires apps that let people create an account to also let
// them delete it from inside the app. The volunteer app calls this from
// Settings -> Delete account:
//   POST (no body)   Authorization: Bearer <the user's access token>
//
// What it does, in order:
//   1. Scrubs personal details from the profile (name, phone, birthday,
//      emergency contact, photo, preferences) and clears volunteer skills.
//   2. Deletes the user's profile photo and the photos they sent in chats.
//   3. Removes the user's registered phones (push tokens).
//   4. Deletes the login (auth.users). Rows that reference the user with
//      ON DELETE CASCADE go with it. If the database refuses because some
//      record must be kept (e.g. hours an organization relies on), the login
//      is soft-deleted instead: the email is freed, every sign-in method is
//      removed and the account can never be signed into again, while the
//      already-anonymised records stay for the organization.
//
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided automatically.
// Deploy with JWT verification on (the default):
//   supabase functions deploy delete-account

import { createClient } from "npm:@supabase/supabase-js@2";

const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

/** Runs one clean-up step; a failure is logged and never stops the rest. */
async function step(name: string, run: () => Promise<unknown>) {
  try {
    await run();
  } catch (e) {
    console.warn(`delete-account: ${name} failed:`, e);
  }
}

/** Throws if a Supabase query result carries an error. */
function check<T extends { error: unknown }>(result: T): T {
  if (result.error) throw result.error;
  return result;
}

async function removeFiles(bucket: string, paths: string[]) {
  for (let i = 0; i < paths.length; i += 100) {
    check(await admin.storage.from(bucket).remove(paths.slice(i, i + 100)));
  }
}

/** Every file in [bucket]/[folder] whose name starts with [prefix]. */
async function listFiles(bucket: string, folder: string, prefix = "") {
  const paths: string[] = [];
  for (let offset = 0;; offset += 1000) {
    const { data, error } = await admin.storage
      .from(bucket)
      .list(folder, { limit: 1000, offset, search: prefix || undefined });
    if (error) throw error;
    for (const f of data ?? []) {
      if (f.id && f.name.startsWith(prefix)) paths.push(`${folder}/${f.name}`);
    }
    if (!data || data.length < 1000) break;
  }
  return paths;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "method not allowed" }, 405);

  const jwt = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  if (!jwt) return json({ error: "not signed in" }, 401);
  const { data: auth, error: authError } = await admin.auth.getUser(jwt);
  const user = auth?.user;
  if (authError || !user) return json({ error: "not signed in" }, 401);
  const uid = user.id;

  // 1. Personal details. Columns the app knows about; anything NOT NULL gets
  // a neutral value instead of null.
  await step("profile", async () => {
    const scrubbed = {
      full_name: "Deleted volunteer",
      phone: null,
      gender: null,
      date_of_birth: null,
      emergency_contact_name: null,
      emergency_contact_phone: null,
      avatar_url: null,
      notification_preferences: {},
    };
    const { error } = await admin
      .from("profiles")
      .update({ ...scrubbed, email: `deleted-${uid}@deleted.invalid` })
      .eq("user_id", uid);
    // Some deployments don't let email change here; keep the rest.
    if (error) {
      check(await admin.from("profiles").update(scrubbed).eq("user_id", uid));
    }
  });

  await step("volunteer profile", async () => {
    const { data: profile } = check(
      await admin.from("profiles").select("id").eq("user_id", uid).maybeSingle(),
    );
    if (!profile) return;
    check(
      await admin
        .from("volunteer_profiles")
        .update({ skills: [] })
        .eq("profile_id", profile.id),
    );
  });

  // 2. Photos: avatars/<uid>/* and chat-attachments/<conversation>/<uid>-*.
  await step("avatar files", async () => {
    await removeFiles("avatars", await listFiles("avatars", uid));
  });

  await step("chat photos", async () => {
    const { data: rows } = check(
      await admin
        .from("conversation_participants")
        .select("conversation_id")
        .eq("user_id", uid),
    );
    const conversations = [
      ...new Set((rows ?? []).map((r) => String(r.conversation_id))),
    ];
    for (const c of conversations) {
      await removeFiles(
        "chat-attachments",
        await listFiles("chat-attachments", c, `${uid}-`),
      );
    }
  });

  // 3. Phones registered for push.
  await step("push devices", async () => {
    check(await admin.from("push_devices").delete().eq("user_id", uid));
  });

  // 4. The login itself.
  const hard = await admin.auth.admin.deleteUser(uid);
  if (!hard.error) return json({ deleted: true, mode: "deleted" });

  console.warn("delete-account: hard delete refused, soft-deleting:", hard.error);
  const soft = await admin.auth.admin.deleteUser(uid, true);
  if (!soft.error) return json({ deleted: true, mode: "anonymised" });

  console.error("delete-account: soft delete failed:", soft.error);
  return json({ error: "could not delete account" }, 500);
});
