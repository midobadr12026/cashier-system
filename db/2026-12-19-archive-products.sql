-- أرشفة الأصناف غير المتاحة (2026-12-19) — idempotent
-- الصنف المؤرشف بيختفي من الكاشير والبحث والمخزون العادي وبيظهر
-- في قسم «الأصناف المؤرشفة» بس، والتاريخ والفواتير القديمة زي ما هي.
-- يتشغّل مرة واحدة على Supabase (دخول GitHub بحساب midobadr12026،
-- مشروع cashier-mido) قبل استخدام زرار الأرشفة.
begin;

alter table public.products add column if not exists archived boolean not null default false;

-- pos_product_upsert_impl: نفس النسخة الحية + archived من الـpayload
-- (لو مش مبعوت يفضل على قيمته الحالية، عشان أي حفظ قديم ما يفكش الأرشفة)
CREATE OR REPLACE FUNCTION public.pos_product_upsert_impl(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_store uuid; v_user uuid; v_role text;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  if v_role <> 'manager' then
    raise exception 'تعديل الأصناف للمدير بس' using errcode = '42501';
  end if;
  perform set_config('app.store_id', v_store::text, true);

  insert into public.products (id, store_id, name, barcode, item_code, category, unit, carton_factor,
                               buy_price, sell_price, stock_milli, min_milli, expiry_date, active, archived, updated_at)
  values (coalesce((p_payload->>'id')::uuid, gen_random_uuid()), v_store,
          p_payload->>'name', p_payload->>'barcode', nullif(p_payload->>'item_code',''),
          p_payload->>'category', coalesce(p_payload->>'unit','piece'),
          coalesce((p_payload->>'carton_factor')::int, 1),
          coalesce((p_payload->>'buy_price')::bigint, 0),
          coalesce((p_payload->>'sell_price')::bigint, 0),
          coalesce((p_payload->>'stock_milli')::bigint, 0),
          coalesce((p_payload->>'min_milli')::bigint, 0),
          nullif(p_payload->>'expiry_date','')::date, true,
          coalesce((p_payload->>'archived')::boolean, false), now())
  on conflict (id) do update
     set name = excluded.name, barcode = excluded.barcode, item_code = excluded.item_code,
         category = excluded.category, unit = excluded.unit, carton_factor = excluded.carton_factor,
         buy_price = excluded.buy_price, sell_price = excluded.sell_price,
         stock_milli = excluded.stock_milli, min_milli = excluded.min_milli,
         expiry_date = excluded.expiry_date, active = true,
         archived = case when p_payload ? 'archived'
                         then coalesce((p_payload->>'archived')::boolean, public.products.archived)
                         else public.products.archived end,
         updated_at = now()
   where public.products.store_id = v_store;

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, p_payload->>'updated_by', 'price_edit',
          'حفظ صنف: ' || coalesce(p_payload->>'name',''), 'product:' || coalesce(p_payload->>'id',''));

  return jsonb_build_object('ok', true);
end;
$function$;

revoke execute on function public.pos_product_upsert_impl(p_token uuid, p_payload jsonb) from public, anon, authenticated;
grant execute on function public.pos_product_upsert_impl(p_token uuid, p_payload jsonb) to service_role;

commit;
