-- ===== تعديل / رفض / حذف أوامر الشراء — 2026-12-19 =====
-- لازم الملف ده يتنفذ على السيرفر قبل ما الواجهة تترفع، وإلا أزرار
-- التعديل/الرفض/الحذف هتقول «لسه مش مفعّل على السيرفر».
-- آمن يتنفذ أكتر من مرة (CREATE OR REPLACE بس، من غير تغيير جداول).
--
-- الحالات: draft (مسودة) / received (مستلم) / cancelled (مرفوض/ملغي).
--   pos_po_reject        : مسودة -> cancelled، من غير أي أثر على المخزون.
--   pos_po_delete        : حذف أي حالة. لو مستلم: عكس الاستلام الأول
--                          (مخزون/دفعات/حركات/فاتورة المورد/الدفع النقدي
--                          التلقائي) وبعدين حذف الأمر والاستلام.
--   pos_po_edit_received : تعديل المستلم في ترانزاكشن واحدة: عكس الاستلام
--                          القديم كله وبعدين تطبيق السطور الجديدة زي
--                          pos_receive، فالنتيجة الصافية = الفرق بس.
-- تعديل المسودة موجود أصلاً في pos_po_save (payload.id) فمش مكرر هنا.
--
-- قرارات مقصودة:
-- * المخزون السالب مسموح: لو البضاعة اتباعت خلاص والعكس هيخلي الرصيد
--   تحت الصفر، العملية بتكمل (المدير أكد برقمه السري في الواجهة) وبيتسجل
--   تحذير في الـ audit وبيرجع في warnings عشان يظهر للمستخدم. المنع كان
--   هيقفل التعديل على أي أمر اتباع منه حاجة، وده عكس المطلوب.
-- * buy_price: عكس المتوسط المرجح بنفس معادلة pos_receive (need =
--   milli*factor)، ولو الرصيد بعد العكس صفر أو أقل بنسيب السعر زي ما هو
--   (best-effort) بدل ما نخترع سعر.
-- * الدفعات: اللي اتباع من الدفعة (FEFO) بيتحفظ حسابه؛ عند إعادة التطبيق
--   كمية الدفعة الجديدة = الكمية الجديدة ناقص اللي اتباع، فمجموع الدفعات
--   مايزيدش عن المخزون الفعلي.
-- * فاتورة المورد والدفع النقدي «التلقائيين» بتوع الاستلام بس هما اللي
--   بيتلغوا/يتحسبوا من جديد (notes المميزة بتاعة pos_receive_v2).
--   أي دفعة يدوية مربوطة بالفاتورة بتفضل زي ما هي (فلوس اتدفعت فعلاً)
--   وبيتفك ربطها بالفاتورة، ولو المورد اتغير بتفضل على المورد القديم.
-- * حركات المخزون: مش بنمسح القديمة، بنسجل حركة عكس adjust_out وبعدين
--   adjust_in بالجديد، فالسجل يفضل قابل للمراجعة.
-- الصلاحية: purchase_manage (الاستلام نفسه فضل receive_stock زي ما هو)،
-- ورقم سر المدير بيتطلب في الواجهة قبل أي تعديل/رفض/حذف.

