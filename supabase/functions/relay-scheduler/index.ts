
import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// CORS headers to allow requests from any origin
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  // This is needed if you're planning to invoke your function from a browser.
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    // Create a Supabase client with the service role key to bypass RLS.
    const supabaseAdmin = createClient(
      // Supabase API URL - env var exported by default.
      Deno.env.get("SUPABASE_URL") ?? "",
      // Supabase API SERVICE ROLE KEY - env var exported by default.
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );

    // Get the current time in UTC to match Supabase's timezone
    const now = new Date();
    const dayOfWeek = [
      "Sunday",
      "Monday",
      "Tuesday",
      "Wednesday",
      "Thursday",
      "Friday",
      "Saturday",
    ][now.getUTCDay()];
    
    // Format time as HH:MM:00
    const currentTime = 
      `${String(now.getUTCHours()).padStart(2, "0")}:${String(now.getUTCMinutes()).padStart(2, "0")}:00`;

    // Fetch rules that match the current day and time
    const { data: rules, error: rulesError } = await supabaseAdmin
      .from("automation_rules")
      .select("*")
      .like("days", `%${dayOfWeek}%`) // Check if the current day is in the days array
      .eq("time", currentTime);

    if (rulesError) {
      throw rulesError;
    }

    if (!rules || rules.length === 0) {
      return new Response(JSON.stringify({ message: "No rules to execute at this time." }), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 200,
      });
    }

    // Prepare a dynamic update object for the relay_control table
    const relayUpdate = {};
    let needsUpdate = false;

    for (const rule of rules) {
      const channelField = `channel_${rule.channel_number}`;
      relayUpdate[channelField] = rule.action; // true for ON, false for OFF
      needsUpdate = true;
    }
    
    // If there are rules to execute, update the single relay state row
    if (needsUpdate) {
      const { error: upsertError } = await supabaseAdmin
        .from("relay_control")
        .update(relayUpdate)
        .eq('id', 1); // Assuming we always update the single row with id=1

      if (upsertError) {
        throw upsertError;
      }
    }
    
    return new Response(JSON.stringify({ message: `Successfully executed ${rules.length} rules.` }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
      status: 200,
    });
  } catch (error) {
    console.error('Function "relay-scheduler" error:', error); // Corrected this line
    return new Response(JSON.stringify({ error: error.message }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
      status: 400,
    });
  }
});
