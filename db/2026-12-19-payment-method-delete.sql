-- ===== حذف طريقة دفع بيتم فعلاً =====
-- المشكلة: الحفظ كان بيوقف الطرق المشالة (active=false) وبترجع تاني في القائمة،
-- فاليوزر يشوفها لسه موجودة ويحس إن الحذف مش شغال.
-- دلوقتي: لو الطريقة مش مستخدمة في أي فاتورة بتتمسح خالص،
-- ولو مستخدمة بتتقفل (عشان تاريخ الفواتير يفضل مفهوم) وبتختفي من قايمة الاختيار.

CREATE OR REPLACE FUNCTION public.pos_pay_methods_save(p_token text, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_role text; v_item jsonb; v_i int := 0; v_keys text[] := '{}';
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token::uuid);
  if v_role <> 'manager' then raise exception 'تعديل طرق الدفع للمدير بس' using errcode = '42501'; end if;
  perform set_config('app.store_id', v_store::text, true);

  for v_item in select * from jsonb_array_elements(coalesce(p_payload->'methods','[]'::jsonb)) loop
    if coalesce(trim(v_item->>'key'),'') = '' then continue; end if;
    v_keys := array_append(v_keys, v_item->>'key');
    insert into public.payment_methods(store_id, key, name, icon, is_cash, is_credit, sort, active, updated_at)
    values (v_store, v_item->>'key', coalesce(nullif(trim(v_item->>'name'),''), v_item->>'key'),
            v_item->>'icon', coalesce((v_item->>'is_cash')::boolean,false),
            coalesce((v_item->>'is_credit')::boolean,false), v_i, coalesce((v_item->>'active')::boolean,true), now())
    on conflict (store_id, key) do update set
      name = excluded.name, icon = excluded.icon, is_cash = excluded.is_cash,
      is_credit = excluded.is_credit, sort = excluded.sort, active = excluded.active, updated_at = now();
    v_i := v_i + 1;
  end loop;

  -- ١) اللي مش مستخدم في أي فاتورة: يتمسح خالص
  delete from public.payment_methods m
   where m.store_id = v_store
     and not (m.key = any(v_keys))
     and not exists (
       select 1 from public.sale_payments sp
         join public.sales s on s.id = sp.sale_id
        where s.store_id = v_store and sp.method = m.key
     )
     and not exists (
       select 1 from public.sales s2
        where s2.store_id = v_store and s2.pay_method = m.key
     );

  -- ٢) اللي مستخدم: يتقفل بس، عشان تاريخ الفواتير يفضل مفهوم
  update public.payment_methods set active = false, updated_at = now()
   where store_id = v_store and not (key = any(v_keys)) and active;

  return public.pos_pay_methods_list(p_token);
end $function$;

CREATE OR REPLACE FUNCTION public.pos_supplier_pay_methods_save(p_token text, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_role text; v_item jsonb; v_i int := 0; v_keys text[] := '{}';
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token::uuid);
  if v_role <> 'manager' then raise exception 'تعديل طرق دفع الموردين للمدير بس' using errcode = '42501'; end if;
  perform set_config('app.store_id', v_store::text, true);

  for v_item in select * from jsonb_array_elements(coalesce(p_payload->'methods','[]'::jsonb)) loop
    if coalesce(trim(v_item->>'key'),'') = '' then continue; end if;
    v_keys := array_append(v_keys, v_item->>'key');
    insert into public.supplier_payment_methods(store_id, key, name, icon, sort, active, updated_at)
    values (v_store, v_item->>'key', coalesce(nullif(trim(v_item->>'name'),''), v_item->>'key'),
            v_item->>'icon', v_i, coalesce((v_item->>'active')::boolean,true), now())
    on conflict (store_id, key) do update set
      name = excluded.name, icon = excluded.icon, sort = excluded.sort,
      active = excluded.active, updated_at = now();
    v_i := v_i + 1;
  end loop;

  delete from public.supplier_payment_methods m
   where m.store_id = v_store
     and not (m.key = any(v_keys))
     and not exists (
       select 1 from public.supplier_payments sp
        where sp.store_id = v_store and sp.method = m.key
     );

  update public.supplier_payment_methods set active = false, updated_at = now()
   where store_id = v_store and not (key = any(v_keys)) and active;

  return public.pos_supplier_pay_methods_list(p_token);
end $function$;
