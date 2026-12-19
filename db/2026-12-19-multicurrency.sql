-- =====================================================================
-- تعدد العملات (عملة تانية اختيارية) — 2026-12-19
-- يتشغّل مرة واحدة في Supabase SQL Editor. آمن لإعادة التشغيل (idempotent).
--
-- الجنيه هو عملة الأساس: كل المبالغ (total/paid/change/sale_payments.amount)
-- بالجنيه قرش زي ما هي، ومفيش أي تغيير في حسابات البيع أو الدرج أو التقارير.
-- الملف ده بس بيضيف أعمدة اختيارية على sale_payments عشان يتسجل العميل دفع
-- كام بالعملة التانية وبأي سعر صرف، وبيحدّث pos_sale_impl عشان يخزنهم من
-- حقول payments الإضافية (currency / fx_amount / fx_rate / fx_egp).
--
-- التطبيق بيشتغل من غير الملف ده عادي: السيرفر الحالي بيقرأ method وamount
-- وبيتجاهل الحقول الإضافية، والبيانات بتفضل محفوظة على الجهاز في الفاتورة.
-- شغّل الملف ده لو عايز بيانات العملة التانية تتخزن على السيرفر كمان.
--
-- ملحوظة ترتيب: pos_sale_impl هنا مبنية على نسخة 2026-12-19-p0-security.sql،
-- فشغّل ملف الـ P0 الأول لو لسه ما اتشغّلش.
-- =====================================================================

begin;

alter table public.sale_payments add column if not exists currency  text;
alter table public.sale_payments add column if not exists fx_amount numeric(14,2);
alter table public.sale_payments add column if not exists fx_rate   numeric(14,4);
alter table public.sale_payments add column if not exists fx_egp    bigint;

comment on column public.sale_payments.currency  is 'كود العملة التانية اللي العميل دفع بيها نقدي (اختياري، زي USD) — amount بالجنيه هو الأساس';
comment on column public.sale_payments.fx_amount is 'المبلغ المستلم بالعملة التانية (وحدات، رقمين عشريين)';
comment on column public.sale_payments.fx_rate   is 'سعر الصرف وقت البيع: جنيه لكل وحدة من العملة التانية';
comment on column public.sale_payments.fx_egp    is 'قيمة المبلغ بالعملة التانية بالجنيه قرش وقت البيع';

