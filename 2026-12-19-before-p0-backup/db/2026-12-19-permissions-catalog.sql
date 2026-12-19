-- ===== كتالوج الصلاحيات + المجموعات الافتراضية للأدوار =====
-- المشكلة: جدول permissions كان فاضي، فشاشة «الأدوار والصلاحيات» ماكانتش بتطلع
-- أي مربعات، وكل الأدوار بتبان زي بعض. الحل: بنملأ الكتالوج بالصلاحيات اللي
-- التطبيق فعلاً بيستخدمها، وبنوزّع الافتراضي على الأدوار التلاتة المبدئية.

insert into public.permissions (key, name_ar, grp) values
  ('sell',             'البيع',                    'selling'),
  ('refund',           'المرتجع',                  'selling'),
  ('exchange',         'الاستبدال',                'selling'),
  ('discount',         'الخصم',                    'selling'),
  ('void_sale',        'إلغاء فاتورة',             'selling'),
  ('delete_sale',      'حذف فاتورة نهائي',         'selling'),
  ('edit_price',       'تعديل سعر البيع',          'money'),
  ('view_cost',        'عرض سعر الشراء والتكلفة',  'money'),
  ('customers',        'العملاء',                  'selling'),
  ('shift_open',       'فتح وردية',                'shift'),
  ('shift_close',      'تقفيل وردية',              'shift'),
  ('inventory_edit',   'تعديل المخزون والأصناف',   'inventory'),
  ('receive_stock',    'استلام بضاعة',             'inventory'),
  ('purchase_manage',  'المشتريات والموردين',      'purchase'),
  ('pay_supplier',     'دفع الموردين',             'purchase'),
  ('view_reports',     'التقارير',                 'reports'),
  ('view_audit',       'سجل التعديلات',            'reports'),
  ('manage_users',     'إدارة المستخدمين',         'admin'),
  ('manage_roles',     'إدارة الأدوار والصلاحيات', 'admin'),
  ('settings',         'الإعدادات',                'admin')
on conflict (key) do update set name_ar = excluded.name_ar, grp = excluded.grp;

-- الأدوار المبدئية لكل محل + ربط المستخدمين القدامى (الدالة الأصلية بتعمل الاتنين)
do $$
declare s record;
begin
  for s in select id from public.stores loop
    perform public.seed_store_roles(s.id);
  end loop;
end $$;

-- المجموعة الافتراضية للكاشير: شغل الكاشير بس (بيع، مرتجع، استبدال، خصم، عملاء، وردية)
insert into public.role_permissions (role_id, perm)
select r.id, p.key
  from public.store_roles r
  join public.permissions p on p.key in ('sell','refund','exchange','discount','customers','shift_open','shift_close')
 where r.key = 'cashier'
on conflict do nothing;

-- أمين المخزن: المخزون والاستلام والمشتريات والتقارير
insert into public.role_permissions (role_id, perm)
select r.id, p.key
  from public.store_roles r
  join public.permissions p on p.key in ('receive_stock','inventory_edit','view_cost','view_reports','purchase_manage')
 where r.key = 'stock'
on conflict do nothing;

-- المدير: كل حاجة
insert into public.role_permissions (role_id, perm)
select r.id, p.key
  from public.store_roles r
  join public.permissions p on true
 where r.key = 'manager'
on conflict do nothing;
