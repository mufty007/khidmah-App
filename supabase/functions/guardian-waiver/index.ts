// guardian-waiver: student requests a parent signature, parent signs from email.
//
// POST { action: "request", waiver_id, student_name, guardian_email }
//   Authorization: Bearer <student access token>
// GET  ?token=...
//   Public HTML page for the parent.
// POST form token, guardian_name, student_name, authorized=yes
//   Parent authorizes the waiver.
//
// Deploy with JWT verification off. The request action checks the student JWT
// itself, and the parent page is authorized by the email token.
//   supabase functions deploy guardian-waiver --no-verify-jwt --remote=asyiroquvrvbixhnxwbx
//
// Secrets: SMTP2GO_API_KEY. SUPABASE_URL, SUPABASE_ANON_KEY and
// SUPABASE_SERVICE_ROLE_KEY are provided automatically.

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
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

const html = (body: string, status = 200) =>
  new Response(body, {
    status,
    headers: { ...corsHeaders, "Content-Type": "text/html; charset=utf-8" },
  });

function escapeHtml(value: string): string {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function normalizeName(value: string): string {
  return value.trim().replace(/\s+/g, " ").toLowerCase();
}

function validEmail(value: string): boolean {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value);
}

async function sha256(value: string): Promise<string> {
  const bytes = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(value),
  );
  return Array.from(new Uint8Array(bytes))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function newToken(): string {
  const bytes = new Uint8Array(32);
  crypto.getRandomValues(bytes);
  return Array.from(bytes)
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

async function sendEmail(to: string, subject: string, htmlBody: string, text: string) {
  const apiKey = Deno.env.get("SMTP2GO_API_KEY");
  if (!apiKey) throw new Error("Email is not configured");
  const response = await fetch("https://api.smtp2go.com/v3/email/send", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      api_key: apiKey,
      to: [to],
      sender: "Khidmah <noreply@khidmahapp.com>",
      subject,
      html_body: htmlBody,
      text_body: text,
    }),
  });
  const result = await response.json();
  if (!response.ok || result?.data?.error) {
    throw new Error(result?.data?.error || "Could not send the parent email");
  }
}

async function studentFromRequest(req: Request) {
  const authHeader = req.headers.get("Authorization") ?? "";
  const token = authHeader.replace("Bearer ", "").trim();
  if (!token) return null;
  const { data, error } = await admin.auth.getUser(token);
  if (error || !data.user) return null;
  const { data: profile } = await admin
    .from("profiles")
    .select("id, full_name, email, user_id")
    .eq("user_id", data.user.id)
    .maybeSingle();
  if (!profile) return null;
  const { data: volunteer } = await admin
    .from("volunteer_profiles")
    .select("id")
    .eq("profile_id", profile.id)
    .maybeSingle();
  if (!volunteer) return null;
  return {
    userId: data.user.id as string,
    email: ((profile.email as string | null) ?? data.user.email ?? "").toLowerCase(),
    fullName: (profile.full_name as string | null) ?? "",
    volunteerProfileId: volunteer.id as string,
  };
}

async function loadRequest(token: string) {
  const tokenHash = await sha256(token);
  const { data } = await admin
    .from("waiver_guardian_requests")
    .select(
      "id, waiver_id, waiver_version, organization_id, volunteer_profile_id, student_name, guardian_email, status, expires_at",
    )
    .eq("token_hash", tokenHash)
    .maybeSingle();
  return data;
}

