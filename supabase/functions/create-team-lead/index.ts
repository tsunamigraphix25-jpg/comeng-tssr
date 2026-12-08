import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: cors });
  }

  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), {
      status,
      headers: { ...cors, "Content-Type": "application/json" },
    });

  try {
    if (req.method !== "POST") {
      return json({ error: "Method not allowed" }, 405);
    }

    const authorization = req.headers.get("Authorization");
    if (!authorization?.startsWith("Bearer ")) {
      return json({ error: "Authentication required" }, 401);
    }

    const url = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!url || !anonKey || !serviceRoleKey) {
      console.error("create-team-lead: required Supabase environment configuration is missing");
      return json({ error: "Team Lead creation is temporarily unavailable. Server configuration is incomplete." }, 500);
    }

    // Verify the caller's JWT, then read only their own profile through the
    // authenticated client. The profile_read RLS policy permits this row.
    // This avoids using the service-role client for an authorization check.
    const caller = createClient(url, anonKey, {
      global: { headers: { Authorization: authorization } },
      auth: {
        persistSession: false,
        autoRefreshToken: false,
        detectSessionInUrl: false,
      },
    });

    const { data: authData, error: userError } = await caller.auth.getUser();
    const user = authData.user;

    if (userError || !user) {
      return json({ error: "Your session is invalid or has expired. Sign in again." }, 401);
    }

    const { data: profile, error: profileError } = await caller
      .from("profiles")
      .select("role, active")
      .eq("id", user.id)
      .single();

    if (profileError) {
      console.error("create-team-lead: caller profile verification failed", {
        code: profileError.code,
      });
      return json({ error: "Could not verify your administrator profile. Please refresh and sign in again." }, 500);
    }

    if (!profile?.active || profile.role !== "master_admin") {
      return json({ error: "Only active Master Admins can create Team Lead accounts." }, 403);
    }

    // The service-role client is used only for the privileged account and
    // profile operations after the caller has passed the Master Admin check.
    const admin = createClient(url, serviceRoleKey, {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
        detectSessionInUrl: false,
      },
    });

    const body = await req.json();
    const full_name = typeof body.full_name === "string" ? body.full_name.trim() : "";
    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
    const password = typeof body.password === "string" ? body.password : "";
    const team_id = typeof body.team_id === "string" ? body.team_id : "";

    if (full_name.length < 2 || full_name.length > 120) {
      return json({ error: "Enter a valid full name." }, 400);
    }
    if (!/^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$/.test(email) || email.length > 254) {
      return json({ error: "Enter a valid email address." }, 400);
    }
    if (password.length < 12 || password.length > 128) {
      return json({ error: "Password must be between 12 and 128 characters." }, 400);
    }
    if (!team_id) {
      return json({ error: "Select an existing team." }, 400);
    }

    const { data: team, error: teamError } = await admin
      .from("teams")
      .select("id, active")
      .eq("id", team_id)
      .single();

    if (teamError || !team?.active) {
      return json({ error: "The selected team does not exist or is inactive." }, 400);
    }

    const { data: existing, error: existingError } = await admin
      .from("profiles")
      .select("id")
      .ilike("email", email)
      .maybeSingle();

    if (existingError) {
      console.error("create-team-lead: duplicate profile check failed", {
        code: existingError.code,
      });
      return json({ error: "Could not verify whether this email is already registered." }, 500);
    }
    if (existing) {
      return json({ error: "A profile already exists for this email address." }, 409);
    }

    const { data: created, error: createError } = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: { full_name },
    });

    if (createError || !created.user) {
      console.error("create-team-lead: Auth user creation failed", {
        message: createError?.message ?? "No user returned",
      });
      return json({ error: createError?.message || "Could not create Auth account." }, 400);
    }

    const { error: profileInsertError } = await admin.from("profiles").insert({
      id: created.user.id,
      full_name,
      email,
      role: "team_lead",
      team_id,
      active: true,
    });

    if (profileInsertError) {
      const { error: rollbackError } = await admin.auth.admin.deleteUser(created.user.id);
      if (rollbackError) {
        console.error("create-team-lead: Auth rollback failed", {
          code: rollbackError.status,
        });
      }
      console.error("create-team-lead: profile insert failed", {
        code: profileInsertError.code,
      });
      return json({ error: "Profile setup failed. The account creation was rolled back where possible." }, 500);
    }

    const { error: auditError } = await admin.from("audit_events").insert({
      actor_id: user.id,
      event_type: "team_lead_created",
      details: { team_lead_id: created.user.id, email, team_id },
    });

    if (auditError) {
      // Account creation has succeeded; log the audit failure for follow-up
      // rather than reporting a failed creation that would invite duplicates.
      console.error("create-team-lead: audit event insert failed", {
        code: auditError.code,
      });
    }

    return json({
      success: true,
      message: "Team Lead account created. Give the login credentials to the Team Lead securely.",
      user_id: created.user.id,
    });
  } catch (error) {
    console.error("create-team-lead: unexpected error", error);
    return json({ error: "An unexpected error occurred while creating the Team Lead account." }, 500);
  }
});
