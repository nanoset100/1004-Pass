import { serve } from "https://deno.land/std@0.177.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

function respond(body: object, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const { pass_id, bus_route, device_id } = await req.json()

    if (!pass_id) return respond({ valid: false, reason: 'NO_PASS_ID' }, 400)

    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    )

    // 패스 조회 (pass_types 조인)
    const { data: pass, error } = await supabase
      .from('passes')
      .select('*, pass_types(*)')
      .eq('id', pass_id)
      .single()

    if (error || !pass) return respond({ valid: false, reason: 'NOT_FOUND' })

    const now = new Date()

    // 만료 체크
    if (new Date(pass.valid_until) < now) {
      return respond({ valid: false, reason: 'EXPIRED' })
    }

    // 상태 체크
    if (pass.status !== 'active') {
      return respond({ valid: false, reason: 'USED_UP' })
    }

    // 탑승 횟수 체크 (max_rides가 설정된 경우)
    if (pass.max_rides !== null && pass.rides_used >= pass.max_rides) {
      // 상태 업데이트
      await supabase
        .from('passes')
        .update({ status: 'used_up' })
        .eq('id', pass_id)
      return respond({ valid: false, reason: 'USED_UP' })
    }

    // 탑승 기록 저장
    await supabase.from('ride_logs').insert({
      pass_id,
      bus_route: bus_route ?? 'UNKNOWN',
      scanned_by: device_id ?? 'UNKNOWN',
    })

    // rides_used 증가 (max_rides가 있는 경우만 카운트)
    if (pass.max_rides !== null) {
      const newRidesUsed = pass.rides_used + 1
      const newStatus = newRidesUsed >= pass.max_rides ? 'used_up' : 'active'
      await supabase
        .from('passes')
        .update({ rides_used: newRidesUsed, status: newStatus })
        .eq('id', pass_id)
    }

    const ridesRemaining = pass.max_rides !== null
      ? pass.max_rides - pass.rides_used - 1
      : null

    return respond({
      valid: true,
      pass_name: pass.pass_types.name,
      valid_until: pass.valid_until,
      rides_remaining: ridesRemaining,
    })
  } catch (err) {
    return respond({ valid: false, reason: 'SERVER_ERROR', detail: String(err) }, 500)
  }
})