-- ---------- تفاصيل أمر الشراء + سطور الاستلام الفعلية ----------
-- نفس pos_po_detail القديمة مع إضافة receipt / receipt_lines / pay_mode
-- عشان تعديل المستلم يفتح على اللي اتستلم فعلاً مش المتوقع.
CREATE OR REPLACE FUNCTION public.pos_po_detail(p_token uuid, p_po uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'purchase_manage');
  if not exists (select 1 from public.purchase_orders where id = p_po and store_id = v_s) then
    raise exception 'أمر الشراء مش موجود' using errcode = '22023';
  end if;
  return jsonb_build_object(
    'po', (select to_jsonb(o) from public.purchase_orders o where o.id = p_po),
    'lines', coalesce((select jsonb_agg(jsonb_build_object('product_id', l.product_id, 'name', l.name,
              'unit', l.unit, 'factor', l.factor, 'milli', l.milli, 'expected_cost', l.expected_cost)
              order by l.name)
              from public.purchase_order_lines l where l.po_id = p_po), '[]'::jsonb),
    'receipt', (select to_jsonb(r) from public.goods_receipts r
                 where r.po_id = p_po and r.store_id = v_s
                 order by r.received_at, r.receipt_no limit 1),
    'receipt_lines', coalesce((select jsonb_agg(jsonb_build_object('product_id', l.product_id, 'name', l.name,
              'unit', l.unit, 'factor', l.factor, 'milli', l.milli, 'unit_cost', l.unit_cost)
              order by l.name)
              from public.goods_receipt_lines l
              join public.goods_receipts r on r.id = l.receipt_id
             where r.po_id = p_po and r.store_id = v_s), '[]'::jsonb),
    'pay_mode', case when exists (
              select 1 from public.supplier_payments p
              join public.supplier_invoices i on i.id = p.invoice_id
              join public.goods_receipts r on r.id = i.receipt_id
             where r.po_id = p_po and r.store_id = v_s
               and p.notes = 'دفع نقدي مع الاستلام')
            then 'cash' else 'credit' end);
end;
$function$;

revoke all on function public.pos_po_detail(p_token uuid, p_po uuid) from public;
grant execute on function public.pos_po_detail(p_token uuid, p_po uuid) to anon;
grant execute on function public.pos_po_detail(p_token uuid, p_po uuid) to authenticated;
grant execute on function public.pos_po_detail(p_token uuid, p_po uuid) to service_role;