function page(opts: {
  title: string;
  body: string;
  token?: string;
  studentName?: string;
  error?: string;
  done?: boolean;
}) {
  const form = opts.token && !opts.done
    ? `<form method="post" action="?token=${encodeURIComponent(opts.token)}">
        <input type="hidden" name="token" value="${escapeHtml(opts.token)}" />
        <label>Your full name
          <input name="guardian_name" required autocomplete="name" />
        </label>
        <label>Student name
          <input name="student_name" required value="${escapeHtml(opts.studentName ?? "")}" />
        </label>
        <label class="check">
          <input type="checkbox" name="authorized" value="yes" required />
          I am the parent or guardian, I have read this waiver, and I authorize it.
        </label>
        <button type="submit">Authorize and submit</button>
      </form>`
    : "";
  return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>${escapeHtml(opts.title)}</title>
  <style>
    body { margin: 0; font-family: Georgia, serif; background: #f6f1e8; color: #1d1830; }
    main { max-width: 640px; margin: 0 auto; padding: 28px 18px 48px; }
    h1 { font-size: 28px; margin: 0 0 8px; }
    .card { background: white; border-radius: 18px; padding: 18px; margin-top: 16px; line-height: 1.5; }
    label { display: block; margin: 14px 0 6px; font-family: sans-serif; font-size: 14px; }
    input[type=text], input:not([type]) { width: 100%; box-sizing: border-box; padding: 12px; border-radius: 12px; border: 1px solid #ddd4c6; font-size: 16px; }
    .check { display: flex; gap: 10px; align-items: flex-start; }
    button { margin-top: 18px; width: 100%; border: 0; border-radius: 14px; padding: 14px; background: #1d1830; color: white; font-size: 16px; }
    .error { color: #9b2c4a; }
    .ok { color: #1f7a4d; }
  </style>
</head>
<body>
  <main>
    <h1>${escapeHtml(opts.title)}</h1>
    ${opts.error ? `<p class="error">${escapeHtml(opts.error)}</p>` : ""}
    ${opts.done ? `<p class="ok">This waiver is signed. You can close this page.</p>` : ""}
    <div class="card">${opts.body}</div>
    ${form}
  </main>
</body>
</html>`;
}

async function waiverBody(waiverId: string) {
  const { data } = await admin
    .from("waivers")
    .select("title, body, version, organization_id, expiry_months, requires_guardian, is_active")
    .eq("id", waiverId)
    .maybeSingle();
  return data;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  const url = new URL(req.url);

  try {
    if (req.method === "GET") {
      const token = url.searchParams.get("token") ?? "";
      if (!token) return html(page({ title: "Waiver link", body: "This link is missing its code.", error: "Ask the student to send the waiver again." }), 400);
      const request = await loadRequest(token);
      if (!request) return html(page({ title: "Waiver link", body: "This link is not valid.", error: "Ask the student to send the waiver again." }), 404);
      if (request.status === "signed") {
        return html(page({ title: "Waiver signed", body: "A parent or guardian already authorized this waiver.", done: true }));
      }
      if (request.status !== "pending" || new Date(request.expires_at) < new Date()) {
        return html(page({ title: "Waiver link expired", body: "This link is no longer open.", error: "Ask the student to send a new link." }), 410);
      }
      const waiver = await waiverBody(request.waiver_id);
      if (!waiver || waiver.is_active === false) {
        return html(page({ title: "Waiver unavailable", body: "This waiver is no longer active." }), 404);
      }
      return html(page({
        title: waiver.title,
        body: `<p>Please review this waiver for <strong>${escapeHtml(request.student_name)}</strong>.</p><div>${waiver.body}</div>`,
        token,
        studentName: request.student_name,
      }));
    }

    const contentType = req.headers.get("content-type") ?? "";
    if (contentType.includes("application/json")) {
      const student = await studentFromRequest(req);
      if (!student) return json({ error: "Sign in to send this waiver." }, 401);
      const payload = await req.json();
      if (payload?.action !== "request") return json({ error: "Unknown action." }, 400);

      const waiverId = String(payload.waiver_id ?? "");
      const studentName = String(payload.student_name ?? "").trim();
      const guardianEmail = String(payload.guardian_email ?? "").trim().toLowerCase();
      if (!waiverId || !studentName) return json({ error: "Enter the student name." }, 400);
      if (!validEmail(guardianEmail)) return json({ error: "Enter a valid parent or guardian email." }, 400);
      if (guardianEmail === student.email) {
        return json({ error: "Use the parent or guardian email, not the student email." }, 400);
      }

      const waiver = await waiverBody(waiverId);
      if (!waiver || waiver.is_active === false) return json({ error: "This waiver is not available." }, 404);
      if (!waiver.requires_guardian) return json({ error: "This waiver does not need a parent signature." }, 400);

      const { data: membership } = await admin
        .from("organization_volunteers")
        .select("id")
        .eq("volunteer_profile_id", student.volunteerProfileId)
        .eq("organization_id", waiver.organization_id)
        .eq("status", "active")
        .maybeSingle();
      if (!membership) return json({ error: "You are not an active volunteer in this organization." }, 403);

      const { data: existing } = await admin
        .from("waiver_signatures")
        .select("id, expires_at")
        .eq("volunteer_profile_id", student.volunteerProfileId)
        .eq("waiver_id", waiverId)
        .eq("waiver_version", waiver.version)
        .maybeSingle();
      if (existing && (!existing.expires_at || new Date(existing.expires_at) > new Date())) {
        return json({ error: "This waiver is already signed." }, 409);
      }

      await admin
        .from("waiver_guardian_requests")
        .update({ status: "cancelled" })
        .eq("volunteer_profile_id", student.volunteerProfileId)
        .eq("waiver_id", waiverId)
        .eq("status", "pending");

      const token = newToken();
      const expiresAt = new Date(Date.now() + 14 * 24 * 60 * 60 * 1000).toISOString();
      const { error: insertError } = await admin.from("waiver_guardian_requests").insert({
        waiver_id: waiverId,
        waiver_version: waiver.version,
        organization_id: waiver.organization_id,
        volunteer_profile_id: student.volunteerProfileId,
        student_name: studentName,
        guardian_email: guardianEmail,
        token_hash: await sha256(token),
        status: "pending",
        expires_at: expiresAt,
      });
      if (insertError) throw insertError;

      const link = `${Deno.env.get("SUPABASE_URL")}/functions/v1/guardian-waiver?token=${token}`;
      const subject = `Please sign: ${waiver.title}`;
      const text = `${studentName} asked you to review and authorize a volunteer waiver.\n\nOpen this link, confirm your name and the student name, then authorize it:\n${link}\n\nThis link expires in 14 days.`;
      const htmlBody = `<p>${escapeHtml(studentName)} asked you to review and authorize a volunteer waiver.</p>
        <p><a href="${link}">Review and authorize the waiver</a></p>
        <p>On that page, confirm your name and the student name, then submit. The link expires in 14 days.</p>`;
      await sendEmail(guardianEmail, subject, htmlBody, text);

      return json({ ok: true, guardian_email: guardianEmail });
    }

    // Parent form submit.
    const form = await req.formData();
    const token = String(form.get("token") ?? url.searchParams.get("token") ?? "");
    const guardianName = String(form.get("guardian_name") ?? "").trim();
    const typedStudent = String(form.get("student_name") ?? "").trim();
    const authorized = String(form.get("authorized") ?? "") === "yes";
    const request = token ? await loadRequest(token) : null;
    if (!request) {
      return html(page({ title: "Waiver link", body: "This link is not valid.", error: "Ask the student to send the waiver again." }), 404);
    }
    const waiver = await waiverBody(request.waiver_id);
    const body = waiver
      ? `<p>Please review this waiver for <strong>${escapeHtml(request.student_name)}</strong>.</p><div>${waiver.body}</div>`
      : "This waiver is no longer available.";

    if (request.status === "signed") {
      return html(page({ title: waiver?.title ?? "Waiver", body, done: true }));
    }
    if (request.status !== "pending" || new Date(request.expires_at) < new Date()) {
      return html(page({ title: "Waiver link expired", body, error: "Ask the student to send a new link." }), 410);
    }
    if (!guardianName || !typedStudent || !authorized) {
      return html(page({
        title: waiver?.title ?? "Waiver",
        body,
        token,
        studentName: request.student_name,
        error: "Enter your name, the student name, and authorize the waiver.",
      }), 400);
    }
    if (normalizeName(typedStudent) !== normalizeName(request.student_name)) {
      return html(page({
        title: waiver?.title ?? "Waiver",
        body,
        token,
        studentName: request.student_name,
        error: "The student name does not match the request.",
      }), 400);
    }
    if (!waiver || waiver.version !== request.waiver_version) {
      return html(page({ title: "Waiver updated", body: "This waiver changed. Ask the student to send a new link." }), 409);
    }

    let expires: string | null = null;
    if (waiver.expiry_months && waiver.expiry_months > 0) {
      expires = new Date(Date.now() + waiver.expiry_months * 30 * 24 * 60 * 60 * 1000).toISOString();
    }

    const { error: signError } = await admin.from("waiver_signatures").insert({
      waiver_id: request.waiver_id,
      waiver_version: request.waiver_version,
      organization_id: request.organization_id,
      volunteer_profile_id: request.volunteer_profile_id,
      signed_name: request.student_name,
      guardian_name: guardianName,
      expires_at: expires,
      user_agent: "Khidmah guardian email link",
    });
    if (signError && signError.code !== "23505") throw signError;

    await admin
      .from("waiver_guardian_requests")
      .update({
        status: "signed",
        signed_at: new Date().toISOString(),
        guardian_name: guardianName,
      })
      .eq("id", request.id);

    const { data: volunteer } = await admin
      .from("volunteer_profiles")
      .select("profile_id")
      .eq("id", request.volunteer_profile_id)
      .maybeSingle();
    if (volunteer?.profile_id) {
      const { data: profile } = await admin
        .from("profiles")
        .select("user_id, full_name")
        .eq("id", volunteer.profile_id)
        .maybeSingle();
      if (profile?.user_id) {
        await admin.from("notifications").insert({
          user_id: profile.user_id,
          organization_id: request.organization_id,
          type: "waiver_signed",
          title: "Parent signed your waiver",
          message: `${guardianName} authorized ${waiver.title}.`,
          link: "/volunteer/profile/onboarding",
        });
      }
    }

    const { data: staff } = await admin
      .from("user_roles")
      .select("user_id, role")
      .eq("organization_id", request.organization_id)
      .in("role", ["admin", "coordinator"]);
    for (const person of staff ?? []) {
      await admin.from("notifications").insert({
        user_id: person.user_id,
        organization_id: request.organization_id,
        type: "waiver_signed",
        title: "Guardian waiver signed",
        message: `${guardianName} authorized ${waiver.title} for ${request.student_name}.`,
        link: person.role === "coordinator" ? "/coordinator/onboarding" : "/admin/onboarding",
      });
    }

    return html(page({
      title: waiver.title,
      body: "Thank you. The waiver is now signed.",
      done: true,
    }));
  } catch (error) {
    console.error(error);
    if ((req.headers.get("content-type") ?? "").includes("application/json")) {
      return json({ error: error instanceof Error ? error.message : "Could not complete that request." }, 500);
    }
    return html(page({
      title: "Waiver",
      body: "Something went wrong. Please try the link again.",
      error: "Could not save the signature.",
    }), 500);
  }
});
