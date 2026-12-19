-- =====================================================================
-- P0 security fix — 2026-12-19
-- يتشغّل مرة واحدة في Supabase SQL Editor. آمن لإعادة التشغيل (idempotent).
-- الترتيب: انشر نسخة التطبيق اللي بتنادي pos_customer_save الأول، وبعدين
-- شغّل الملف ده، عشان مزامنة حفظ العملاء في النسخ القديمة ما تقفش.
-- مفيش أي تغيير في شكل الواجهة.
-- =====================================================================

begin;

-- 1) قفل محاولات الدخول (جدول + دوال داخلية)
create table if not exists public.login_attempts (
  key text primary key,
  fail_count integer not null default 0,
  window_started_at timestamp with time zone not null default now(),
  locked_until timestamp with time zone,
  updated_at timestamp with time zone not null default now()
);
alter table public.login_attempts enable row level security;
revoke all on table public.login_attempts from public, anon, authenticated;

CREATE OR REPLACE FUNCTION public.pos_login_locked(p_key text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
  select coalesce((select locked_until > now() from public.login_attempts where key = p_key), false);
$function$;

CREATE OR REPLACE FUNCTION public.pos_login_fail(p_key text, p_max integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_count integer; v_start timestamptz;
begin
  insert into public.login_attempts(key, fail_count, window_started_at, updated_at)
  values (p_key, 1, now(), now())
  on conflict (key) do update
    set fail_count = case when public.login_attempts.window_started_at < now() - interval '15 minutes'
                          then 1 else public.login_attempts.fail_count + 1 end,
        window_started_at = case when public.login_attempts.window_started_at < now() - interval '15 minutes'
                                 then now() else public.login_attempts.window_started_at end,
        updated_at = now()
  returning fail_count, window_started_at into v_count, v_start;
  if v_count >= p_max then
    update public.login_attempts
       set locked_until = now() + interval '15 minutes', fail_count = 0, window_started_at = now()
     where key = p_key;
  end if;
end;
$function$;

CREATE OR REPLACE FUNCTION public.pos_login_ok(p_key text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
  delete from public.login_attempts where key = p_key;
$function$;

revoke execute on function public.pos_login_locked(text) from public, anon, authenticated;
revoke execute on function public.pos_login_fail(text, integer) from public, anon, authenticated;
revoke execute on function public.pos_login_ok(text) from public, anon, authenticated;

-- 2) الجلسة لمستخدم نشط بس
CREATE OR REPLACE FUNCTION public.require_session(p_token uuid)
 RETURNS TABLE(store_id uuid, user_id uuid, role text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  -- P0: الجلسة لازم تكون لمستخدم نشط في نفس المحل؛ توكن المحل قبل اختيار
  -- المستخدم (user_id فاضي) أو مستخدم موقوف ما يعدّيش من هنا.
  return query
    select s.store_id, s.user_id, coalesce(u.role, 'cashier')
      from public.store_sessions s
      join public.store_users u on u.id = s.user_id and u.store_id = s.store_id and u.active
     where s.token = p_token
       and s.kind = 'session'
       and s.expires_at > now();
  if not found then
    raise exception 'انتهت الجلسة — سجّل الدخول من جديد' using errcode = '28000';
  end if;
end;
$function$;

CREATE OR REPLACE FUNCTION public.require_perm(p_token uuid, p_perm text)
 RETURNS TABLE(store_id uuid, user_id uuid)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select s.store_id, s.user_id into v_s, v_u
    from public.store_sessions s
    join public.store_users u on u.id = s.user_id and u.store_id = s.store_id and u.active
   where s.token = p_token and s.kind = 'session' and s.expires_at > now();
  if v_s is null then
    raise exception 'انتهت الجلسة — سجّل الدخول من جديد' using errcode = '28000';
  end if;
  if not public.has_perm(v_s, v_u, p_perm) then
    raise exception 'مالكش صلاحية للعملية دي (%). اطلب من المدير يفعّلها من شاشة الأدوار.', p_perm
      using errcode = '42501';
  end if;
  return query select v_s, v_u;
end;
$function$;

-- 3) دخول المحل/المستخدم/المدير مع قفل المحاولات
CREATE OR REPLACE FUNCTION public.pos_store_login(p_code text, p_password text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$
declare s public.stores; v_token uuid; v_users jsonb; v_key text;
begin
  -- P0: قفل محاولات الدخول. الفشل بيرجع ok:false بدل exception عشان
  -- تسجيل المحاولة ما يتلغيش مع rollback المعاملة.
  v_key := 'store:' || lower(trim(coalesce(p_code,'')));
  if public.pos_login_locked(v_key) then
    return jsonb_build_object('ok', false, 'error', 'محاولات دخول كتير غلط — استنى ١٥ دقيقة وحاول تاني');
  end if;
  select * into s from public.stores where coalesce(code, store_code) = p_code and is_active limit 1;
  if not found then
    perform public.pos_login_fail(v_key, 8);
    return jsonb_build_object('ok', false, 'error', 'كود المحل أو كلمة السر غلط');
  end if;
  if s.password_hash is null or extensions.crypt(p_password, s.password_hash) <> s.password_hash then
    perform public.pos_login_fail(v_key, 8);
    return jsonb_build_object('ok', false, 'error', 'كود المحل أو كلمة السر غلط');
  end if;
  perform public.pos_login_ok(v_key);
  if s.subscription_ends_at is not null and s.subscription_ends_at < now() then
    raise exception 'الاشتراك منتهي — جدد الاشتراك عشان تقدر تدخل' using errcode = '28000';
  end if;
  insert into public.store_sessions(store_id, kind, expires_at) values (s.id, 'session', now() + interval '12 hours')
    returning token into v_token;
  select coalesce(jsonb_agg(jsonb_build_object('id', u.id, 'name', u.name, 'role', u.role) order by u.role desc, u.name), '[]'::jsonb)
    into v_users from public.store_users u where u.store_id = s.id and u.active;
  return jsonb_build_object(
    'token', v_token,
    'store', jsonb_build_object(
      'id', s.id, 'code', s.code, 'name', s.name, 'address', s.address, 'phone', s.phone,
      'tax_reg_no', s.tax_reg_no, 'register_id', s.register_id, 'vat_bp', s.vat_bp, 'vat_mode', s.vat_mode,
      'scale_mode', s.scale_mode, 'qr_payload', s.qr_payload, 'invoice_start', s.invoice_start,
      'subscription_type', s.subscription_type, 'subscription_ends_at', s.subscription_ends_at,
      'loyalty_earn_per', coalesce(s.loyalty_earn_per, 0), 'loyalty_point_value', coalesce(s.loyalty_point_value, 0)),
    'users', v_users);
end $function$;

CREATE OR REPLACE FUNCTION public.pos_user_login(p_token uuid, p_user_id uuid, p_pin text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_store uuid;
  u public.store_users;
begin
  select store_id into v_store from public.store_sessions
   where token = p_token and kind = 'session' and expires_at > now();
  if v_store is null then
    return jsonb_build_object('ok', false, 'error', 'انتهت الجلسة — سجّل الدخول من جديد');
  end if;
  if public.pos_login_locked('user:' || v_store::text || ':' || coalesce(p_user_id::text,'')) then
    return jsonb_build_object('ok', false, 'error', 'محاولات دخول كتير غلط — استنى ١٥ دقيقة وحاول تاني');
  end if;

  select * into u from public.store_users
   where id = p_user_id and store_id = v_store and active;
  if not found then
    perform public.pos_login_fail('user:' || v_store::text || ':' || coalesce(p_user_id::text,''), 5);
    return jsonb_build_object('ok', false, 'error', 'المستخدم مش موجود');
  end if;
  if u.pin_hash is null or crypt(p_pin, u.pin_hash) <> u.pin_hash then
    perform public.pos_login_fail('user:' || v_store::text || ':' || p_user_id::text, 5);
    return jsonb_build_object('ok', false, 'error', 'الرقم السري غلط');
  end if;
  perform public.pos_login_ok('user:' || v_store::text || ':' || p_user_id::text);

  update public.store_sessions set user_id = u.id, expires_at = now() + interval '12 hours'
   where token = p_token;

  return jsonb_build_object('token', p_token,
    'user', jsonb_build_object('id', u.id, 'name', u.name, 'role', u.role));
end;
$function$;

CREATE OR REPLACE FUNCTION public.pos_verify_manager(p_token uuid, p_pin text, p_ops jsonb DEFAULT NULL::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_token uuid; v_first uuid; v_out jsonb := '[]'::jsonb; v_op jsonb; u public.store_users;
begin
  select store_id into v_store from public.store_sessions where token = p_token and kind = 'session' and expires_at > now();
  if v_store is null then return jsonb_build_object('ok', false, 'error', 'انتهت الجلسة — سجّل الدخول من جديد'); end if;
  if public.pos_login_locked('mgr:' || v_store::text) then
    return jsonb_build_object('ok', false, 'error', 'محاولات كتير غلط على رقم سر المدير — استنى ١٥ دقيقة وحاول تاني');
  end if;
  select * into u from public.store_users where store_id = v_store and role = 'manager' and active and pin_hash is not null and crypt(p_pin, pin_hash) = pin_hash limit 1;
  if not found then
    perform public.pos_login_fail('mgr:' || v_store::text, 5);
    return jsonb_build_object('ok', false, 'error', 'الرقم السري للمدير غلط');
  end if;
  perform public.pos_login_ok('mgr:' || v_store::text);
  if p_ops is null or jsonb_typeof(p_ops) <> 'array' or jsonb_array_length(p_ops) = 0 then
    insert into public.store_sessions(store_id, user_id, kind, expires_at) values (v_store, u.id, 'approval', now() + interval '10 minutes') returning token into v_token;
    insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
    values (v_store, u.id, u.name, 'approval', 'موافقة مدير — صالحة ١٠ دقائق', 'approval:' || v_token);
    return jsonb_build_object('ok', true, 'approval', v_token, 'legacy', true);
  end if;
  for v_op in select * from jsonb_array_elements(p_ops) loop
    insert into public.approvals(store_id, user_id, user_name, kind, op_id, amount_pi)
    values (v_store, u.id, u.name, v_op->>'kind', nullif(v_op->>'op_id','')::uuid, nullif(v_op->>'amount','')::bigint)
    returning token into v_token;
    v_out := v_out || jsonb_build_array(jsonb_build_object('op_id', v_op->>'op_id', 'token', v_token, 'kind', v_op->>'kind'));
    if v_first is null then v_first := v_token; end if;
  end loop;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, u.id, u.name, 'approval',
          'موافقة مدير — ' || coalesce(p_ops->0->>'kind','عملية'),
          'approval:' || v_first);
  return jsonb_build_object('ok', true, 'approval', v_first, 'approvals', v_out);
end; $function$;

-- 4) تحقق البيع والمرتجع على السيرفر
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

  insert into public.sale_payments(store_id, sale_id, method, amount)
  select v_store, v_sale_id, x->>'method', (x->>'amount')::bigint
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

CREATE OR REPLACE FUNCTION public.pos_return_impl(p_token uuid, p_payload jsonb, p_approval uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_store uuid; v_user uuid; v_role text; v_reg text; v_orig uuid; v_no int; v_item jsonb;
  v_pid uuid; v_milli bigint; v_sold bigint; v_returned bigint; v_price bigint;
  v_sub bigint := 0; v_vat bigint; v_total bigint; v_bp int; v_mode text;
  v_ret_id uuid; v_client_no int;
  v_gross_orig bigint; v_net_orig bigint;
  v_gross_p bigint; v_net_p bigint; v_before bigint; v_after bigint;
  v_refund bigint; v_unit_net bigint; v_prior_sub bigint;
  v_lines jsonb := '[]'::jsonb; v_factor bigint; v_cashier_name text; v_created timestamptz;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  select name into v_cashier_name from public.store_users where id = v_user;
  v_created := coalesce((p_payload->>'created_at')::timestamptz, now());
  if v_created > now() + interval '1 day' or v_created < now() - interval '1 year' then
    raise exception 'تاريخ المرتجع بره الحدود المسموحة' using errcode = 'P0001';
  end if;
  perform public.assert_manager_approval(v_store, p_approval, nullif(p_payload->>'id','')::uuid, nullif(p_payload->>'total','')::bigint);
  perform set_config('app.store_id', v_store::text, true);
  select vat_bp, vat_mode into v_bp, v_mode from public.stores where id = v_store;
  v_reg := coalesce(p_payload->>'register_id', '1');
  v_ret_id := coalesce((p_payload->>'id')::uuid, gen_random_uuid());
  v_client_no := coalesce((p_payload->>'invoice_no')::int, 1001);
  v_orig := (p_payload->>'ref_invoice_id')::uuid;
  if exists (select 1 from public.sales where id = v_ret_id) then
    return (select jsonb_build_object('ok', true, 'duplicate', true, 'invoice_no', s.invoice_no) from public.sales s where s.id = v_ret_id);
  end if;
  if not exists (select 1 from public.sales where id = v_orig and store_id = v_store and type = 'sale' and not void) then
    raise exception 'الفاتورة الأصلية مش موجودة أو ملغاة' using errcode = 'P0001';
  end if;

  /* الأصل: الإجمالي قبل الخصم، والصافي اللي العميل دفعه فعلًا (بعد خصم الفاتورة) */
  select s.subtotal, (s.subtotal - s.discount) into v_gross_orig, v_net_orig
    from public.sales s where s.id = v_orig;

  insert into public.invoice_sequences(store_id, register_id, next_no) values (v_store, v_reg, 1001)
    on conflict (store_id, register_id) do nothing;
  update public.invoice_sequences set next_no = greatest(next_no, v_client_no) + 1
    where store_id = v_store and register_id = v_reg returning next_no - 1 into v_no;

  for v_item in
    select jsonb_build_object('product_id', x.product_id, 'milli', x.milli, 'name', x.name, 'unit', x.unit)
      from (select (l->>'product_id')::uuid as product_id,
                   sum((l->>'milli')::bigint) as milli,
                   max(l->>'name') as name, max(l->>'unit') as unit
              from jsonb_array_elements(p_payload->'lines') l
             group by (l->>'product_id')::uuid) x
  loop
    v_pid := (v_item->>'product_id')::uuid;
    v_milli := (v_item->>'milli')::bigint;
    select coalesce(sum(si.milli),0), coalesce(sum(si.line_total),0), max(si.unit_price),
           coalesce(max(si.factor),1)
      into v_sold, v_gross_p, v_price, v_factor
      from public.sale_items si where si.sale_id = v_orig and si.product_id = v_pid;
    select coalesce(sum(si.milli),0) into v_returned
      from public.sale_items si join public.sales s on s.id = si.sale_id
     where s.type = 'return' and s.ref_invoice_id = v_orig and not s.void and si.product_id = v_pid;
    if v_price is null then
      raise exception 'الصنف % مش موجود في الفاتورة الأصلية', coalesce(v_item->>'name','') using errcode = 'P0001';
    end if;
    if v_milli <= 0 or v_milli > (v_sold - v_returned) then
      raise exception 'كمية المرتجع أكبر من اللي اتباع في الفاتورة: %', coalesce(v_item->>'name','') using errcode = 'P0001';
    end if;

    /* قيمة الصنف الصافية = قيمته قبل الخصم ناقص نصيبه من خصم الفاتورة (توزيع نسبي على القيمة) */
    v_net_p := round(v_net_orig::numeric * v_gross_p::numeric / nullif(v_gross_orig,0));
    v_before := round(v_net_p::numeric * v_returned::numeric / nullif(v_sold,0));
    v_after  := round(v_net_p::numeric * (v_returned + v_milli)::numeric / nullif(v_sold,0));
    v_refund := v_after - v_before;
    v_unit_net := round(v_net_p::numeric * 1000 / nullif(v_sold,0));

    v_sub := v_sub + v_refund;
    v_lines := v_lines || jsonb_build_object(
      'product_id', v_pid, 'name', v_item->>'name', 'unit', coalesce(v_item->>'unit','piece'),
      'factor', v_factor, 'milli', v_milli,
      'unit_price', v_unit_net, 'line_total', v_refund);

    update public.products set stock_milli = stock_milli + (v_milli * v_factor), updated_at = now()
      where id = v_pid and store_id = v_store;
  end loop;

  /* لو ده بيرجّع باقي الفاتورة: المبلغ = بالظبط اللي اتدفع ناقص اللي اترجع قبل كده */
  if not exists (
    select 1 from public.sale_items si
     where si.sale_id = v_orig
       and si.milli > coalesce((select sum(si2.milli) from public.sale_items si2
                                  join public.sales s2 on s2.id = si2.sale_id
                                 where s2.type='return' and s2.ref_invoice_id = v_orig and not s2.void
                                   and si2.product_id = si.product_id), 0)
  ) then
    select coalesce(sum(s.subtotal),0) into v_prior_sub
      from public.sales s where s.type='return' and s.ref_invoice_id = v_orig and not s.void;
    v_sub := v_net_orig - v_prior_sub;
  end if;

  if v_mode = 'added' then
    v_vat := round(v_sub * v_bp / 10000); v_total := v_sub + v_vat;
  else
    v_total := v_sub; v_vat := round(v_total * v_bp::numeric / (10000 + v_bp));
  end if;

  insert into public.sales (id, store_id, register_id, invoice_no, type, ref_invoice_id, ref_no, shift_id, cashier_id, cashier_name, pay_method, subtotal, discount, vat, vat_bp, vat_mode, total, paid, change, reason, created_at)
  select v_ret_id, v_store, v_reg, v_no, 'return', v_orig, s.invoice_no, nullif(p_payload->>'shift_id','')::uuid, v_user,
         coalesce(v_cashier_name,''), coalesce(p_payload->>'pay_method','cash'), v_sub, 0, v_vat, v_bp, v_mode, v_total, v_total, 0,
         p_payload->>'reason', v_created
    from public.sales s where s.id = v_orig;

  insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret_id, case when coalesce(p_payload->>'pay_method','cash') in ('cash','card','visa','wallet') then coalesce(p_payload->>'pay_method','cash') else 'cash' end, v_total); insert into public.sale_items (sale_id, store_id, product_id, name, unit, factor, milli, unit_price, line_total)
  select v_ret_id, v_store, (l->>'product_id')::uuid, l->>'name', coalesce(l->>'unit','piece'),
         coalesce((l->>'factor')::int,1), (l->>'milli')::bigint, (l->>'unit_price')::bigint, (l->>'line_total')::bigint
    from jsonb_array_elements(v_lines) l;

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, v_cashier_name, 'return',
          'مرتجع ' || (v_total::numeric/100)::text || ' على فاتورة ' || coalesce(p_payload->>'ref_no','') || ' — ' || coalesce(p_payload->>'reason',''),
          'invoice:' || v_no);

  return jsonb_build_object('ok', true, 'invoice_no', v_no, 'total', v_total, 'vat', v_vat, 'subtotal', v_sub);
end; $function$;

-- 5) إلغاء جلسات المستخدم عند إيقافه أو تغيير رقمه السري
CREATE OR REPLACE FUNCTION public.pos_user_set_active(p_token uuid, p_user_id uuid, p_active boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'manage_users');
  if p_user_id = v_u and not p_active then
    raise exception 'مش ممكن توقف حسابك انت' using errcode = '22023';
  end if;
  update public.store_users set active = p_active, updated_at = now()
   where id = p_user_id and store_id = v_s;
  if not found then
    raise exception 'المستخدم مش موجود في المحل ده' using errcode = '22023';
  end if;
  if not p_active then
    delete from public.store_sessions where store_id = v_s and user_id = p_user_id;
  end if;
  insert into public.audit_log (store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u),
          case when p_active then 'user_enable' else 'user_disable' end,
          (select name from public.store_users where id = p_user_id), p_user_id::text);
  return jsonb_build_object('id', p_user_id, 'active', p_active);