-- ---------- عكس استلام أمر شراء (داخلي) ----------
-- بيعكس المخزون والدفعات والحركات وفاتورة/دفع المورد التلقائيين.
-- p_keep_receipt=true (تعديل): بيخلي أقدم استلام (من غير سطور) عشان
-- إعادة التطبيق تكتب عليه بنفس رقمه، وبيحذف أي استلامات إضافية.
-- p_keep_receipt=false (حذف): بيحذف الاستلامات كلها.
-- بيرجع: old_total, old_supplier_id, was_cash, receipt_id, receipt_no,
--        consumed {product_id: {milli, expiry, batch_no}}, touched [product_id]
CREATE OR REPLACE FUNCTION public.pos_po_reverse_received(
  p_store uuid, p_user uuid, p_po uuid, p_keep_receipt boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_uname text; v_old_total bigint := 0; v_old_sup uuid; v_was_cash boolean := false;
  v_keep uuid; v_keep_no int; v_consumed jsonb := '{}'::jsonb; v_touched jsonb := '[]'::jsonb;
  r record; l record; v_need bigint; v_stock bigint; v_buy bigint; v_pname text;
  v_batch_qty bigint; v_batch_expiry date; v_batch_no text;
begin
  select name into v_uname from public.store_users where id = p_user;
  select supplier_id into v_old_sup from public.purchase_orders
   where id = p_po and store_id = p_store;

  select id, receipt_no into v_keep, v_keep_no from public.goods_receipts
   where po_id = p_po and store_id = p_store
   order by received_at, receipt_no limit 1;
  if v_keep is null then
    return jsonb_build_object('old_total', 0, 'old_supplier_id', v_old_sup,
      'was_cash', false, 'receipt_id', null, 'receipt_no', null,
      'consumed', v_consumed, 'touched', v_touched, 'had_receipt', false);
  end if;

  select coalesce(sum(total_cost), 0) into v_old_total from public.goods_receipts
   where po_id = p_po and store_id = p_store;

  -- اللي اتباع من دفعات كل صنف قبل ما الدفعات تتمسح (عشان إعادة التطبيق)
  for r in
    select gl.product_id,
           sum(gl.milli * coalesce(gl.factor, 1)) as need
      from public.goods_receipt_lines gl
      join public.goods_receipts gr on gr.id = gl.receipt_id
     where gr.po_id = p_po and gr.store_id = p_store and gl.product_id is not null
     group by gl.product_id
  loop
    select coalesce(sum(b.qty_milli), 0) into v_batch_qty
      from public.product_batches b
      join public.goods_receipts gr on gr.id = b.receipt_id
     where gr.po_id = p_po and gr.store_id = p_store and b.product_id = r.product_id;
    v_batch_expiry := null; v_batch_no := null;
    select b.expiry, b.batch_no into v_batch_expiry, v_batch_no
      from public.product_batches b
      join public.goods_receipts gr on gr.id = b.receipt_id
     where gr.po_id = p_po and gr.store_id = p_store and b.product_id = r.product_id
     order by b.created_at limit 1;
    v_consumed := v_consumed || jsonb_build_object(r.product_id::text, jsonb_build_object(
      'milli', greatest(r.need - v_batch_qty, 0),
      'expiry', v_batch_expiry, 'batch_no', v_batch_no));
    v_touched := v_touched || to_jsonb(r.product_id::text);
  end loop;

  -- عكس المخزون سطر سطر (نفس ترتيب/معادلة pos_receive بالعكس)
  for l in
    select gl.*, gr.receipt_no
      from public.goods_receipt_lines gl
      join public.goods_receipts gr on gr.id = gl.receipt_id
     where gr.po_id = p_po and gr.store_id = p_store
     order by gl.product_id nulls last, gl.id
  loop
    if l.product_id is null then continue; end if;
    v_need := l.milli * coalesce(l.factor, 1);
    select stock_milli, coalesce(buy_price, 0), name into v_stock, v_buy, v_pname
      from public.products where id = l.product_id and store_id = p_store for update;
    if v_pname is null then continue; end if; -- الصنف اتمسح: مفيش مخزون نعكسه
    update public.products
       set stock_milli = stock_milli - v_need,
           buy_price = case when (v_stock - v_need) > 0
                            then greatest(round(((v_stock * v_buy) - (v_need * l.unit_cost))::numeric
                                                / (v_stock - v_need)), 0)
                            else v_buy end,
           updated_at = now()
     where id = l.product_id and store_id = p_store;
    insert into public.stock_moves (store_id, product_id, kind, qty_milli, unit_cost,
                                    reason, note, ref_type, ref_id, user_id, user_name)
    values (p_store, l.product_id, 'adjust_out', v_need, l.unit_cost,
            'عكس استلام أمر شراء', 'تعديل/حذف أمر شراء مستلم',
            'receipt_reverse', l.receipt_no::text, p_user, v_uname);
  end loop;

  -- الدفعات بتاعة الاستلامات دي
  delete from public.product_batches b
   using public.goods_receipts gr
   where b.receipt_id = gr.id and gr.po_id = p_po and gr.store_id = p_store;

  -- الدفع النقدي التلقائي + فاتورة المورد التلقائية (اليدوي يفضل وبيتفك ربطه)
  select exists (
    select 1 from public.supplier_payments p
    join public.supplier_invoices i on i.id = p.invoice_id
    join public.goods_receipts gr on gr.id = i.receipt_id
   where gr.po_id = p_po and gr.store_id = p_store
     and p.notes = 'دفع نقدي مع الاستلام') into v_was_cash;

  delete from public.supplier_payments p
   using public.supplier_invoices i, public.goods_receipts gr
   where p.invoice_id = i.id and i.receipt_id = gr.id
     and gr.po_id = p_po and gr.store_id = p_store
     and p.notes = 'دفع نقدي مع الاستلام';

  update public.supplier_payments p set invoice_id = null
    from public.supplier_invoices i, public.goods_receipts gr
   where p.invoice_id = i.id and i.receipt_id = gr.id
     and gr.po_id = p_po and gr.store_id = p_store
     and i.notes = 'فاتورة استلام بضاعة';

  delete from public.supplier_invoices i
   using public.goods_receipts gr
   where i.receipt_id = gr.id and gr.po_id = p_po and gr.store_id = p_store
     and i.notes = 'فاتورة استلام بضاعة';

  -- سطور الاستلام والاستلامات نفسها
  delete from public.goods_receipt_lines gl
   using public.goods_receipts gr
   where gl.receipt_id = gr.id and gr.po_id = p_po and gr.store_id = p_store;
  if p_keep_receipt then
    delete from public.goods_receipts
     where po_id = p_po and store_id = p_store and id <> v_keep;
  else
    delete from public.goods_receipts where po_id = p_po and store_id = p_store;
    v_keep := null;
  end if;

  return jsonb_build_object('old_total', v_old_total, 'old_supplier_id', v_old_sup,
    'was_cash', v_was_cash, 'receipt_id', v_keep, 'receipt_no', v_keep_no,
    'consumed', v_consumed, 'touched', v_touched, 'had_receipt', true);
end;
$function$;

revoke all on function public.pos_po_reverse_received(uuid, uuid, uuid, boolean) from public;
revoke all on function public.pos_po_reverse_received(uuid, uuid, uuid, boolean) from anon;
revoke all on function public.pos_po_reverse_received(uuid, uuid, uuid, boolean) from authenticated;
grant execute on function public.pos_po_reverse_received(uuid, uuid, uuid, boolean) to service_role;

-- ---------- رفض مسودة ----------
CREATE OR REPLACE FUNCTION public.pos_po_reject(p_token uuid, p_po uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_po public.purchase_orders;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'purchase_manage');
  perform set_config('app.store_id', v_s::text, true);
  select * into v_po from public.purchase_orders
   where id = p_po and store_id = v_s for update;
  if not found then
    raise exception 'أمر الشراء مش موجود' using errcode = '22023';
  end if;
  if v_po.status <> 'draft' then
    raise exception 'الرفض للمسودة بس — الأمر ده %',
      case v_po.status when 'received' then 'مستلم خلاص' else 'مرفوض/ملغي أصلاً' end
      using errcode = '22023';
  end if;
  update public.purchase_orders set status = 'cancelled' where id = p_po;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'po_reject',
          'رفض أمر شراء رقم ' || v_po.po_no::text || ' — ' || v_po.expected_total::text || ' قرش',
          'po:' || p_po::text);
  return jsonb_build_object('ok', true, 'id', p_po, 'po_no', v_po.po_no, 'status', 'cancelled');
