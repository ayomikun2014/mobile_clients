// Supabase Edge Function: send-push
//
// Called by the trigger on public.notifications (see docs/SUPABASE_SCHEMA.sql).
// Looks up every device the user has registered — ArtisanHub and ArtisanLink
// are separate Android packages with separate tokens — and forwards the
// notification to FCM.
//
// Deploy:
//   supabase functions deploy send-push --no-verify-jwt
//
// Secrets it needs:
//   supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat service-account.json)"
//
// The legacy FCM endpoint (fcm.googleapis.com/fcm/send with a server key) was
// shut down in 2024, so this uses HTTP v1, which needs an OAuth2 access token
// minted from the service account.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

interface NotificationPayload {
  user_id: string;
  title: string;
  body: string;
  type?: string;
  reference_id?: string | null;
  data?: Record<string, unknown>;
}

interface ServiceAccount {
  client_email: string;
  private_key: string;
  project_id: string;
}

// ---------------------------------------------------------------- OAuth2

let cachedToken: { value: string; expiresAt: number } | null = null;

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const body = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  const raw = atob(body);
  const buffer = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) buffer[i] = raw.charCodeAt(i);
  return buffer.buffer;
}

function base64url(input: string | Uint8Array): string {
  const bytes = typeof input === "string"
    ? new TextEncoder().encode(input)
    : input;
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

async function getAccessToken(account: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  // Reuse until a minute before expiry, so a burst of notifications does not
  // mint a token each time.
  if (cachedToken && cachedToken.expiresAt > now + 60) return cachedToken.value;

  const header = { alg: "RS256", typ: "JWT" };
  const claims = {
    iss: account.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  };

  const unsigned = `${base64url(JSON.stringify(header))}.${
    base64url(JSON.stringify(claims))
  }`;

  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(account.private_key),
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

  const assertion = `${unsigned}.${base64url(signature)}`;

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });

  if (!res.ok) {
    throw new Error(`Token exchange failed: ${res.status} ${await res.text()}`);
  }

  const json = await res.json();
  cachedToken = {
    value: json.access_token,
    expiresAt: now + (json.expires_in ?? 3600),
  };
  return cachedToken.value;
}

// ------------------------------------------------------------------ send

Deno.serve(async (req) => {
  try {
    const payload = (await req.json()) as NotificationPayload;
    if (!payload?.user_id) {
      return new Response(JSON.stringify({ error: "user_id is required" }), {
        status: 400,
        headers: { "Content-Type": "application/json" },
      });
    }

    const rawAccount = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
    if (!rawAccount) throw new Error("FIREBASE_SERVICE_ACCOUNT is not set");
    const account = JSON.parse(rawAccount) as ServiceAccount;

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    // Every install this person is signed into, across both apps. The channel
    // id differs per app, so the app name travels with the token.
    const { data: devices } = await supabase
      .from("user_devices")
      .select("token, app")
      .eq("user_id", payload.user_id);

    let targets = (devices ?? []) as Array<{ token: string; app: string }>;

    // Fall back to the single-token column for accounts that registered before
    // user_devices existed.
    if (targets.length === 0) {
      const { data: user } = await supabase
        .from("users")
        .select("fcm_token")
        .eq("id", payload.user_id)
        .maybeSingle();
      if (user?.fcm_token) {
        targets = [{ token: user.fcm_token, app: "artisanhub" }];
      }
    }

    if (targets.length === 0) {
      return new Response(
        JSON.stringify({ sent: 0, reason: "no registered devices" }),
        { headers: { "Content-Type": "application/json" } },
      );
    }

    const accessToken = await getAccessToken(account);
    const endpoint =
      `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`;

    // FCM data values must all be strings.
    const data: Record<string, string> = {
      type: String(payload.type ?? ""),
      referenceId: String(payload.reference_id ?? ""),
      click_action: "FLUTTER_NOTIFICATION_CLICK",
    };
    for (const [k, v] of Object.entries(payload.data ?? {})) {
      data[k] = typeof v === "string" ? v : JSON.stringify(v);
    }

    // Must match the channel each app creates on the device.
    const channelFor = (app: string) =>
      app === "artisanlink" ? "artisanlink_default" : "artisan_hub_notifications";

    const results = await Promise.all(targets.map(async ({ token, app }) => {
      const res = await fetch(endpoint, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token,
            notification: { title: payload.title, body: payload.body },
            data,
            android: {
              priority: "HIGH",
              notification: { channel_id: channelFor(app) },
            },
          },
        }),
      });

      if (res.ok) return { token, ok: true };

      const text = await res.text();
      // 404/UNREGISTERED means the app was uninstalled or the token rotated —
      // drop it so it is not retried forever.
      if (res.status === 404 || text.includes("UNREGISTERED")) {
        await supabase.from("user_devices").delete().eq("token", token);
      }
      return { token, ok: false, status: res.status, error: text };
    }));

    const sent = results.filter((r) => r.ok).length;
    return new Response(
      JSON.stringify({ sent, failed: results.length - sent, results }),
      { headers: { "Content-Type": "application/json" } },
    );
  } catch (e) {
    console.error("send-push failed", e);
    return new Response(JSON.stringify({ error: String(e) }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
});
