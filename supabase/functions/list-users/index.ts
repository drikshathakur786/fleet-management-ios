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
    
    // Verify caller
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

    // 4. Fetch All Users (Auth)
    // listUsers() returns a paginated list. For now we fetch page 1 (default 50 users).
    // TODO: Implement pagination if needed.
    const { data: { users }, error: listError } = await supabaseAdmin.auth.admin.listUsers()
    
    if (listError) throw listError

    // 5. Fetch All Profiles (Roles, Full Name, Phone, Address)
    const { data: profiles, error: profilesError } = await supabaseAdmin
        .from('profiles')
        .select('id, role, full_name, phone, address')
    
    if (profilesError) throw profilesError

    // Map profiles by ID for easy lookup
    const profileMap = new Map(profiles.map(p => [p.id, p]))

    // 6. Merge Data
    const result = users.map(u => ({
        id: u.id,
        email: u.email,
        phone: u.phone, // From auth.users
        role: profileMap.get(u.id)?.role || 'unknown',
        full_name: profileMap.get(u.id)?.full_name || null,
        address: profileMap.get(u.id)?.address || null,
        last_sign_in: u.last_sign_in_at,
        created_at: u.created_at
    }))

    return new Response(JSON.stringify({ 
        ok: true, 
        users: result
    }), {
      status: 200,
      headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' },
    })

  } catch (error) {
    console.error("Error:", error)
    return new Response(JSON.stringify({ ok: false, message: 'An unexpected error occurred.' }), {
      status: 400,
      headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' },
    })
  }
})