end;
$function$;

revoke all on function public.pos_po_reject(p_token uuid, p_po uuid) from public;
grant execute on function public.pos_po_reject(p_token uuid, p_po uuid) to anon;
grant execute on function public.pos_po_reject(p_token uuid, p_po uuid) to authenticated;
grant execute on function public.pos_po_reject(p_token uuid, p_po uuid) to service_role;

-- ---------- حذف أمر شراء (مع عكس الاستلام لو مستلم) ----------
CREATE OR REPLACE FUNCTION public.pos_po_delete(p_token uuid, p_po uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_s uuid; v_u uuid; v_po public.purchase_orders; v_rev jsonb;
  v_warnings jsonb := '[]'::jsonb;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'purchase_manage');
  perform set_config('app.store_id', v_s::text, true);
  select * into v_po from public.purchase_orders
   where id = p_po and store_id = v_s for update;
  if not found then
    raise exception 'أمر الشراء مش موجود' using errcode = '22023';
  end if;

  -- عكس أي استلام مربوط (المستلم أساساً، وأي استلام شاذ على مسودة/ملغي)
  v_rev := public.pos_po_reverse_received(v_s, v_u, p_po, false);

  select coalesce(jsonb_agg(p.name), '[]'::jsonb) into v_warnings
    from public.products p
   where p.store_id = v_s and p.stock_milli < 0
     and p.id::text in (select jsonb_array_elements_text(coalesce(v_rev->'touched', '[]'::jsonb)));

  delete from public.purchase_orders where id = p_po and store_id = v_s;

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'po_delete',
          'حذف أمر شراء رقم ' || v_po.po_no::text || ' (' || v_po.status || ')'
          || case when coalesce((v_rev->>'had_receipt')::boolean, false)
                  then ' — اتعكس استلام ' || coalesce(v_rev->>'old_total', '0') || ' قرش'
                       || case when coalesce((v_rev->>'was_cash')::boolean, false)
                               then ' والدفع النقدي بتاعه' else ' وفاتورة المورد' end
                  else '' end
          || case when jsonb_array_length(v_warnings) > 0
                  then ' — تحذير: مخزون سالب بعد العكس: ' || v_warnings::text else '' end,
          'po:' || p_po::text);

  return jsonb_build_object('ok', true, 'id', p_po, 'po_no', v_po.po_no,
    'deleted', true, 'status_was', v_po.status,
    'reversed_total', coalesce((v_rev->>'old_total')::bigint, 0),
    'warnings', v_warnings,
    'supplier_balance', public.supplier_balance(v_s, v_po.supplier_id));
