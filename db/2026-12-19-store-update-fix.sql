-- إصلاح مزامنة بيانات المحل (2026-12-19) — idempotent
-- السبب: pos_store_update(uuid,jsonb) بينادي pos_store_update_impl(uuid,jsonb)
-- والدالة دي مش موجودة على السيرفر (الموجودة نسخة text بس)، فالمزامنة بتفشل.
begin;

CREATE OR REPLACE FUNCTION public.pos_store_update_impl(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$ select public.pos_store_update_impl(p_token::text, p_payload) $function$;

revoke execute on function public.pos_store_update_impl(p_token uuid, p_payload jsonb) from public, anon, authenticated;
revoke execute on function public.pos_store_update_impl(p_token text, p_payload jsonb) from public, anon, authenticated;
grant execute on function public.pos_store_update_impl(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_store_update_impl(p_token text, p_payload jsonb) to service_role;

commit;