end;
$function$;

CREATE OR REPLACE FUNCTION public.pos_user_reset_pin(p_token uuid, p_user_id uuid, p_pin text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'manage_users');
  if length(coalesce(p_pin,'')) < 4 then
    raise exception 'الرقم السري لازم ٤ أرقام على الأقل' using errcode = '22023';
  end if;
  update public.store_users set pin_hash = crypt(p_pin, gen_salt('bf')), updated_at = now()
   where id = p_user_id and store_id = v_s;
  if not found then
    raise exception 'المستخدم مش موجود في المحل ده' using errcode = '22023';
  end if;
  delete from public.store_sessions where store_id = v_s and user_id = p_user_id;
  insert into public.audit_log (store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'user_reset_pin',
          (select name from public.store_users where id = p_user_id), p_user_id::text);
  return jsonb_build_object('id', p_user_id, 'pin_reset', true);
end;
$function$;

CREATE OR REPLACE FUNCTION public.pos_user_save(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_id uuid; v_name text; v_role_id uuid; v_pin text; v_role_key text;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'manage_users');
  perform public.seed_store_roles(v_s);
  v_id := nullif(p_payload->>'id','')::uuid;
  v_name := trim(coalesce(p_payload->>'name',''));
  v_role_id := nullif(p_payload->>'role_id','')::uuid;
  v_pin := nullif(p_payload->>'pin','');

  if v_name = '' then
    raise exception 'اسم المستخدم مطلوب' using errcode = '22023';
  end if;
  if v_role_id is null or not exists (select 1 from public.store_roles where id = v_role_id and store_id = v_s) then
    raise exception 'اختار دور صحيح للمستخدم' using errcode = '22023';
  end if;
  select key into v_role_key from public.store_roles where id = v_role_id;
  -- عمود role القديم بيتحدّث مع الدور عشان فحص المدير القديم يفضل شغال
  if v_id is null then
    if v_pin is null or length(v_pin) < 4 then
      raise exception 'الرقم السري مطلوب (٤ أرقام على الأقل)' using errcode = '22023';
    end if;
    insert into public.store_users (store_id, name, role, role_id, pin_hash)
    values (v_s, v_name, case when v_role_key = 'manager' then 'manager' else 'cashier' end, v_role_id,
            crypt(v_pin, gen_salt('bf')))
    returning id into v_id;
  else
    if not exists (select 1 from public.store_users where id = v_id and store_id = v_s) then
      raise exception 'المستخدم مش موجود في المحل ده' using errcode = '22023';
    end if;
    update public.store_users
       set name = v_name, role_id = v_role_id,
           role = case when v_role_key = 'manager' then 'manager' else 'cashier' end,
           updated_at = now()
     where id = v_id and store_id = v_s;
    if v_pin is not null then
      if length(v_pin) < 4 then
        raise exception 'الرقم السري لازم ٤ أرقام على الأقل' using errcode = '22023';
      end if;
      update public.store_users set pin_hash = crypt(v_pin, gen_salt('bf')), updated_at = now()
       where id = v_id and store_id = v_s;
      delete from public.store_sessions where store_id = v_s and user_id = v_id;
    end if;
  end if;

  insert into public.audit_log (store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'user_save', v_name, v_id::text);

  return (select jsonb_build_object('id', u.id, 'name', u.name, 'role_id', u.role_id, 'active', u.active)
            from public.store_users u where u.id = v_id);
