-- ===== حذف مستخدم نهائياً من غير ما التاريخ يبوظ — 2026-12-19 =====
-- المشكلة: مفيش حذف للمستخدمين، إيقاف بس. والحذف المباشر من store_users
-- هيتفشل أصلاً عشان مفاتيح خارجية من غير ON DELETE:
--   sales.cashier_id / shifts.cashier_id / stock_moves.user_id /
--   goods_receipts.received_by / purchase_orders.created_by /
--   supplier_payments.created_by
-- (store_sessions.user_id بس اللي ON DELETE CASCADE).
-- كل الجداول دي حافظة اسم الموظف كنص جنب الرابط (cashier_name /
-- user_name / received_by_name / created_by_name)، فالحل: نكمّل الاسم
-- لو فاضي، وبعدين نصفّر الرابط، وبعدين نمسح المستخدم. الفواتير
-- والتقارير القديمة تفضل شايلة الاسم زي ما هي.
-- audit_log وapprovals مالهمش مفتاح خارجي وحافظين user_name؛
-- الـ audit append-only (تريجر بيمنع التعديل) فمش بنلمسه خالص،
-- والـ approvals بنصفّر user_id بس. register_claims بنصفّر user_id.
-- الحماية: مدير بس (صلاحية manage_users + role=manager)، نفس المحل،
-- ممنوع حذف النفس، ممنوع حذف آخر مدير شغال، والجلسات بتتلغي.
-- آمن يتنفذ أكتر من مرة (CREATE OR REPLACE).

CREATE OR REPLACE FUNCTION public.pos_user_delete(p_token uuid, p_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_s uuid; v_u uuid; v_target public.store_users; v_name text;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'manage_users');
  perform set_config('app.store_id', v_s::text, true);

  if not exists (select 1 from public.store_users
                  where id = v_u and store_id = v_s and active and role = 'manager') then
    raise exception 'حذف المستخدمين للمدير بس' using errcode = '42501';
  end if;
  if p_user_id is null then
    raise exception 'اختار المستخدم اللي هيتحذف' using errcode = '22023';
  end if;
  if p_user_id = v_u then
    raise exception 'مش ممكن تحذف حسابك انت' using errcode = '22023';
  end if;

  select * into v_target from public.store_users
   where id = p_user_id and store_id = v_s
   for update;
  if not found then
    raise exception 'المستخدم مش موجود في المحل ده' using errcode = '22023';
  end if;
  v_name := v_target.name;

  if v_target.active and v_target.role = 'manager'
     and not exists (select 1 from public.store_users
                      where store_id = v_s and id <> p_user_id
                        and active and role = 'manager') then
    raise exception 'ده آخر مدير شغال في المحل — عيّن مدير تاني الأول' using errcode = '22023';
  end if;

  -- ١) نكمّل اسم الموظف في أي صف قديم الاسم فيه فاضي، وبعدين نصفّر الرابط
  update public.sales
     set cashier_name = case when coalesce(btrim(cashier_name), '') = '' then v_name else cashier_name end,
         cashier_id = null
   where store_id = v_s and cashier_id = p_user_id;

  update public.shifts
     set cashier_name = case when coalesce(btrim(cashier_name), '') = '' then v_name else cashier_name end,
         cashier_id = null
   where store_id = v_s and cashier_id = p_user_id;

  update public.stock_moves
     set user_name = coalesce(nullif(btrim(user_name), ''), v_name),
         user_id = null
   where store_id = v_s and user_id = p_user_id;

  update public.goods_receipts
     set received_by_name = coalesce(nullif(btrim(received_by_name), ''), v_name),
         received_by = null
   where store_id = v_s and received_by = p_user_id;

  update public.purchase_orders
     set created_by_name = coalesce(nullif(btrim(created_by_name), ''), v_name),
         created_by = null
   where store_id = v_s and created_by = p_user_id;

  update public.supplier_payments
     set created_by_name = coalesce(nullif(btrim(created_by_name), ''), v_name),
         created_by = null
   where store_id = v_s and created_by = p_user_id;

  -- ٢) جداول من غير مفتاح خارجي: الاسم محفوظ، نصفّر الرابط بس
  --    (audit_log append-only فمش بيتلعب فيه، واسمه محفوظ أصلاً)
  update public.approvals
     set user_name = coalesce(nullif(btrim(user_name), ''), v_name),
         user_id = null
   where store_id = v_s and user_id = p_user_id;

  update public.register_claims
     set user_id = null
   where store_id = v_s and user_id = p_user_id;

  -- ٣) إلغاء الجلسات وبعدين الحذف النهائي
  delete from public.store_sessions where store_id = v_s and user_id = p_user_id;
  delete from public.store_users where id = p_user_id and store_id = v_s;

  insert into public.audit_log (store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u),
          'user_delete', v_name, p_user_id::text);

  return jsonb_build_object('ok', true, 'id', p_user_id, 'name', v_name, 'deleted', true);
end;
$function$;

revoke all on function public.pos_user_delete(p_token uuid, p_user_id uuid) from public;
grant execute on function public.pos_user_delete(p_token uuid, p_user_id uuid) to anon;
grant execute on function public.pos_user_delete(p_token uuid, p_user_id uuid) to authenticated;
grant execute on function public.pos_user_delete(p_token uuid, p_user_id uuid) to service_role;