CREATE OR REPLACE FUNCTION public.pos_sale_impl(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_store uuid; v_user uuid; v_role text; v_reg text; v_sale_id uuid; v_no int; v_item jsonb;
  v_need bigint; v_sub bigint := 0; v_disc bigint; v_net bigint; v_vat bigint; v_total bigint;
  v_bp int; v_mode text; v_client_no int; v_promos jsonb; v_pdisc bigint := 0; v_low text; v_appr uuid;
  v_pays jsonb; v_pay_sum bigint; v_pay_method text; v_pay_kinds int; v_cash_applied bigint;
  v_tendered bigint; v_change bigint; v_break text;
  v_cust uuid; v_credit bigint := 0; v_pts_use bigint := 0; v_pts_earn bigint := 0;
  v_pt_val bigint := 0; v_earn_per bigint := 0; v_cust_bal bigint; v_cust_limit bigint;
  v_cust_name text; v_pts_disc bigint := 0; v_cashier_name text; v_created timestamptz;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  perform set_config('app.store_id', v_store::text, true);
  -- P0: اسم الكاشير من قاعدة البيانات مش من العميل، والتاريخ في حدود معقولة
  select name into v_cashier_name from public.store_users where id = v_user;
  v_created := coalesce((p_payload->>'created_at')::timestamptz, now());
  if v_created > now() + interval '1 day' or v_created < now() - interval '1 year' then
    raise exception 'تاريخ الفاتورة بره الحدود المسموحة' using errcode = 'P0001';
  end if;
  if nullif(p_payload->>'shift_id','') is not null
     and not exists (select 1 from public.shifts sh where sh.id = (p_payload->>'shift_id')::uuid and sh.store_id = v_store) then
    raise exception 'الوردية مش تابعة للمحل ده' using errcode = 'P0001';
  end if;
  -- P0: تحقق السطور على السيرفر: كمية موجبة، سعر مش سالب، صنف موجود في
  -- المحل، والفاكتور مطابق لتعريف الصنف (كرتونة = carton_factor، غير كده ١)
  if p_payload->'lines' is null or jsonb_typeof(p_payload->'lines') <> 'array'
     or jsonb_array_length(p_payload->'lines') = 0 then
    raise exception 'الفاتورة فاضية — مفيش أصناف، مش هتتسجل' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_payload->'lines') l
     where coalesce((l->>'milli')::bigint, 0) <= 0
        or coalesce((l->>'unit_price')::bigint, -1) < 0
        or not exists (
             select 1 from public.products p
              where p.id = (l->>'product_id')::uuid and p.store_id = v_store
                and coalesce((l->>'factor')::bigint, 1)
                    = case when p.unit = 'carton' then greatest(coalesce(p.carton_factor,1),1) else 1 end)
  ) then
    raise exception 'سطر فاتورة غير صالح (كمية أو سعر أو صنف أو فاكتور)' using errcode = 'P0001';
  end if;
  select vat_bp, vat_mode, coalesce(loyalty_earn_per,0), coalesce(loyalty_point_value,0)
    into v_bp, v_mode, v_earn_per, v_pt_val
    from public.stores where id = v_store;

  v_cust := nullif(p_payload->>'customer_id','')::uuid;
  if v_cust is not null then
    select name, balance, credit_limit into v_cust_name, v_cust_bal, v_cust_limit
      from public.customers where id = v_cust and branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_store) and active;
    if not found then
      raise exception 'العميل مش موجود أو موقوف' using errcode = 'P0001';
    end if;
  end if;
  v_pts_use := greatest(coalesce((p_payload->>'points_used')::bigint, 0), 0);
  if v_pts_use > 0 then
    if v_cust is null then
      raise exception 'استخدام النقاط محتاج اختيار عميل' using errcode = 'P0001';
    end if;
    v_pts_disc := v_pts_use * v_pt_val;
  end if;

  v_reg := coalesce(p_payload->>'register_id', '1');
  v_sale_id := coalesce((p_payload->>'id')::uuid, gen_random_uuid());
  v_client_no := coalesce((p_payload->>'invoice_no')::int, 1001);

  if exists (select 1 from public.sales where id = v_sale_id) then
    return (select jsonb_build_object('ok', true, 'duplicate', true, 'invoice_no', s.invoice_no, 'total', s.total, 'vat', s.vat) from public.sales s where s.id = v_sale_id);
  end if;

  for v_item in select * from jsonb_array_elements(p_payload->'lines') loop
    v_sub := v_sub + round((v_item->>'unit_price')::numeric * (v_item->>'milli')::numeric / 1000);
  end loop;

  v_appr := nullif(p_payload->>'approval','')::uuid;
  select string_agg(coalesce(l->>'name',''), '، ') into v_low
    from jsonb_array_elements(p_payload->'lines') l
    join public.products p on p.id = (l->>'product_id')::uuid and p.store_id = v_store
   where (l->>'unit_price')::bigint < p.sell_price;
  if v_low is not null then
    perform public.assert_manager_approval(v_store, v_appr, v_sale_id, v_sub);
    insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
    values (v_store, v_user, coalesce(v_cashier_name,''), 'price_override',
            'تعديل سعر يدوي في: ' || v_low || ' — فاتورة ' || v_client_no, 'invoice:' || v_client_no);
  end if;

  v_promos := public.promo_apply(v_store, p_payload->'lines', v_created);
  select coalesce(sum(coalesce((x->>'disc')::bigint,0)),0) into v_pdisc from jsonb_array_elements(v_promos) x;
  -- P0: خصم العميل اليدوي محتاج موافقة مدير على السيرفر زي الواجهة ما بتطلبها
  if coalesce((p_payload->>'discount')::bigint, 0) > 0 and v_low is null then
    perform public.assert_manager_approval(v_store, v_appr, v_sale_id, null);
  end if;
  v_disc := least(greatest(coalesce((p_payload->>'discount')::bigint, 0) + v_pdisc + v_pts_disc, 0), v_sub);
  v_net := v_sub - v_disc;
  if v_mode = 'added' then
    v_vat := round(v_net * v_bp / 10000);
    v_total := v_net + v_vat;
  else
    v_total := v_net;
    v_vat := round(v_total * v_bp::numeric / (10000 + v_bp));
  end if;

  -- ===== تفصيل الدفع: نقدي / شبكة / فيزا / محفظة، ومجموعهم لازم يساوي إجمالي الفاتورة =====
  v_pays := coalesce(p_payload->'payments', '[]'::jsonb);
  if jsonb_typeof(v_pays) <> 'array' or jsonb_array_length(v_pays) = 0 then
    v_pays := jsonb_build_array(jsonb_build_object(
      'method', case when coalesce(p_payload->>'pay_method','cash') in ('cash','card','visa','wallet')
                     then coalesce(p_payload->>'pay_method','cash') else 'cash' end,
      'amount', v_total));
  end if;
  if exists (select 1 from jsonb_array_elements(v_pays) x
              where coalesce(x->>'method','') not in ('cash','card','visa','wallet','credit')
                 or coalesce((x->>'amount')::bigint, -1) < 0) then
    raise exception 'طريقة دفع غير معروفة أو مبلغ سالب في الفاتورة' using errcode = 'P0001';
  end if;
  select coalesce(sum((x->>'amount')::bigint),0) into v_pay_sum from jsonb_array_elements(v_pays) x;
  if v_pay_sum <> v_total then
    raise exception 'مجموع طرق الدفع % مش مطابق لإجمالي الفاتورة %',
      round(v_pay_sum::numeric/100, 2)::text, round(v_total::numeric/100, 2)::text using errcode = 'P0001';
  end if;
  select coalesce(sum((x->>'amount')::bigint),0) into v_credit
    from jsonb_array_elements(v_pays) x where x->>'method' = 'credit';
  if v_credit > 0 then
    if v_cust is null then
      raise exception 'البيع بالآجل محتاج اختيار عميل' using errcode = 'P0001';
    end if;
    if v_cust_limit > 0 and (v_cust_bal + v_credit) > v_cust_limit then
      raise exception 'الحد الائتماني للعميل % اتعدّى — المستحق عليه % والمتاح %',
        v_cust_name, round(v_cust_bal::numeric/100,2)::text,
        round((v_cust_limit - v_cust_bal)::numeric/100,2)::text using errcode = 'P0001';
    end if;
  end if;
  if v_pts_use > 0 then
    if v_pts_use > (select points from public.customers where id = v_cust) then
      raise exception 'نقاط العميل مش كفاية' using errcode = 'P0001';
    end if;
  end if;
  if v_earn_per > 0 then
    v_pts_earn := floor(v_total / v_earn_per);
  end if;

  select count(*), coalesce(sum(case when x->>'method' = 'cash' then (x->>'amount')::bigint else 0 end),0)
    into v_pay_kinds, v_cash_applied
    from jsonb_array_elements(v_pays) x where (x->>'amount')::bigint > 0;
  if v_pay_kinds > 1 then
    v_pay_method := 'split';
  else
    select x->>'method' into v_pay_method from jsonb_array_elements(v_pays) x where (x->>'amount')::bigint > 0 limit 1;
    v_pay_method := coalesce(v_pay_method, 'cash');
  end if;
  if v_cash_applied > 0 then
    v_tendered := coalesce((p_payload->>'paid')::bigint, v_cash_applied);
    if v_tendered < v_cash_applied then
      raise exception 'المبلغ المستلم نقدًا أقل من الجزء النقدي في الفاتورة' using errcode = 'P0001';
    end if;
    v_change := v_tendered - v_cash_applied;
  else
    v_tendered := v_total - v_credit;
    v_change := 0;
  end if;

  insert into public.invoice_sequences(store_id, register_id, next_no) values (v_store, v_reg, 1001)
  on conflict (store_id, register_id) do nothing;
  update public.invoice_sequences set next_no = greatest(next_no, v_client_no) + 1
   where store_id = v_store and register_id = v_reg
  returning next_no - 1 into v_no;

  for v_item in select * from jsonb_array_elements(p_payload->'lines') loop
    v_need := (v_item->>'milli')::bigint * coalesce((v_item->>'factor')::bigint, 1);
    update public.products set stock_milli = stock_milli - v_need, updated_at = now()
     where id = (v_item->>'product_id')::uuid and store_id = v_store and stock_milli >= v_need;
    if not found then
      raise exception 'المخزون مش كافي في الصنف %', coalesce(v_item->>'name', '') using errcode = 'P0001';
    end if;
  end loop;

  insert into public.sales (id, store_id, register_id, invoice_no, type, shift_id, cashier_id, cashier_name,
                            pay_method, subtotal, discount, vat, vat_bp, vat_mode, total, paid, change, created_at,
                            customer_id, credit_amount, points_earned, points_used)
  values (v_sale_id, v_store, v_reg, v_no, 'sale', nullif(p_payload->>'shift_id','')::uuid, v_user,
          coalesce(v_cashier_name,''), v_pay_method, v_sub, v_disc, v_vat, v_bp, v_mode,
          v_total, v_tendered, v_change, v_created,
          v_cust, v_credit, v_pts_earn, v_pts_use);

  -- العملة التانية: حقول اختيارية على سطر الدفع النقدي (currency/fx_amount/fx_rate/fx_egp).
  -- amount بالجنيه قرش هو الأساس دايماً؛ أي قيمة مش سليمة بتتخزن null ومش بتوقف البيع.
  insert into public.sale_payments(store_id, sale_id, method, amount, currency, fx_amount, fx_rate, fx_egp)
  select v_store, v_sale_id, x->>'method', (x->>'amount')::bigint,
         nullif(btrim(coalesce(x->>'currency','')), ''),
         case when coalesce(x->>'fx_amount','') ~ '^[0-9]+(\.[0-9]+)?$' then (x->>'fx_amount')::numeric end,
         case when coalesce(x->>'fx_rate','') ~ '^[0-9]+(\.[0-9]+)?$' then (x->>'fx_rate')::numeric end,
         case when coalesce(x->>'fx_egp','') ~ '^[0-9]+$' then (x->>'fx_egp')::bigint end
    from jsonb_array_elements(v_pays) x where (x->>'amount')::bigint > 0;

  insert into public.sale_items (sale_id, store_id, product_id, name, unit, factor, milli, unit_price, line_total, discount, promo)
  select v_sale_id, v_store, (l->>'product_id')::uuid, l->>'name', coalesce(l->>'unit','piece'),
         coalesce((l->>'factor')::int,1), (l->>'milli')::bigint, (l->>'unit_price')::bigint,
         round((l->>'unit_price')::numeric * (l->>'milli')::numeric / 1000) - coalesce((pa->>'disc')::bigint, 0),
         coalesce((pa->>'disc')::bigint, 0), pa->>'promo'
    from jsonb_array_elements(p_payload->'lines') with ordinality as t(l, idx)
    left join jsonb_array_elements(v_promos) with ordinality as p2(pa, pidx) on pidx = idx;

  if v_cust is not null then
    update public.customers
       set balance = balance + v_credit,
           points = points - v_pts_use + v_pts_earn
     where id = v_cust;
    if v_credit > 0 then
      insert into public.customer_ledger(store_id, customer_id, sale_id, kind, amount, note, user_name)
      values (v_store, v_cust, v_sale_id, 'sale', v_credit, 'فاتورة رقم ' || v_no, v_cashier_name);
    end if;
    if v_pts_use > 0 then
      insert into public.customer_ledger(store_id, customer_id, sale_id, kind, amount, points, note, user_name)
      values (v_store, v_cust, v_sale_id, 'points_use', -v_pts_disc, -v_pts_use, 'خصم نقاط على فاتورة رقم ' || v_no, v_cashier_name);
    end if;
    if v_pts_earn > 0 then
      insert into public.customer_ledger(store_id, customer_id, sale_id, kind, amount, points, note, user_name)
      values (v_store, v_cust, v_sale_id, 'points_earn', 0, v_pts_earn, 'نقاط مكتسبة من فاتورة رقم ' || v_no, v_cashier_name);
    end if;
    insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
    values (v_store, v_user, v_cashier_name, 'customer_sale',
            'فاتورة رقم ' || v_no || ' للعميل ' || v_cust_name ||
            case when v_credit > 0 then ' — آجل ' || round(v_credit::numeric/100,2)::text else '' end ||
            case when v_pts_use > 0 then ' — نقاط مستخدمة ' || v_pts_use::text else '' end,
            'invoice:' || v_no);
  end if;
  if v_disc > 0 then
    insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
    values (v_store, v_user, v_cashier_name, 'discount',
            'خصم ' || (v_disc::numeric/100)::text || ' على فاتورة رقم ' || v_no, 'invoice:' || v_no);
  end if;
  if v_pdisc > 0 then
    insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
    values (v_store, v_user, v_cashier_name, 'promo',
            'عروض مطبقة بقيمة ' || (v_pdisc::numeric/100)::text || ' على فاتورة رقم ' || v_no, 'invoice:' || v_no);
  end if;

  if v_pay_method = 'split' then
    select string_agg((x->>'method') || ': ' || round(((x->>'amount')::numeric/100),2)::text, ' · ') into v_break
      from jsonb_array_elements(v_pays) x where (x->>'amount')::bigint > 0;
    insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
    values (v_store, v_user, v_cashier_name, 'payment_split',
            'دفع مقسّم على فاتورة رقم ' || v_no || ' — ' || coalesce(v_break,''), 'invoice:' || v_no);
  end if;

  return jsonb_build_object('ok', true, 'invoice_no', v_no, 'total', v_total, 'vat', v_vat,
    'subtotal', v_sub, 'discount', v_disc, 'promo_discount', v_pdisc, 'promos', v_promos,
    'pay_method', v_pay_method, 'paid', v_tendered, 'change', v_change,
    'credit', v_credit, 'points_earned', v_pts_earn, 'points_used', v_pts_use,
    'points_discount', v_pts_disc,
    'customer_id', v_cust, 'customer_name', v_cust_name);
end;
$function$;

-- نفس قفل الـ P0: الدالة الداخلية مش متاحة للنداء المباشر من العميل
revoke execute on function public.pos_sale_impl(p_token uuid, p_payload jsonb) from public, anon, authenticated;

commit;