end;
$function$;

-- 6) wrapper لحفظ العميل + تسجيل خروج من السيرفر
CREATE OR REPLACE FUNCTION public.pos_customer_save(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  perform public.require_perm(p_token, 'customers');
  return public.pos_customer_save_impl(p_token, p_payload);
end;
$function$;
grant execute on function public.pos_customer_save(uuid, jsonb) to anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.pos_logout(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  delete from public.store_sessions where token = p_token and kind in ('session','approval');
  return jsonb_build_object('ok', true);
end;
$function$;
grant execute on function public.pos_logout(uuid) to anon, authenticated, service_role;

-- 7) trial_requests إدخال بس
-- trial_requests: إدخال عام بس بقيود، والقراءة/الإدارة لأدمن المنصة فقط
drop policy if exists "public read trial" on public.trial_requests;
drop policy if exists "public insert trial" on public.trial_requests;
drop policy if exists "auth manage requests" on public.trial_requests;
create policy "public insert trial" on public.trial_requests
  for INSERT to anon, authenticated
  with check (
    coalesce(status,'new') = 'new'
    and length(trim(coalesce(name,''))) between 1 and 120
    and length(coalesce(phone,'')) <= 40
    and length(coalesce(email,'')) <= 160
    and length(coalesce(system_slug,'')) <= 60
  );
create policy "platform admin manage trial" on public.trial_requests
  for ALL to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());


