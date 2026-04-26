import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

const SUPABASE_URL = Deno.env.get('SUPABASE_URL') ?? ''
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
const SUPABASE_ANON_KEY = Deno.env.get('SUPABASE_ANON_KEY') ?? ''

serve(async (req) => {
  // 1. CORS Headers
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
    }})
  }

  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method Not Allowed' }), {
      status: 405,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*',
        'Allow': 'POST, OPTIONS',
      },
    })
  }

  if (!SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY || !SUPABASE_ANON_KEY) {
    console.error("[CheckAdmin] Misconfigured environment (missing required env vars)")
    return new Response(JSON.stringify({ error: 'Server misconfigured' }), {
      status: 500,
      headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' },
    })
  }

  try {
    // 2. Auth Check (Must be logged in)
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) throw new Error("Unauthorized")
      
    // Create a client with the user's JWT to verify they are who they say they are
    const supabaseClient = createClient(
      SUPABASE_URL,
      SUPABASE_ANON_KEY,
      { global: { headers: { Authorization: authHeader } } }
    )
    
    const { data: { user }, error: authError } = await supabaseClient.auth.getUser()
    if (authError || !user) throw new Error("Unauthorized")

    // 3. User ID from Auth
    const userId = user.id
    console.log(`[CheckAdmin] Request for User ID: '${userId}'`)

    // 4. Check Admin Status directly from Database using Service Role
    // We rely on the database as the source of truth
    const supabaseAdmin = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY)
    
    // Check the 'profiles' table for the role
    const { data: profile, error: dbError } = await supabaseAdmin
        .from('profiles')
        .select('role')
        .eq('id', userId)
        .single()

    if (dbError) {
        console.error("DB Error checking profile:", dbError)
        throw new Error("Failed to fetch profile")
    }

    const isAdmin = profile?.role === 'admin'
    
    console.log(`[CheckAdmin] User ${userId} is admin: ${isAdmin}`)

    return new Response(JSON.stringify({ is_admin: isAdmin }), {
      status: 200,
      headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' },
    })

  } catch (error) {
    console.error("Error:", error.message)
    return new Response(JSON.stringify({ error: error.message }), {
      status: 400,
      headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' },
    })
  }
})
