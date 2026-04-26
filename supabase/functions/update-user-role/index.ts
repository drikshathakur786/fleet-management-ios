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
    return new Response(JSON.stringify({ ok: false, message: 'Method Not Allowed' }), {
      status: 405, headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' }
    })
  }

  if (!SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY) {
     return new Response(JSON.stringify({ ok: false, message: 'Server misconfigured' }), {
      status: 500, headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' }
    })
  }

  try {
    // 2. Authenticate User (Caller)
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) throw new Error("Unauthorized")
    
    const supabaseClient = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
        global: { headers: { Authorization: authHeader } }
    })
    const { data: { user: caller }, error: authError } = await supabaseClient.auth.getUser()
    if (authError || !caller) throw new Error("Unauthorized")

    // 3. Verify Caller is Admin
    const supabaseAdmin = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY)
    const { data: callerProfile, error: profileError } = await supabaseAdmin
        .from('profiles')
        .select('role')
        .eq('id', caller.id)
        .single()
    
    if (profileError || callerProfile?.role !== 'admin') {
        return new Response(JSON.stringify({ ok: false, message: 'Forbidden: Admins only.' }), {
            status: 403, headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' }
        })
    }

    // 4. Parse Request
    const { userId, newRole } = await req.json()
    if (!userId || !newRole) throw new Error("Missing userId or newRole")

    // 5. Update Role
    const { data: updatedProfile, error: updateError } = await supabaseAdmin
        .from('profiles')
        .update({ role: newRole })
        .eq('id', userId)
        .select('id')
        .maybeSingle()
    
    if (updateError) throw updateError
    if (!updatedProfile) {
      throw new Error('User not found')
    }

    return new Response(JSON.stringify({ 
        ok: true, 
        message: 'User role updated successfully'
    }), {
      status: 200,
      headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' },
    })

  } catch (error) {
    console.error("Error in update-user-role function:", error)
    const clientMessage = 'An error occurred while processing your request.'
    return new Response(JSON.stringify({ ok: false, message: clientMessage }), {
      status: 400,
      headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' },
    })
  }
})