-- 7ب) النسخ الاحتياطية بصلاحية الإعدادات، والمنتجات/الصلاحيات لجلسة مستخدم نشط،
-- وموافقة المدير ما تنفعش لو المدير اتوقف
CREATE OR REPLACE FUNCTION public.pos_backup_get(p_token uuid, p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_payload jsonb;
begin
  select store_id into v_store from public.require_perm(p_token, 'settings');
  select payload into v_payload from public.store_backups where id = p_id and store_id = v_store;
  if v_payload is null then raise exception 'النسخة غير موجودة'; end if;
  return jsonb_build_object('ok', true, 'payload', v_payload);
end $function$;

CREATE OR REPLACE FUNCTION public.pos_backup_list(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_out jsonb;
begin
  select store_id into v_store from public.require_perm(p_token, 'settings');
  select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'day', b.day, 'bytes', b.bytes, 'row_counts', b.row_counts, 'created_at', b.created_at) order by b.day desc), '[]'::jsonb)
    into v_out from public.store_backups b where b.store_id = v_store;
  return jsonb_build_object('ok', true, 'backups', v_out);
end $function$;

CREATE OR REPLACE FUNCTION public.pos_backup_restore(p_token uuid, p_id uuid, p_pin text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_store uuid; v_payload jsonb; v_day date; u public.store_users; v_t text; v_arr jsonb; v_sales jsonb;
  v_counts jsonb := '{}'::jsonb;
  v_del text[] := array['sale_payments','sale_items','customer_ledger','supplier_payments','supplier_invoices','goods_receipt_lines','product_batches','goods_receipts','purchase_order_lines','purchase_orders','stock_moves','sales','shifts','promotions','products','categories','customers','suppliers','store_printers'];
  v_ins text[] := array['categories','products','customers','suppliers','shifts','purchase_orders','purchase_order_lines','goods_receipts','goods_receipt_lines','product_batches','supplier_invoices','supplier_payments','sales','sale_items','sale_payments','customer_ledger','stock_moves','promotions','store_printers'];
begin
  select store_id into v_store from public.require_perm(p_token, 'settings');
  select * into u from public.store_users where store_id = v_store and role = 'manager' and active and pin_hash is not null and crypt(p_pin, pin_hash) = pin_hash limit 1;
  if not found then raise exception 'الرقم السري للمدير غلط' using errcode='28000'; end if;
  select payload, day into v_payload, v_day from public.store_backups where id = p_id and store_id = v_store;
  if v_payload is null then raise exception 'النسخة غير موجودة'; end if;
  foreach v_t in array v_del loop
    execute format('delete from public.%I where store_id = $1', v_t) using v_store;
  end loop;
  v_sales := coalesce((select jsonb_agg(e - 'ref_invoice_id') from jsonb_array_elements(coalesce(v_payload->'sales','[]'::jsonb)) e), '[]'::jsonb);
  foreach v_t in array v_ins loop
    v_arr := case when v_t = 'sales' then v_sales else coalesce(v_payload->v_t, '[]'::jsonb) end;
    execute format('insert into public.%I select * from jsonb_populate_recordset(null::public.%I, $1)', v_t, v_t) using v_arr;
    v_counts := v_counts || jsonb_build_object(v_t, jsonb_array_length(v_arr));
  end loop;
  update public.sales s set ref_invoice_id = (e->>'ref_invoice_id')::uuid
    from jsonb_array_elements(coalesce(v_payload->'sales','[]'::jsonb)) e
   where s.store_id = v_store and s.id = (e->>'id')::uuid and nullif(e->>'ref_invoice_id','') is not null;
  update public.stores set
    name = coalesce(v_payload->'store'->>'name', name),
    address = coalesce(v_payload->'store'->>'address', address),
    phone = coalesce(v_payload->'store'->>'phone', phone),
    tax_reg_no = coalesce(v_payload->'store'->>'tax_reg_no', tax_reg_no),
    vat_bp = coalesce((v_payload->'store'->>'vat_bp')::int, vat_bp),
    vat_mode = coalesce(v_payload->'store'->>'vat_mode', vat_mode),
    scale_mode = coalesce(v_payload->'store'->>'scale_mode', scale_mode),
    qr_payload = coalesce(v_payload->'store'->>'qr_payload', qr_payload),
    invoice_start = coalesce((v_payload->'store'->>'invoice_start')::int, invoice_start),
    loyalty_earn_per = coalesce((v_payload->'store'->>'loyalty_earn_per')::numeric, loyalty_earn_per),
    loyalty_point_value = coalesce((v_payload->'store'->>'loyalty_point_value')::numeric, loyalty_point_value)
  where id = v_store;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, u.id, u.name, 'restore_backup', 'استرجاع نسخة احتياطية ليوم ' || v_day, 'backup:' || p_id::text);
  return jsonb_build_object('ok', true, 'day', v_day, 'row_counts', v_counts);