end;
$function$;

revoke all on function public.pos_po_delete(p_token uuid, p_po uuid) from public;
grant execute on function public.pos_po_delete(p_token uuid, p_po uuid) to anon;
grant execute on function public.pos_po_delete(p_token uuid, p_po uuid) to authenticated;
grant execute on function public.pos_po_delete(p_token uuid, p_po uuid) to service_role;

-- ---------- تعديل أمر شراء مستلم (عكس + إعادة تطبيق = الفرق بس) ----------
-- payload: {id, supplier_id, notes, pay_mode? ('cash'|'credit'، الافتراضي
--           نفس طريقة الدفع الأصلية), lines:[{product_id,name,unit,factor,
--           milli, expected_cost|unit_cost}]}
CREATE OR REPLACE FUNCTION public.pos_po_edit_received(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_s uuid; v_u uuid; v_uname text; v_po public.purchase_orders;
  v_sup uuid; v_rev jsonb; v_receipt uuid; v_no int; v_inv uuid;
  v_total bigint := 0; v_cash boolean; l jsonb;
  v_pid uuid; v_milli bigint; v_factor bigint; v_cost bigint; v_need bigint;
  v_stock bigint; v_buy bigint; v_pname text;
  v_consumed_milli bigint; v_batch_qty bigint;
  v_warnings jsonb := '[]'::jsonb; v_touched text[] := '{}';
begin
  select * into v_s, v_u from public.require_perm(p_token, 'purchase_manage');
  perform set_config('app.store_id', v_s::text, true);
  select name into v_uname from public.store_users where id = v_u;

  select * into v_po from public.purchase_orders
   where id = nullif(p_payload->>'id', '')::uuid and store_id = v_s for update;
  if not found then
    raise exception 'أمر الشراء مش موجود' using errcode = '22023';
  end if;
  if v_po.status <> 'received' then
    raise exception 'الأمر ده مش مستلم — المسودة بتتعدل من حفظ المسودة' using errcode = '22023';
  end if;
  v_sup := nullif(p_payload->>'supplier_id', '')::uuid;
  if v_sup is null or not exists (select 1 from public.suppliers where id = v_sup and store_id = v_s) then
    raise exception 'اختار مورد صحيح' using errcode = '22023';
  end if;
  if jsonb_array_length(coalesce(p_payload->'lines', '[]'::jsonb)) = 0 then
    raise exception 'أمر الشراء لازم يكون فيه صنف واحد على الأقل' using errcode = '22023';
  end if;
  for l in select * from jsonb_array_elements(p_payload->'lines') loop
    if coalesce((l->>'milli')::bigint, 0) <= 0 then
      raise exception 'كمية غير صحيحة في %', coalesce(l->>'name', '') using errcode = '22023';
    end if;
    if coalesce((l->>'expected_cost')::bigint, (l->>'unit_cost')::bigint, 0) <= 0 then
      raise exception 'تكلفة غير صحيحة في %', coalesce(l->>'name', '') using errcode = '22023';
    end if;
    if nullif(l->>'product_id', '') is not null and not exists (
         select 1 from public.products
          where id = (l->>'product_id')::uuid and store_id = v_s) then
      raise exception 'الصنف مش موجود في المحل ده: %', coalesce(l->>'name', '') using errcode = '22023';
    end if;
  end loop;

  -- ١) عكس الاستلام القديم كله (مخزون/دفعات/حركات/فاتورة/دفع نقدي)
  v_rev := public.pos_po_reverse_received(v_s, v_u, v_po.id, true);
  v_receipt := nullif(v_rev->>'receipt_id', '')::uuid;
  v_no := (v_rev->>'receipt_no')::int;
  v_cash := case coalesce(nullif(p_payload->>'pay_mode', ''), '')
              when 'cash' then true
              when 'credit' then false
              else coalesce((v_rev->>'was_cash')::boolean, false) end;
  select coalesce(array_agg(t.x), '{}') into v_touched
    from jsonb_array_elements_text(coalesce(v_rev->'touched', '[]'::jsonb)) as t(x);

  -- استلام مفقود (بيانات قديمة): نعمل استلام جديد برقم جديد
  if v_receipt is null then
    v_no := public.next_doc_no(v_s, 'receipt');
    insert into public.goods_receipts (store_id, supplier_id, po_id, receipt_no,
                                        received_by, received_by_name, notes)
    values (v_s, v_sup, v_po.id, v_no, v_u, v_uname, 'تعديل أمر شراء مستلم')
    returning id into v_receipt;
  end if;

  -- ٢) تطبيق السطور الجديدة زي pos_receive بالظبط
  delete from public.purchase_order_lines where po_id = v_po.id;
  for l in select * from jsonb_array_elements(p_payload->'lines') loop
    v_pid := nullif(l->>'product_id', '')::uuid;
    v_milli := (l->>'milli')::bigint;
    v_factor := coalesce((l->>'factor')::bigint, 1);
    v_cost := coalesce((l->>'expected_cost')::bigint, (l->>'unit_cost')::bigint);
    v_need := v_milli * v_factor;
    v_total := v_total + round(v_cost::numeric * v_milli::numeric / 1000);

    insert into public.purchase_order_lines (po_id, store_id, product_id, name, unit,
                                             factor, milli, expected_cost, line_total)
    values (v_po.id, v_s, v_pid, coalesce(l->>'name', 'صنف'), coalesce(l->>'unit', 'piece'),
            v_factor::int, v_milli, v_cost, round(v_cost::numeric * v_milli::numeric / 1000));
    insert into public.goods_receipt_lines (receipt_id, store_id, product_id, name, unit,
                                            factor, milli, unit_cost, line_total)
    values (v_receipt, v_s, v_pid, coalesce(l->>'name', 'صنف'), coalesce(l->>'unit', 'piece'),
            v_factor::int, v_milli, v_cost, round(v_cost::numeric * v_milli::numeric / 1000));

    if v_pid is not null then
      if not (v_pid::text = any (v_touched)) then
        v_touched := v_touched || v_pid::text;
      end if;
      select stock_milli, coalesce(buy_price, 0), name into v_stock, v_buy, v_pname
        from public.products where id = v_pid and store_id = v_s for update;
      update public.products
         set stock_milli = stock_milli + v_need,
             buy_price = case when (v_stock + v_need) > 0
                              then round(((v_stock * v_buy) + (v_need * v_cost))::numeric
                                         / (v_stock + v_need))
                              else v_cost end,
             updated_at = now()
       where id = v_pid and store_id = v_s;

      -- الدفعة: الكمية الجديدة ناقص اللي كان اتباع من الدفعة القديمة
      v_consumed_milli := coalesce((v_rev->'consumed'->v_pid::text->>'milli')::bigint, 0);
      v_batch_qty := greatest(v_need - v_consumed_milli, 0);
      if v_consumed_milli > 0 then -- سطور مكررة لنفس الصنف: اللي اتباع يتحسب مرة واحدة
        v_rev := jsonb_set(v_rev, array['consumed', v_pid::text, 'milli'],
                           to_jsonb(greatest(v_consumed_milli - v_need, 0)));
      end if;
      if v_batch_qty > 0 then
        insert into public.product_batches (store_id, product_id, batch_no, expiry,
                                            qty_milli, unit_cost, supplier_id, receipt_id)
        values (v_s, v_pid,
                coalesce(nullif(l->>'batch_no', ''),
                         nullif(v_rev->'consumed'->v_pid::text->>'batch_no', '')),
                coalesce(nullif(l->>'expiry', '')::date,
                         nullif(v_rev->'consumed'->v_pid::text->>'expiry', '')::date),
                v_batch_qty, v_cost, v_sup, v_receipt);
      end if;

      insert into public.stock_moves (store_id, product_id, kind, qty_milli, unit_cost,
                                      reason, note, ref_type, ref_id, user_id, user_name)
      values (v_s, v_pid, 'adjust_in', v_need, v_cost,
              'تعديل استلام أمر شراء', 'إعادة تطبيق بعد عكس الاستلام القديم',
              'receipt', v_no::text, v_u, v_uname);
    end if;
  end loop;

  -- ٣) الأمر والاستلام وفاتورة المورد والدفع النقدي بالإجمالي الجديد
  update public.purchase_orders
     set supplier_id = v_sup, expected_total = v_total,
         notes = nullif(p_payload->>'notes', '')
   where id = v_po.id and store_id = v_s;
  update public.goods_receipts
     set supplier_id = v_sup, total_cost = v_total
   where id = v_receipt;

  if v_total > 0 then
    insert into public.supplier_invoices (store_id, supplier_id, receipt_id, invoice_no,
                                           issued_at, total, notes)
    values (v_s, v_sup, v_receipt, 'R' || v_no::text, current_date, v_total,
            'فاتورة استلام بضاعة')
    returning id into v_inv;
    if v_cash then
      insert into public.supplier_payments (store_id, supplier_id, invoice_id, amount,
                                            method, paid_at, notes, created_by, created_by_name)
      values (v_s, v_sup, v_inv, v_total, 'cash', current_date,
              'دفع نقدي مع الاستلام', v_u, v_uname);
    end if;
  end if;

  select coalesce(jsonb_agg(p.name), '[]'::jsonb) into v_warnings
    from public.products p
   where p.store_id = v_s and p.stock_milli < 0 and p.id::text = any (v_touched);

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, v_uname, 'po_edit_received',
          'تعديل أمر شراء مستلم رقم ' || v_po.po_no::text || ': '
          || coalesce(v_rev->>'old_total', '0') || ' -> ' || v_total::text || ' قرش'
          || case when v_sup is distinct from v_po.supplier_id
                  then ' — المورد اتغير' else '' end
          || case when v_cash then ' — مدفوع نقدي' else ' — على الحساب' end
          || case when jsonb_array_length(v_warnings) > 0
                  then ' — تحذير: مخزون سالب بعد التعديل: ' || v_warnings::text else '' end,
          'po:' || v_po.id::text);

  return jsonb_build_object('ok', true, 'id', v_po.id, 'po_no', v_po.po_no,
    'status', 'received', 'receipt_no', v_no,
    'old_total', coalesce((v_rev->>'old_total')::bigint, 0), 'total_cost', v_total,
    'pay_mode', case when v_cash then 'cash' else 'credit' end,
    'warnings', v_warnings,
    'supplier_balance', public.supplier_balance(v_s, v_sup));
end;
$function$;

revoke all on function public.pos_po_edit_received(p_token uuid, p_payload jsonb) from public;
grant execute on function public.pos_po_edit_received(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_po_edit_received(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_po_edit_received(p_token uuid, p_payload jsonb) to service_role;
