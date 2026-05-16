import { serve } from "https://deno.land/std@0.177.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const { pass_type_id, payment_tid, payment_amount } = await req.json()

    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    )

    // JWT에서 user_id 추출
    const authHeader = req.headers.get('Authorization')!
    const { data: { user }, error: authError } = await supabase.auth.getUser(
      authHeader.replace('Bearer ', '')
    )

    if (authError || !user) {
      return new Response(
        JSON.stringify({ error: 'Unauthorized' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // 패스 종류 조회
    const { data: passType, error: passTypeError } = await supabase
      .from('pass_types')
      .select('*')
      .eq('id', pass_type_id)
      .single()

    if (passTypeError || !passType) {
      return new Response(
        JSON.stringify({ error: 'Invalid pass type' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // 유효기간 계산
    const now = new Date()
    const validUntil = passType.duration_hours
      ? new Date(now.getTime() + passType.duration_hours * 3600000)
      : new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59)

    // 고유 패스 ID 생성: SN-YYYYMMDD-XXXXXXXX
    const dateStr = `${now.getFullYear()}${String(now.getMonth() + 1).padStart(2, '0')}${String(now.getDate()).padStart(2, '0')}`
    const randomStr = Math.random().toString(36).substr(2, 8).toUpperCase()
    const passId = `SN-${dateStr}-${randomStr}`

    // 패스 저장
    const { data: pass, error: insertError } = await supabase
      .from('passes')
      .insert({
        id: passId,
        user_id: user.id,
        pass_type_id,
        valid_from: now.toISOString(),
        valid_until: validUntil.toISOString(),
        max_rides: passType.max_rides,
        payment_tid: payment_tid ?? null,
        payment_amount: payment_amount ?? passType.price,
      })
      .select()
      .single()

    if (insertError) {
      return new Response(
        JSON.stringify({ error: insertError.message }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    return new Response(
      JSON.stringify({ pass }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  } catch (err) {
    return new Response(
      JSON.stringify({ error: String(err) }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
