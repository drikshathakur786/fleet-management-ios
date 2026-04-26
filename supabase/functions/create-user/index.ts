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

  // 2. Validate Request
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
    // 3. Authenticate User (Caller)
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) throw new Error("Unauthorized")
    
    // Use Anon key + Auth header to verify the caller
    const supabaseClient = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
        global: { headers: { Authorization: authHeader } }
    })
    const { data: { user: caller }, error: authError } = await supabaseClient.auth.getUser()
    if (authError || !caller) throw new Error("Unauthorized")

    // 4. Verify Caller is Admin
    // We use the Service Role client to check the 'profiles' table confidently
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

    // 5. Build Request Data
    const { email, role, full_name, phone, address } = await req.json()
    if (!email || !role) {
        throw new Error("Missing 'email' or 'role'")
    }

    console.log(`[CreateUser] Admin '${caller.id}' inviting '${email}' as '${role}'`)

    // 6. Invite User (Send Email)
    // This creates the user in auth.users and sends a magic link / setup password link
    // Note: redirectTo should point to the App or a Web page that handles the password reset
    const { data: inviteData, error: inviteError } = await supabaseAdmin.auth.admin.inviteUserByEmail(email, {
        redirectTo: 'drikshathakur.fms://invite'
    })

    if (inviteError) {
        console.error("Invite Error:", inviteError)
        throw new Error(`Failed to invite user: ${inviteError.message}`)
    }
    
    const newUserId = inviteData.user.id
    console.log(`[CreateUser] User created with ID: ${newUserId}`)

    // 7. Upsert Profile (Role + Must Set Password + Profile Fields)
    // We use upsert to ensure we don't miss if the trigger hasn't fired yet,
    // although normally we assume the ID matches.
    const profileData: any = {
        id: newUserId,
        role: role,
        must_set_password: true // Force password change on first login
    }
    
    // Add optional profile fields if provided
    if (full_name) profileData.full_name = full_name
    if (phone) profileData.phone = phone
    if (address) profileData.address = address
    
    const { error: updateError } = await supabaseAdmin
        .from('profiles')
        .upsert(profileData)

    if (updateError) {
        console.error("Profile Update Error:", updateError)
        // If this fails, we might want to delete the user? or just warn.
        // For now, let's report it.
        throw new Error(`User invited, but failed to set role: ${updateError.message}`)
    }

    return new Response(JSON.stringify({ 
        ok: true, 
        message: `User invited successfully as ${role}`,
        invitedUserId: newUserId 
    }), {
      status: 200,
      headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' },
    })

  } catch (error) {
    console.error("Error:", error.message)
    return new Response(JSON.stringify({ ok: false, message: error.message }), {
      status: 400,
      headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' },
    })
  }
})
