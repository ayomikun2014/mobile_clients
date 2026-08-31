import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

serve(async (req) => {
  try {
    const payload = await req.json()
    const record = payload.record || payload

    const userId = record.user_id
    const title = record.title
    const body = record.body
    const data = record.data || {}

    if (!userId || !title) {
      return new Response(JSON.stringify({ error: "Missing required parameters: user_id or title" }), {
        headers: { "Content-Type": "application/json" },
        status: 400,
      })
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? ""
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    const firebaseServerKey = Deno.env.get("FIREBASE_SERVER_KEY")

    const supabase = createClient(supabaseUrl, supabaseServiceKey)

    // Lookup recipient's fcm_token from public.users table
    const { data: user, error: userError } = await supabase
      .from("users")
      .select("fcm_token")
      .eq("id", userId)
      .single()

    if (userError || !user?.fcm_token) {
      return new Response(
        JSON.stringify({ message: "No FCM token found for user", userId }),
        { headers: { "Content-Type": "application/json" }, status: 200 }
      )
    }

    if (!firebaseServerKey) {
      return new Response(
        JSON.stringify({ error: "FIREBASE_SERVER_KEY is not set in secrets" }),
        { headers: { "Content-Type": "application/json" }, status: 500 }
      )
    }

    // Send push notification payload to FCM
    const fcmRes = await fetch("https://fcm.googleapis.com/fcm/send", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `key=${firebaseServerKey}`,
      },
      body: JSON.stringify({
        to: user.fcm_token,
        notification: {
          title: title,
          body: body,
          sound: "default",
        },
        data: {
          type: record.type,
          referenceId: record.reference_id,
          ...data,
        },
        priority: "high",
      }),
    })

    const fcmResult = await fcmRes.json()

    return new Response(JSON.stringify({ success: true, fcmResult }), {
      headers: { "Content-Type": "application/json" },
      status: 200,
    })
  } catch (err) {
    return new Response(JSON.stringify({ error: err.message }), {
      headers: { "Content-Type": "application/json" },
      status: 500,
    })
  }
})