end $function$;

CREATE OR REPLACE FUNCTION public.pos_products(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_cost boolean;
begin
  select store_id, user_id into v_s, v_u from public.require_session(p_token);
  v_cost := public.has_perm(v_s, v_u, 'view_cost');
  return coalesce((
    select jsonb_agg(to_jsonb(p) || jsonb_build_object(
             'buy_price', case when v_cost then p.buy_price else null end,
             'cost_visible', v_cost))
      from public.products p where p.store_id = v_s), '[]'::jsonb);
end;
$function$;

CREATE OR REPLACE FUNCTION public.pos_me_perms(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_role text; v_role_id uuid; v_perms text[];
begin
  select store_id, user_id into v_s, v_u from public.require_session(p_token);
  select u.role, u.role_id into v_role, v_role_id from public.store_users u where u.id = v_u;
  select coalesce(array_agg(p.key order by p.key), '{}')
    into v_perms
    from public.permissions p
   where public.has_perm(v_s, v_u, p.key);
  return jsonb_build_object('store_id', v_s, 'user_id', v_u, 'role', v_role,
                            'role_id', v_role_id, 'perms', to_jsonb(v_perms));
end;
$function$;

CREATE OR REPLACE FUNCTION public.assert_manager_approval(p_store uuid, p_approval uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  if p_approval is null or not exists (
    select 1 from public.store_sessions ss
      join public.store_users u on u.id = ss.user_id and u.store_id = ss.store_id and u.active and u.role = 'manager'
     where ss.token = p_approval and ss.store_id = p_store and ss.kind = 'approval' and ss.expires_at > now()
  ) then
    raise exception 'موافقة المدير مطلوبة (أو انتهت صلاحيتها)' using errcode = '28000';
  end if;
end;
$function$;

CREATE OR REPLACE FUNCTION public.assert_manager_approval(p_store uuid, p_approval uuid, p_op_id uuid DEFAULT NULL::uuid, p_amount bigint DEFAULT NULL::bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare a public.approvals;
begin
  if p_approval is null then raise exception 'موافقة المدير مطلوبة (أو انتهت صلاحيتها)' using errcode='28000'; end if;
  select a.* into a from public.approvals a
    join public.store_users u on u.id = a.user_id and u.store_id = a.store_id and u.active and u.role = 'manager'
   where a.token = p_approval and a.store_id = p_store and a.spent_at is null and a.expires_at > now();
  if not found then
    if exists (select 1 from public.store_sessions ss
                 join public.store_users u on u.id = ss.user_id and u.store_id = ss.store_id and u.active and u.role = 'manager'
                where ss.token = p_approval and ss.store_id = p_store and ss.kind = 'approval' and ss.expires_at > now()) then
      return;
    end if;
    raise exception 'موافقة المدير مطلوبة (أو انتهت صلاحيتها)' using errcode='28000';
  end if;
  if p_op_id is not null and a.op_id is not null and a.op_id <> p_op_id then
    raise exception 'الموافقة دي لعملية تانية' using errcode='28000';
  end if;
  if p_amount is not null and a.amount_pi is not null and a.amount_pi <> p_amount then
    raise exception 'الموافقة دي لمبلغ تاني' using errcode='28000';
  end if;
  update public.approvals set spent_at = now(), spent_ref = coalesce(p_op_id, a.op_id) where token = a.token;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (p_store, a.user_id, a.user_name, 'approval_used',
          'موافقة مدير استُخدمت — ' || coalesce(a.kind,'عملية'),
          'op:' || coalesce((coalesce(p_op_id,a.op_id))::text,'-'));
end; $function$;

-- 8) سحب تنفيذ _impl والدوال الداخلية من العميل
-- سحب تنفيذ كل دوال _impl من العميل: الدخول من الـwrapper بس اللي بيفحص
-- الصلاحية. الـwrappers نفسها SECURITY DEFINER فالنداء الداخلي شغال بصلاحية المالك.
do $$
declare r record;
begin
  for r in
    select p.oid::regprocedure as sig
      from pg_proc p
      join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and (p.proname like '%\_impl' escape '\'
            or p.proname in ('assert_manager_approval','consume_batches','has_perm',
                             'next_doc_no','pos_after_register','pos_customers_set_group',
                             'products_category_sync','promo_apply','require_perm','require_session',
                             'sale_items_batch_sync','sales_shift_guard','seed_store_roles',
                             'stock_move_from_sale_item','subscription_active',
                             'supplier_balance','supplier_invoice_paid'))
  loop
    execute format('revoke execute on function %s from public, anon, authenticated', r.sig);
  end loop;
end $$;

commit;
