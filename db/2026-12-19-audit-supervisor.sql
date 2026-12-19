-- =====================================================================
-- سجل تدقيق append-only + موافقة مشرف — 2026-12-19
-- الموجود أصلًا: جدول audit_log وتسجيل سيرفر للإلغاء/المرتجع/الخصم/
-- تخفيض السعر/حفظ وإيقاف المستخدم وتصفير الرقم السري، وموافقة مدير
-- إلزامية دايمًا (من غير حد أدنى) للإلغاء والمرتجع وأي خصم يدوي وأي
-- سعر أقل من سعر البيع — أشد من حد ١٠٪ المقترح، فما اتغيّرتش.
-- الفجوات اللي الملف ده بيسدها:
--   ١) audit_log كان قابل للتعديل/الحذف/الإدخال المباشر من authenticated.
--   ٢) pos_audit كان بيطلب صلاحية view_audit للإدخال (الكاشير العادي
--      ما يقدرش يزامن قيوده) وبيثق في user_name/action/at من العميل.
--   ٣) مفيش قراءة سيرفر للسجل؛ الشاشة كانت بتقرأ المحلي بس.
-- يتشغّل مرة واحدة في Supabase SQL Editor. آمن لإعادة التشغيل.
-- =====================================================================
begin;

-- ١) append-only: سحب أي صلاحية مباشرة، وسياسة قراءة بس للمصادقين
revoke all on table public.audit_log from public, anon, authenticated;
drop policy if exists audit_log_store_isolation on public.audit_log;
drop policy if exists audit_log_select_own_store on public.audit_log;
create policy audit_log_select_own_store on public.audit_log
  for select to authenticated using (store_id = public.current_store_id());
-- anon policy (audit_log_no_anon) بتفضل زي ما هي: ممنوع كليًا.

-- منع التعديل/الحذف حتى على مالك الجدول من أي دالة عادية.
-- الصيانة الاستثنائية: alter table ... disable trigger audit_log_append_only;
create or replace function public.audit_log_block_change()
returns trigger language plpgsql security definer set search_path to 'public'
as $function$
begin
  raise exception 'سجل التدقيق append-only — التعديل والحذف ممنوعين' using errcode = '42501';
end;
$function$;
revoke execute on function public.audit_log_block_change() from public, anon, authenticated;
drop trigger if exists audit_log_append_only on public.audit_log;
create trigger audit_log_append_only
  before update or delete on public.audit_log
  for each row execute function public.audit_log_block_change();

-- ٢) إدخال قيد من العميل (مزامنة أوفلاين): أي مستخدم نشط يقدر يضيف
-- قيده هو بس؛ الاسم من قاعدة البيانات، والأكشن/التفاصيل محدودين،
-- والوقت ما يبقاش في المستقبل ولا أقدم من سنة.
create or replace function public.pos_audit(p_token uuid, p_payload jsonb)
returns jsonb language plpgsql security definer set search_path to 'public', 'extensions'
as $function$
declare v_store uuid; v_user uuid; v_name text; v_action text; v_at timestamptz;
begin
  select store_id, user_id into v_store, v_user from public.require_session(p_token);
  select name into v_name from public.store_users where id = v_user;
  v_action := left(coalesce(nullif(btrim(p_payload->>'action'), ''), 'other'), 60);
  v_at := coalesce((p_payload->>'at')::timestamptz, now());
  if v_at > now() + interval '1 day' or v_at < now() - interval '1 year' then v_at := now(); end if;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref, at)
  values (v_store, v_user, coalesce(v_name, ''), v_action,
          left(p_payload->>'details', 1000), left(p_payload->>'ref', 200), v_at);
  return jsonb_build_object('ok', true);
end;
$function$;
grant execute on function public.pos_audit(uuid, jsonb) to anon, authenticated, service_role;
revoke execute on function public.pos_audit_impl(uuid, jsonb) from public, anon, authenticated;

-- ٣) قراءة السجل من السيرفر بصلاحية view_audit
create or replace function public.pos_audit_list(p_token uuid, p_limit int default 300)
returns jsonb language plpgsql security definer set search_path to 'public', 'extensions'
as $function$
declare v_store uuid; v_user uuid;
begin
  select * into v_store, v_user from public.require_perm(p_token, 'view_audit');
  return coalesce((
    select jsonb_agg(row_to_json(a)::jsonb order by a.at desc)
    from (select id, store_id, at, user_id, user_name, action, details, ref
            from public.audit_log where store_id = v_store
           order by at desc limit least(greatest(coalesce(p_limit, 300), 1), 1000)) a
  ), '[]'::jsonb);
end;
$function$;
grant execute on function public.pos_audit_list(uuid, int) to anon, authenticated, service_role;

commit;
