-- ===== رجوع الصلاحيات زي ما كانت =====
-- محمد كان يقصد «تاريخ صلاحية» مش «صلاحيات»، فبنرجّع فحص الصلاحيات وموافقة المدير بالـ PIN
-- زي الأصل بالحرف (نفس تعريفات السكيما الأصلية).

CREATE OR REPLACE FUNCTION public.has_perm(p_store uuid, p_user uuid, p_perm text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
  select coalesce((
    select true
      from public.store_users u
      join public.store_roles r on r.id = u.role_id
      join public.role_permissions rp on rp.role_id = r.id and rp.perm = p_perm
     where u.id = p_user and u.store_id = p_store and u.active
     limit 1
  ), false)
  or coalesce((
    select true from public.store_users u
     where u.id = p_user and u.store_id = p_store and u.active and u.role = 'manager'
     limit 1
  ), false);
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

CREATE OR REPLACE FUNCTION public.pos_me_perms(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_role text; v_role_id uuid; v_perms text[];
begin
  select s.store_id, s.user_id into v_s, v_u
    from public.store_sessions s
   where s.token = p_token and s.kind = 'session' and s.expires_at > now();
  if v_s is null then
    raise exception 'انتهت الجلسة — سجّل الدخول من جديد' using errcode = '28000';
  end if;
  select u.role, u.role_id into v_role, v_role_id from public.store_users u where u.id = v_u;
  select coalesce(array_agg(p.key order by p.key), '{}')
    into v_perms
    from public.permissions p
   where public.has_perm(v_s, v_u, p.key);
  return jsonb_build_object('store_id', v_s, 'user_id', v_u, 'role', v_role,
                            'role_id', v_role_id, 'perms', to_jsonb(v_perms));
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
  if v_store is null then raise exception 'انتهت الجلسة — سجّل الدخول من جديد' using errcode='28000'; end if;
  select * into u from public.store_users where store_id = v_store and role = 'manager' and active and pin_hash is not null and crypt(p_pin, pin_hash) = pin_hash limit 1;
  if not found then raise exception 'الرقم السري للمدير غلط' using errcode='28000'; end if;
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
    end if;
  end if;

  insert into public.audit_log (store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'user_save', v_name, v_id::text);

  return (select jsonb_build_object('id', u.id, 'name', u.name, 'role_id', u.role_id, 'active', u.active)
            from public.store_users u where u.id = v_id);
end;
$function$;
