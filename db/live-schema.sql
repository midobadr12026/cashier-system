create extension if not exists pgcrypto;

create table if not exists public.app_settings (
  key text not null,
  value text not null,
  updated_at timestamp with time zone not null default now()
);

create table if not exists public.approvals (
  token uuid not null default gen_random_uuid(),
  store_id uuid not null,
  user_id uuid,
  user_name text,
  kind text,
  op_id uuid,
  amount_pi bigint,
  created_at timestamp with time zone not null default now(),
  expires_at timestamp with time zone not null default (now() + '30 days'::interval),
  spent_at timestamp with time zone,
  spent_ref uuid
);

create table if not exists public.audit_log (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  at timestamp with time zone not null default now(),
  user_id uuid,
  user_name text,
  action text not null,
  details text,
  ref text
);

create table if not exists public.categories (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  name text not null,
  active boolean not null default true,
  created_at timestamp with time zone not null default now()
);

create table if not exists public.customer_ledger (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  customer_id uuid not null,
  sale_id uuid,
  kind text not null,
  amount bigint not null default 0,
  points bigint not null default 0,
  note text,
  user_name text,
  created_at timestamp with time zone not null default now(),
  method text,
  op_id text
);

create table if not exists public.customers (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  name text not null,
  phone text,
  address text,
  notes text,
  credit_limit bigint not null default 0,
  balance bigint not null default 0,
  points bigint not null default 0,
  active boolean not null default true,
  created_at timestamp with time zone not null default now(),
  branch_group_id uuid
);

create table if not exists public.doc_sequences (
  store_id uuid not null,
  kind text not null,
  next_no integer not null default 1001
);

create table if not exists public.goods_receipt_lines (
  id uuid not null default gen_random_uuid(),
  receipt_id uuid not null,
  store_id uuid not null,
  product_id uuid,
  name text not null,
  unit text not null default 'piece'::text,
  factor integer not null default 1,
  milli bigint not null default 0,
  unit_cost bigint not null default 0,
  line_total bigint not null default 0
);

create table if not exists public.goods_receipts (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  supplier_id uuid not null,
  po_id uuid,
  receipt_no integer not null,
  received_at timestamp with time zone not null default now(),
  received_by uuid,
  received_by_name text,
  total_cost bigint not null default 0,
  notes text,
  op_id text
);

create table if not exists public.invoice_blocks (
  store_id uuid not null,
  register_id text not null,
  device_id text not null,
  block_no integer not null,
  block_start integer not null,
  block_end integer not null,
  next_no integer not null,
  created_at timestamp with time zone not null default now()
);

create table if not exists public.invoice_sequences (
  store_id uuid not null,
  register_id text not null,
  next_no integer not null default 1001
);

create table if not exists public.permissions (
  key text not null,
  name_ar text not null,
  grp text not null default 'general'::text
);

create table if not exists public.platform_admins (
  auth_user_id uuid not null,
  email text,
  created_at timestamp with time zone not null default now()
);

create table if not exists public.product_batches (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  product_id uuid not null,
  batch_no text,
  expiry date,
  qty_milli bigint not null default 0,
  unit_cost bigint not null default 0,
  supplier_id uuid,
  receipt_id uuid,
  created_at timestamp with time zone not null default now()
);

create table if not exists public.products (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  name text not null,
  barcode text not null,
  item_code text,
  category text,
  unit text not null default 'piece'::text,
  carton_factor integer not null default 1,
  buy_price bigint not null default 0,
  sell_price bigint not null default 0,
  stock_milli bigint not null default 0,
  min_milli bigint not null default 0,
  expiry_date date,
  active boolean not null default true,
  updated_at timestamp with time zone not null default now(),
  category_id uuid,
  archived boolean not null default false
);

create table if not exists public.promotions (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  name text not null,
  kind text not null,
  scope text not null default 'product'::text,
  product_id uuid,
  category text,
  value_bp integer,
  value_amount bigint,
  min_qty_milli bigint,
  bundle_price bigint,
  buy_milli bigint,
  free_milli bigint,
  starts_at timestamp with time zone not null default now(),
  ends_at timestamp with time zone,
  active boolean not null default true,
  created_at timestamp with time zone not null default now(),
  created_by text
);

create table if not exists public.purchase_order_lines (
  id uuid not null default gen_random_uuid(),
  po_id uuid not null,
  store_id uuid not null,
  product_id uuid,
  name text not null,
  unit text not null default 'piece'::text,
  factor integer not null default 1,
  milli bigint not null default 0,
  expected_cost bigint not null default 0,
  line_total bigint not null default 0
);

create table if not exists public.purchase_orders (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  supplier_id uuid not null,
  po_no integer not null,
  status text not null default 'draft'::text,
  expected_total bigint not null default 0,
  notes text,
  created_by uuid,
  created_by_name text,
  created_at timestamp with time zone not null default now(),
  received_at timestamp with time zone,
  received_by_name text
);

create table if not exists public.register_claims (
  store_id uuid not null,
  register_id text not null,
  device_id text not null,
  user_id uuid,
  claimed_at timestamp with time zone not null default now(),
  last_seen timestamp with time zone not null default now(),
  instance_id text
);

create table if not exists public.role_permissions (
  role_id uuid not null,
  perm text not null
);

create table if not exists public.sale_items (
  id uuid not null default gen_random_uuid(),
  sale_id uuid not null,
  store_id uuid not null,
  product_id uuid,
  name text not null,
  unit text not null default 'piece'::text,
  factor integer not null default 1,
  milli bigint not null,
  unit_price bigint not null,
  line_total bigint not null,
  discount bigint not null default 0,
  promo text
);

create table if not exists public.sale_payments (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  sale_id uuid not null,
  method text not null,
  amount bigint not null,
  created_at timestamp with time zone not null default now()
);

create table if not exists public.sales (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  register_id text not null default '1'::text,
  invoice_no integer not null,
  type text not null default 'sale'::text,
  ref_invoice_id uuid,
  ref_no integer,
  shift_id uuid,
  cashier_id uuid,
  cashier_name text not null,
  pay_method text not null default 'cash'::text,
  subtotal bigint not null default 0,
  discount bigint not null default 0,
  vat bigint not null default 0,
  vat_bp integer not null default 1400,
  vat_mode text not null default 'included'::text,
  total bigint not null default 0,
  paid bigint not null default 0,
  change bigint not null default 0,
  reason text,
  void boolean not null default false,
  voided_at timestamp with time zone,
  voided_by text,
  created_at timestamp with time zone not null default now(),
  deleted_at timestamp with time zone,
  deleted_by text,
  delete_reason text,
  restored_at timestamp with time zone,
  customer_id uuid,
  credit_amount bigint not null default 0,
  points_earned bigint not null default 0,
  points_used bigint not null default 0
);

create table if not exists public.settings (
  key text not null,
  value text
);

create table if not exists public.shifts (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  register_id text not null default '1'::text,
  cashier_id uuid,
  cashier_name text not null,
  opened_at timestamp with time zone not null default now(),
  opening_float bigint not null default 0,
  closed_at timestamp with time zone,
  counted_cash bigint,
  expected_cash bigint,
  over_short bigint,
  invoice_count integer default 0,
  net_total bigint default 0,
  sales_total bigint default 0,
  ret_total bigint default 0,
  cash_total bigint default 0,
  card_total bigint default 0,
  closed_by text,
  status text not null default 'open'::text,
  created_at timestamp with time zone not null default now(),
  wallet_total bigint not null default 0,
  visa_total bigint not null default 0,
  credit_total bigint not null default 0
);

create table if not exists public.stock_moves (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  product_id uuid not null,
  kind text not null,
  qty_milli bigint not null,
  unit_cost bigint not null default 0,
  reason text,
  note text,
  ref_type text,
  ref_id text,
  user_id uuid,
  user_name text,
  created_at timestamp with time zone not null default now()
);

create table if not exists public.stock_transfer_lines (
  id uuid not null default gen_random_uuid(),
  transfer_id uuid not null,
  store_id uuid not null,
  product_id uuid not null,
  name text not null,
  unit text not null default 'piece'::text,
  factor integer not null default 1,
  milli bigint not null default 0,
  unit_cost bigint not null default 0
);

create table if not exists public.stock_transfers (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  transfer_no integer not null,
  to_branch text not null,
  status text not null default 'draft'::text,
  notes text,
  created_by_name text,
  created_at timestamp with time zone not null default now(),
  sent_at timestamp with time zone,
  received_at timestamp with time zone
);

create table if not exists public.store_backups (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  day date not null,
  payload jsonb not null,
  bytes integer not null default 0,
  row_counts jsonb not null default '{}'::jsonb,
  created_at timestamp with time zone not null default now()
);

create table if not exists public.store_devices (
  store_id uuid not null,
  device_id text not null,
  register_id uuid not null,
  last_seen timestamp with time zone not null default now(),
  created_at timestamp with time zone not null default now()
);

create table if not exists public.store_printers (
  store_id uuid not null,
  mode text default 'browser'::text,
  paper integer default 80,
  auto boolean default false,
  name text default ''::text,
  updated_at timestamp with time zone default now()
);

create table if not exists public.store_registers (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  number integer not null,
  name text not null,
  active boolean not null default true,
  created_at timestamp with time zone not null default now()
);

create table if not exists public.store_roles (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  key text not null,
  name text not null,
  is_system boolean not null default false,
  created_at timestamp with time zone not null default now()
);

create table if not exists public.store_sessions (
  token uuid not null default gen_random_uuid(),
  store_id uuid not null,
  user_id uuid,
  kind text not null default 'session'::text,
  created_at timestamp with time zone not null default now(),
  expires_at timestamp with time zone not null default (now() + '12:00:00'::interval)
);

create table if not exists public.store_users (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  auth_user_id uuid,
  name text not null,
  role text not null default 'cashier'::text,
  pin_hash text not null,
  active boolean not null default true,
  created_at timestamp with time zone not null default now(),
  role_id uuid,
  updated_at timestamp with time zone not null default now()
);

create table if not exists public.stores (
  id uuid not null default gen_random_uuid(),
  store_code text,
  owner_name text,
  email text,
  is_active boolean not null default true,
  subscription_type text,
  trial_started_at timestamp with time zone default now(),
  subscription_ends_at timestamp with time zone,
  code text,
  name text not null,
  address text,
  phone text,
  tax_reg_no text,
  register_id text not null default '1'::text,
  vat_bp integer not null default 1400,
  vat_mode text not null default 'included'::text,
  scale_mode text not null default 'weight'::text,
  qr_payload text,
  invoice_start integer not null default 1001,
  password_hash text,
  created_at timestamp with time zone not null default now(),
  recovery_hash text,
  loyalty_earn_per bigint not null default 0,
  loyalty_point_value bigint not null default 0,
  branch_group_id uuid,
  branch_name text,
  logo text
);

create table if not exists public.supplier_invoices (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  supplier_id uuid not null,
  receipt_id uuid,
  invoice_no text,
  issued_at date not null default CURRENT_DATE,
  total bigint not null default 0,
  notes text,
  created_at timestamp with time zone not null default now()
);

create table if not exists public.supplier_payments (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  supplier_id uuid not null,
  invoice_id uuid,
  amount bigint not null default 0,
  method text not null default 'cash'::text,
  paid_at date not null default CURRENT_DATE,
  notes text,
  created_by uuid,
  created_by_name text,
  created_at timestamp with time zone not null default now()
);

create table if not exists public.suppliers (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null,
  name text not null,
  phone text,
  notes text,
  opening_balance bigint not null default 0,
  active boolean not null default true,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now()
);

create table if not exists public.systems (
  id uuid not null default gen_random_uuid(),
  name text not null,
  slug text,
  category text,
  monthly_price integer,
  one_time_price integer,
  features jsonb default '[]'::jsonb,
  visible boolean default true,
  created_at timestamp with time zone default now()
);

create table if not exists public.trial_requests (
  id uuid not null default gen_random_uuid(),
  name text not null,
  phone text,
  email text,
  system_slug text,
  status text default 'new'::text,
  created_at timestamp with time zone default now()
);

create table if not exists public.login_attempts (
  key text primary key,
  fail_count integer not null default 0,
  window_started_at timestamp with time zone not null default now(),
  locked_until timestamp with time zone,
  updated_at timestamp with time zone not null default now()
);

alter table public.app_settings add constraint app_settings_pkey PRIMARY KEY (key);
alter table public.approvals add constraint approvals_pkey PRIMARY KEY (token);
alter table public.approvals add constraint approvals_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.audit_log add constraint audit_log_pkey PRIMARY KEY (id);
alter table public.audit_log add constraint audit_log_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.categories add constraint categories_pkey PRIMARY KEY (id);
alter table public.categories add constraint categories_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.categories add constraint categories_store_id_name_key UNIQUE (store_id, name);
alter table public.customer_ledger add constraint customer_ledger_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE;
alter table public.customer_ledger add constraint customer_ledger_kind_check CHECK ((kind = ANY (ARRAY['sale'::text, 'payment'::text, 'return'::text, 'adjust'::text, 'points_earn'::text, 'points_use'::text])));
alter table public.customer_ledger add constraint customer_ledger_pkey PRIMARY KEY (id);
alter table public.customer_ledger add constraint customer_ledger_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.customers add constraint customers_pkey PRIMARY KEY (id);
alter table public.customers add constraint customers_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.doc_sequences add constraint doc_sequences_pkey PRIMARY KEY (store_id, kind);
alter table public.doc_sequences add constraint doc_sequences_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.goods_receipt_lines add constraint goods_receipt_lines_pkey PRIMARY KEY (id);
alter table public.goods_receipt_lines add constraint goods_receipt_lines_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL;
alter table public.goods_receipt_lines add constraint goods_receipt_lines_receipt_id_fkey FOREIGN KEY (receipt_id) REFERENCES goods_receipts(id) ON DELETE CASCADE;
alter table public.goods_receipt_lines add constraint goods_receipt_lines_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.goods_receipts add constraint goods_receipts_pkey PRIMARY KEY (id);
alter table public.goods_receipts add constraint goods_receipts_po_id_fkey FOREIGN KEY (po_id) REFERENCES purchase_orders(id) ON DELETE SET NULL;
alter table public.goods_receipts add constraint goods_receipts_received_by_fkey FOREIGN KEY (received_by) REFERENCES store_users(id);
alter table public.goods_receipts add constraint goods_receipts_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.goods_receipts add constraint goods_receipts_store_id_receipt_no_key UNIQUE (store_id, receipt_no);
alter table public.goods_receipts add constraint goods_receipts_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE RESTRICT;
alter table public.invoice_blocks add constraint invoice_blocks_pkey PRIMARY KEY (store_id, register_id, device_id, block_no);
alter table public.invoice_sequences add constraint invoice_sequences_pkey PRIMARY KEY (store_id, register_id);
alter table public.invoice_sequences add constraint invoice_sequences_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.permissions add constraint permissions_pkey PRIMARY KEY (key);
alter table public.platform_admins add constraint platform_admins_auth_user_id_fkey FOREIGN KEY (auth_user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.platform_admins add constraint platform_admins_pkey PRIMARY KEY (auth_user_id);
alter table public.product_batches add constraint product_batches_pkey PRIMARY KEY (id);
alter table public.product_batches add constraint product_batches_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE;
alter table public.product_batches add constraint product_batches_receipt_id_fkey FOREIGN KEY (receipt_id) REFERENCES goods_receipts(id) ON DELETE SET NULL;
alter table public.product_batches add constraint product_batches_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.product_batches add constraint product_batches_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE SET NULL;
alter table public.products add constraint products_buy_price_check CHECK ((buy_price >= 0));
alter table public.products add constraint products_carton_factor_check CHECK ((carton_factor >= 1));
alter table public.products add constraint products_category_id_fkey FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT;
alter table public.products add constraint products_pkey PRIMARY KEY (id);
alter table public.products add constraint products_sell_price_check CHECK ((sell_price >= 0));
alter table public.products add constraint products_store_id_barcode_key UNIQUE (store_id, barcode);
alter table public.products add constraint products_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.products add constraint products_unit_check CHECK ((unit = ANY (ARRAY['piece'::text, 'carton'::text, 'kg'::text])));
alter table public.promotions add constraint promotions_kind_check CHECK ((kind = ANY (ARRAY['percent'::text, 'amount'::text, 'qty_break'::text, 'bxgy'::text])));
alter table public.promotions add constraint promotions_pkey PRIMARY KEY (id);
alter table public.promotions add constraint promotions_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE;
alter table public.promotions add constraint promotions_scope_check CHECK ((scope = ANY (ARRAY['product'::text, 'category'::text])));
alter table public.promotions add constraint promotions_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.purchase_order_lines add constraint purchase_order_lines_pkey PRIMARY KEY (id);
alter table public.purchase_order_lines add constraint purchase_order_lines_po_id_fkey FOREIGN KEY (po_id) REFERENCES purchase_orders(id) ON DELETE CASCADE;
alter table public.purchase_order_lines add constraint purchase_order_lines_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL;
alter table public.purchase_order_lines add constraint purchase_order_lines_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.purchase_orders add constraint purchase_orders_created_by_fkey FOREIGN KEY (created_by) REFERENCES store_users(id);
alter table public.purchase_orders add constraint purchase_orders_pkey PRIMARY KEY (id);
alter table public.purchase_orders add constraint purchase_orders_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'received'::text, 'cancelled'::text])));
alter table public.purchase_orders add constraint purchase_orders_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.purchase_orders add constraint purchase_orders_store_id_po_no_key UNIQUE (store_id, po_no);
alter table public.purchase_orders add constraint purchase_orders_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE RESTRICT;
alter table public.register_claims add constraint register_claims_pkey PRIMARY KEY (store_id, register_id);
alter table public.role_permissions add constraint role_permissions_perm_fkey FOREIGN KEY (perm) REFERENCES permissions(key) ON DELETE CASCADE;
alter table public.role_permissions add constraint role_permissions_pkey PRIMARY KEY (role_id, perm);
alter table public.role_permissions add constraint role_permissions_role_id_fkey FOREIGN KEY (role_id) REFERENCES store_roles(id) ON DELETE CASCADE;
alter table public.sale_items add constraint sale_items_pkey PRIMARY KEY (id);
alter table public.sale_items add constraint sale_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id);
alter table public.sale_items add constraint sale_items_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE;
alter table public.sale_items add constraint sale_items_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.sale_payments add constraint sale_payments_amount_check CHECK ((amount >= 0));
alter table public.sale_payments add constraint sale_payments_method_check CHECK ((method = ANY (ARRAY['cash'::text, 'card'::text, 'visa'::text, 'wallet'::text, 'credit'::text])));
alter table public.sale_payments add constraint sale_payments_pkey PRIMARY KEY (id);
alter table public.sale_payments add constraint sale_payments_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE;
alter table public.sale_payments add constraint sale_payments_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.sales add constraint sales_cashier_id_fkey FOREIGN KEY (cashier_id) REFERENCES store_users(id);
alter table public.sales add constraint sales_pay_method_check CHECK ((pay_method = ANY (ARRAY['cash'::text, 'card'::text, 'visa'::text, 'wallet'::text, 'split'::text, 'credit'::text])));
alter table public.sales add constraint sales_pkey PRIMARY KEY (id);
alter table public.sales add constraint sales_ref_invoice_id_fkey FOREIGN KEY (ref_invoice_id) REFERENCES sales(id);
alter table public.sales add constraint sales_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES shifts(id);
alter table public.sales add constraint sales_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.sales add constraint sales_store_id_register_id_invoice_no_key UNIQUE (store_id, register_id, invoice_no);
alter table public.sales add constraint sales_type_check CHECK ((type = ANY (ARRAY['sale'::text, 'return'::text])));
alter table public.settings add constraint settings_pkey PRIMARY KEY (key);
alter table public.shifts add constraint shifts_cashier_id_fkey FOREIGN KEY (cashier_id) REFERENCES store_users(id);
alter table public.shifts add constraint shifts_pkey PRIMARY KEY (id);
alter table public.shifts add constraint shifts_status_check CHECK ((status = ANY (ARRAY['open'::text, 'closed'::text])));
alter table public.shifts add constraint shifts_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.stock_moves add constraint stock_moves_kind_check CHECK ((kind = ANY (ARRAY['adjust_in'::text, 'adjust_out'::text, 'waste'::text, 'transfer_out'::text, 'transfer_in'::text, 'count'::text, 'expiry'::text, 'sale'::text, 'return'::text])));
alter table public.stock_moves add constraint stock_moves_pkey PRIMARY KEY (id);
alter table public.stock_moves add constraint stock_moves_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE;
alter table public.stock_moves add constraint stock_moves_qty_milli_check CHECK ((qty_milli > 0));
alter table public.stock_moves add constraint stock_moves_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.stock_moves add constraint stock_moves_user_id_fkey FOREIGN KEY (user_id) REFERENCES store_users(id);
alter table public.stock_transfer_lines add constraint stock_transfer_lines_pkey PRIMARY KEY (id);
alter table public.stock_transfer_lines add constraint stock_transfer_lines_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE;
alter table public.stock_transfer_lines add constraint stock_transfer_lines_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.stock_transfer_lines add constraint stock_transfer_lines_transfer_id_fkey FOREIGN KEY (transfer_id) REFERENCES stock_transfers(id) ON DELETE CASCADE;
alter table public.stock_transfers add constraint stock_transfers_pkey PRIMARY KEY (id);
alter table public.stock_transfers add constraint stock_transfers_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'sent'::text, 'received'::text])));
alter table public.stock_transfers add constraint stock_transfers_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.stock_transfers add constraint stock_transfers_store_id_transfer_no_key UNIQUE (store_id, transfer_no);
alter table public.store_backups add constraint store_backups_pkey PRIMARY KEY (id);
alter table public.store_backups add constraint store_backups_store_id_day_key UNIQUE (store_id, day);
alter table public.store_backups add constraint store_backups_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.store_devices add constraint store_devices_pkey PRIMARY KEY (store_id, device_id);
alter table public.store_devices add constraint store_devices_register_id_fkey FOREIGN KEY (register_id) REFERENCES store_registers(id) ON DELETE CASCADE;
alter table public.store_devices add constraint store_devices_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.store_printers add constraint store_printers_pkey PRIMARY KEY (store_id);
alter table public.store_printers add constraint store_printers_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.store_registers add constraint store_registers_pkey PRIMARY KEY (id);
alter table public.store_registers add constraint store_registers_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.store_registers add constraint store_registers_store_id_number_key UNIQUE (store_id, number);
alter table public.store_roles add constraint store_roles_pkey PRIMARY KEY (id);
alter table public.store_roles add constraint store_roles_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.store_roles add constraint store_roles_store_id_key_key UNIQUE (store_id, key);
alter table public.store_sessions add constraint store_sessions_kind_check CHECK ((kind = ANY (ARRAY['session'::text, 'approval'::text])));
alter table public.store_sessions add constraint store_sessions_pkey PRIMARY KEY (token);
alter table public.store_sessions add constraint store_sessions_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.store_sessions add constraint store_sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES store_users(id) ON DELETE CASCADE;
alter table public.store_users add constraint store_users_auth_user_id_fkey FOREIGN KEY (auth_user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.store_users add constraint store_users_pkey PRIMARY KEY (id);
alter table public.store_users add constraint store_users_role_check CHECK ((role = ANY (ARRAY['manager'::text, 'cashier'::text])));
alter table public.store_users add constraint store_users_role_id_fkey FOREIGN KEY (role_id) REFERENCES store_roles(id) ON DELETE SET NULL;
alter table public.store_users add constraint store_users_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.stores add constraint stores_code_key UNIQUE (code);
alter table public.stores add constraint stores_pkey PRIMARY KEY (id);
alter table public.stores add constraint stores_scale_mode_check CHECK ((scale_mode = ANY (ARRAY['weight'::text, 'value'::text])));
alter table public.stores add constraint stores_subscription_type_check CHECK ((subscription_type = ANY (ARRAY['trial'::text, 'monthly'::text, 'yearly'::text])));
alter table public.stores add constraint stores_vat_bp_check CHECK (((vat_bp >= 0) AND (vat_bp <= 10000)));
alter table public.stores add constraint stores_vat_mode_check CHECK ((vat_mode = ANY (ARRAY['included'::text, 'added'::text])));
alter table public.supplier_invoices add constraint supplier_invoices_pkey PRIMARY KEY (id);
alter table public.supplier_invoices add constraint supplier_invoices_receipt_id_fkey FOREIGN KEY (receipt_id) REFERENCES goods_receipts(id) ON DELETE SET NULL;
alter table public.supplier_invoices add constraint supplier_invoices_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.supplier_invoices add constraint supplier_invoices_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE RESTRICT;
alter table public.supplier_payments add constraint supplier_payments_created_by_fkey FOREIGN KEY (created_by) REFERENCES store_users(id);
alter table public.supplier_payments add constraint supplier_payments_invoice_id_fkey FOREIGN KEY (invoice_id) REFERENCES supplier_invoices(id) ON DELETE SET NULL;
alter table public.supplier_payments add constraint supplier_payments_method_check CHECK ((method = ANY (ARRAY['cash'::text, 'bank'::text, 'check'::text])));
alter table public.supplier_payments add constraint supplier_payments_pkey PRIMARY KEY (id);
alter table public.supplier_payments add constraint supplier_payments_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.supplier_payments add constraint supplier_payments_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE RESTRICT;
alter table public.suppliers add constraint suppliers_pkey PRIMARY KEY (id);
alter table public.suppliers add constraint suppliers_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE;
alter table public.systems add constraint systems_pkey PRIMARY KEY (id);
alter table public.systems add constraint systems_slug_key UNIQUE (slug);
alter table public.trial_requests add constraint trial_requests_pkey PRIMARY KEY (id);

CREATE INDEX approvals_store_idx ON public.approvals USING btree (store_id, op_id);
CREATE INDEX audit_store_idx ON public.audit_log USING btree (store_id, at DESC);
CREATE INDEX batches_product_idx ON public.product_batches USING btree (product_id);
CREATE INDEX batches_store_idx ON public.product_batches USING btree (store_id, expiry);
CREATE INDEX customer_ledger_cust_idx ON public.customer_ledger USING btree (customer_id, created_at DESC);
CREATE UNIQUE INDEX customer_ledger_op_uniq ON public.customer_ledger USING btree (store_id, op_id) WHERE (op_id IS NOT NULL);
CREATE INDEX customer_ledger_store_idx ON public.customer_ledger USING btree (store_id, created_at DESC);
CREATE INDEX customers_branch_group_idx ON public.customers USING btree (branch_group_id);
CREATE INDEX customers_store_idx ON public.customers USING btree (store_id, name);
CREATE UNIQUE INDEX customers_store_phone_idx ON public.customers USING btree (store_id, phone) WHERE ((phone IS NOT NULL) AND (phone <> ''::text));
CREATE UNIQUE INDEX goods_receipts_op_uniq ON public.goods_receipts USING btree (store_id, op_id) WHERE (op_id IS NOT NULL);
CREATE INDEX po_lines_po_idx ON public.purchase_order_lines USING btree (po_id);
CREATE INDEX po_store_idx ON public.purchase_orders USING btree (store_id, created_at DESC);
CREATE INDEX po_supplier_idx ON public.purchase_orders USING btree (supplier_id);
CREATE INDEX products_store_idx ON public.products USING btree (store_id);
CREATE INDEX promotions_store_idx ON public.promotions USING btree (store_id, active, starts_at, ends_at);
CREATE INDEX receipt_lines_receipt_idx ON public.goods_receipt_lines USING btree (receipt_id);
CREATE INDEX receipts_store_idx ON public.goods_receipts USING btree (store_id, received_at DESC);
CREATE INDEX receipts_supplier_idx ON public.goods_receipts USING btree (supplier_id);
CREATE INDEX sale_items_sale_idx ON public.sale_items USING btree (sale_id);
CREATE INDEX sale_items_store_idx ON public.sale_items USING btree (store_id);
CREATE INDEX sale_payments_sale_idx ON public.sale_payments USING btree (sale_id);
CREATE INDEX sale_payments_store_idx ON public.sale_payments USING btree (store_id, created_at DESC);
CREATE INDEX sales_shift_idx ON public.sales USING btree (shift_id);
CREATE INDEX sales_store_idx ON public.sales USING btree (store_id, created_at DESC);
CREATE UNIQUE INDEX sales_store_invoice_uidx ON public.sales USING btree (store_id, invoice_no);
CREATE INDEX shifts_store_idx ON public.shifts USING btree (store_id, status);
CREATE INDEX sinv_store_idx ON public.supplier_invoices USING btree (store_id, issued_at DESC);
CREATE INDEX sinv_supplier_idx ON public.supplier_invoices USING btree (supplier_id);
CREATE INDEX spay_store_idx ON public.supplier_payments USING btree (store_id, paid_at DESC);
CREATE INDEX spay_supplier_idx ON public.supplier_payments USING btree (supplier_id);
CREATE INDEX stock_moves_product_idx ON public.stock_moves USING btree (product_id, created_at DESC);
CREATE INDEX stock_moves_store_idx ON public.stock_moves USING btree (store_id, created_at DESC);
CREATE INDEX store_backups_store_day_idx ON public.store_backups USING btree (store_id, day DESC);
CREATE INDEX store_roles_store_idx ON public.store_roles USING btree (store_id);
CREATE INDEX store_sessions_store_idx ON public.store_sessions USING btree (store_id);
CREATE INDEX store_users_store_idx ON public.store_users USING btree (store_id);
CREATE INDEX stores_branch_group_idx ON public.stores USING btree (branch_group_id);
CREATE UNIQUE INDEX stores_store_code_key ON public.stores USING btree (store_code) WHERE (store_code IS NOT NULL);
CREATE INDEX suppliers_store_idx ON public.suppliers USING btree (store_id, name);
CREATE INDEX transfer_lines_idx ON public.stock_transfer_lines USING btree (transfer_id);

alter table public.app_settings enable row level security;
alter table public.approvals enable row level security;
alter table public.audit_log enable row level security;
alter table public.categories enable row level security;
alter table public.customer_ledger enable row level security;
alter table public.customers enable row level security;
alter table public.doc_sequences enable row level security;
alter table public.goods_receipt_lines enable row level security;
alter table public.goods_receipts enable row level security;
alter table public.invoice_blocks enable row level security;
alter table public.invoice_sequences enable row level security;
alter table public.permissions enable row level security;
alter table public.platform_admins enable row level security;
alter table public.product_batches enable row level security;
alter table public.products enable row level security;
alter table public.promotions enable row level security;
alter table public.purchase_order_lines enable row level security;
alter table public.purchase_orders enable row level security;
alter table public.register_claims enable row level security;
alter table public.role_permissions enable row level security;
alter table public.sale_items enable row level security;
alter table public.sale_payments enable row level security;
alter table public.sales enable row level security;
alter table public.settings enable row level security;
alter table public.shifts enable row level security;
alter table public.stock_moves enable row level security;
alter table public.stock_transfer_lines enable row level security;
alter table public.stock_transfers enable row level security;
alter table public.store_backups enable row level security;
alter table public.store_devices enable row level security;
alter table public.store_printers enable row level security;
alter table public.store_registers enable row level security;
alter table public.store_roles enable row level security;
alter table public.store_sessions enable row level security;
alter table public.store_users enable row level security;
alter table public.stores enable row level security;
alter table public.supplier_invoices enable row level security;
alter table public.supplier_payments enable row level security;
alter table public.suppliers enable row level security;
alter table public.systems enable row level security;
alter table public.trial_requests enable row level security;
alter table public.login_attempts enable row level security;
revoke all on table public.login_attempts from public, anon, authenticated;

create policy audit_log_no_anon on public.audit_log for ALL to anon using (false) with check (false);
create policy audit_log_select_own_store on public.audit_log for select to authenticated using ((store_id = current_store_id()));
create policy categories_select on public.categories for SELECT to public using ((store_id = current_store_id()));
create policy customer_ledger_no_anon on public.customer_ledger for ALL to anon using (false) with check (false);
create policy customer_ledger_store_isolation on public.customer_ledger for ALL to public using ((store_id = current_store_id())) with check ((store_id = current_store_id()));
create policy customers_no_anon on public.customers for ALL to anon using (false) with check (false);
create policy customers_store_isolation on public.customers for ALL to public using ((store_id = current_store_id())) with check ((store_id = current_store_id()));
create policy doc_sequences_select on public.doc_sequences for SELECT to public using ((store_id = current_store_id()));
create policy goods_receipt_lines_select on public.goods_receipt_lines for SELECT to public using ((store_id = current_store_id()));
create policy goods_receipts_select on public.goods_receipts for SELECT to public using ((store_id = current_store_id()));
create policy invoice_sequences_no_anon on public.invoice_sequences for ALL to anon using (false) with check (false);
create policy invoice_sequences_store_isolation on public.invoice_sequences for ALL to authenticated using ((store_id = current_store_id())) with check ((store_id = current_store_id()));
create policy permissions_select on public.permissions for SELECT to public using (((auth.role() = 'authenticated'::text) OR (auth.role() = 'anon'::text)));
create policy platform_admins_no_anon on public.platform_admins for ALL to anon using (false) with check (false);
create policy platform_admins_self on public.platform_admins for ALL to authenticated using ((auth_user_id = auth.uid())) with check ((auth_user_id = auth.uid()));
create policy product_batches_select on public.product_batches for SELECT to public using ((store_id = current_store_id()));
create policy products_no_anon on public.products for ALL to anon using (false) with check (false);
create policy products_store_isolation on public.products for ALL to authenticated using ((store_id = current_store_id())) with check ((store_id = current_store_id()));
create policy promotions_rw on public.promotions for ALL to public using (((store_id)::text = current_setting('app.store_id'::text, true))) with check (((store_id)::text = current_setting('app.store_id'::text, true)));
create policy purchase_order_lines_select on public.purchase_order_lines for SELECT to public using ((store_id = current_store_id()));
create policy purchase_orders_select on public.purchase_orders for SELECT to public using ((store_id = current_store_id()));
create policy role_permissions_select on public.role_permissions for SELECT to public using ((EXISTS ( SELECT 1
   FROM store_roles r
  WHERE ((r.id = role_permissions.role_id) AND (r.store_id = current_store_id())))));
create policy sale_items_no_anon on public.sale_items for ALL to anon using (false) with check (false);
create policy sale_items_store_isolation on public.sale_items for ALL to authenticated using ((store_id = current_store_id())) with check ((store_id = current_store_id()));
create policy sale_payments_no_anon on public.sale_payments for ALL to anon using (false) with check (false);
create policy sale_payments_store_isolation on public.sale_payments for ALL to public using ((store_id = current_store_id())) with check ((store_id = current_store_id()));
create policy sales_no_anon on public.sales for ALL to anon using (false) with check (false);
create policy sales_store_isolation on public.sales for ALL to authenticated using ((store_id = current_store_id())) with check ((store_id = current_store_id()));
create policy "auth manage settings" on public.settings for ALL to authenticated using (true) with check (true);
create policy shifts_no_anon on public.shifts for ALL to anon using (false) with check (false);
create policy shifts_store_isolation on public.shifts for ALL to authenticated using ((store_id = current_store_id())) with check ((store_id = current_store_id()));
create policy stock_moves_select on public.stock_moves for SELECT to public using ((store_id = current_store_id()));
create policy stock_transfer_lines_select on public.stock_transfer_lines for SELECT to public using ((store_id = current_store_id()));
create policy stock_transfers_select on public.stock_transfers for SELECT to public using ((store_id = current_store_id()));
create policy store_roles_select on public.store_roles for SELECT to public using ((store_id = current_store_id()));
create policy store_sessions_no_anon on public.store_sessions for ALL to anon using (false) with check (false);
create policy store_sessions_store_isolation on public.store_sessions for ALL to authenticated using ((store_id = current_store_id())) with check ((store_id = current_store_id()));
create policy store_users_no_anon on public.store_users for ALL to anon using (false) with check (false);
create policy store_users_store_isolation on public.store_users for ALL to authenticated using ((store_id = current_store_id())) with check ((store_id = current_store_id()));
create policy stores_no_anon on public.stores for ALL to anon using (false) with check (false);
create policy stores_store_isolation on public.stores for ALL to authenticated using (((id = current_store_id()) OR is_platform_admin())) with check (((id = current_store_id()) OR is_platform_admin()));
create policy supplier_invoices_select on public.supplier_invoices for SELECT to public using ((store_id = current_store_id()));
create policy supplier_payments_select on public.supplier_payments for SELECT to public using ((store_id = current_store_id()));
create policy suppliers_select on public.suppliers for SELECT to public using ((store_id = current_store_id()));
create policy "auth manage systems" on public.systems for ALL to authenticated using (true) with check (true);
create policy "public read systems" on public.systems for SELECT to public using (true);
create policy "public insert trial" on public.trial_requests for INSERT to anon, authenticated with check (coalesce(status,'new') = 'new' and length(trim(coalesce(name,''))) between 1 and 120 and length(coalesce(phone,'')) <= 40 and length(coalesce(email,'')) <= 160 and length(coalesce(system_slug,'')) <= 60);
create policy "platform admin manage trial" on public.trial_requests for ALL to authenticated using (public.is_platform_admin()) with check (public.is_platform_admin());

CREATE OR REPLACE FUNCTION public.admin_create_store(p_name text, p_code text, p_password text, p_type text DEFAULT 'trial'::text, p_owner text DEFAULT NULL::text, p_phone text DEFAULT NULL::text, p_email text DEFAULT NULL::text, p_ends_at timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_id uuid;
begin
  if not public.is_platform_admin() then
    raise exception 'غير مصرح — لازم تكون أدمن منصة' using errcode = '42501';
  end if;
  insert into public.stores (name, code, store_code, password_hash, subscription_type, subscription_ends_at, phone)
  values (p_name, p_code, p_code, crypt(p_password, gen_salt('bf')), coalesce(p_type,'trial'),
          coalesce(p_ends_at, now() + interval '14 days'), p_phone)
  returning id into v_id;
  return jsonb_build_object('ok', true, 'id', v_id);
end;
$function$


CREATE OR REPLACE FUNCTION public.admin_reset_store_password(p_store uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_pass text;
begin
  if not public.is_platform_admin() then
    raise exception 'غير مصرح — لازم تكون أدمن منصة' using errcode = '42501';
  end if;
  v_pass := lpad((floor(random()*9000) + 1000)::text, 4, '0');
  update public.stores set password_hash = crypt(v_pass, gen_salt('bf')) where id = p_store;
  return v_pass;   -- تترجع مرة واحدة للأدمن، والمخزّن هاش بس
end;
$function$


CREATE OR REPLACE FUNCTION public.admin_set_store_password(p_store uuid, p_password text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  if not public.is_platform_admin() then
    raise exception 'غير مصرح — لازم تكون أدمن منصة' using errcode = '42501';
  end if;
  if p_password is null or length(p_password) < 4 then
    raise exception 'كلمة السر قصيرة' using errcode = '22023';
  end if;
  update public.stores set password_hash = crypt(p_password, gen_salt('bf')) where id = p_store;
  if not found then
    raise exception 'المحل مش موجود' using errcode = 'P0001';
  end if;
  return jsonb_build_object('ok', true);
end;
$function$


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
$function$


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
end; $function$


CREATE OR REPLACE FUNCTION public.consume_batches(p_store uuid, p_product uuid, p_qty bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare b record; v_left bigint := p_qty; v_take bigint;
begin
  if p_qty <= 0 then return; end if;
  for b in select id, qty_milli from public.product_batches
            where store_id = p_store and product_id = p_product and qty_milli > 0
            order by expiry nulls last, created_at
  loop
    exit when v_left <= 0;
    v_take := least(b.qty_milli, v_left);
    update public.product_batches set qty_milli = qty_milli - v_take where id = b.id;
    v_left := v_left - v_take;
  end loop;
end;
$function$


CREATE OR REPLACE FUNCTION public.current_store_id()
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
  -- security definer مقصود: الدالة بتقرأ store_users، ولو نفذت بصلاحيات المستخدم
  -- هيحصل تكرار لا نهائي في سياسات RLS (policy → function → policy).
  select coalesce(
    nullif(current_setting('app.store_id', true), '')::uuid,
    (select store_id from public.store_users where auth_user_id = auth.uid() limit 1)
  );
$function$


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
$function$


CREATE OR REPLACE FUNCTION public.is_platform_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
  select exists (select 1 from public.platform_admins where auth_user_id = auth.uid());
$function$


CREATE OR REPLACE FUNCTION public.next_doc_no(p_store uuid, p_kind text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_no int;
begin
  insert into public.doc_sequences(store_id, kind, next_no)
  values (p_store, p_kind, 1001)
  on conflict (store_id, kind) do nothing;
  update public.doc_sequences set next_no = next_no + 1
   where store_id = p_store and kind = p_kind
  returning next_no - 1 into v_no;
  return v_no;
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_after_register(p_store uuid, p_user uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_mgr uuid;
begin
  perform public.seed_store_roles(p_store);
  select id into v_mgr from public.store_roles where store_id = p_store and key = 'manager';
  update public.store_users set role_id = v_mgr where id = p_user;
end; $function$


CREATE OR REPLACE FUNCTION public.pos_audit(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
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
$function$


CREATE OR REPLACE FUNCTION public.pos_audit_impl(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_store uuid; v_user uuid; v_role text;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  perform set_config('app.store_id', v_store::text, true);
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref, at)
  values (v_store, v_user, coalesce(p_payload->>'user_name',''), coalesce(p_payload->>'action','other'),
          p_payload->>'details', p_payload->>'ref',
          coalesce((p_payload->>'at')::timestamptz, now()));
  return jsonb_build_object('ok', true);
end;
$function$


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
end $function$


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
end $function$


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
end $function$


CREATE OR REPLACE FUNCTION public.pos_backup_take(p_store uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_tables text[] := array['categories','products','customers','suppliers','shifts','purchase_orders','purchase_order_lines','goods_receipts','goods_receipt_lines','product_batches','supplier_invoices','supplier_payments','sales','sale_items','sale_payments','customer_ledger','stock_moves','promotions','store_printers','store_registers'];
  v_payload jsonb := '{}'::jsonb;
  v_counts jsonb := '{}'::jsonb;
  v_t text; v_rows jsonb; v_store jsonb; v_id uuid; v_bytes integer; v_day date := current_date;
begin
  select to_jsonb(s) - 'password_hash' - 'recovery_hash' - 'code' into v_store from public.stores s where s.id = p_store;
  if v_store is null then raise exception 'المحل غير موجود'; end if;
  foreach v_t in array v_tables loop
    execute format('select coalesce(jsonb_agg(to_jsonb(x)), ''[]''::jsonb) from public.%I x where x.store_id = $1', v_t) into v_rows using p_store;
    v_payload := v_payload || jsonb_build_object(v_t, v_rows);
    v_counts := v_counts || jsonb_build_object(v_t, jsonb_array_length(v_rows));
  end loop;
  v_payload := v_payload || jsonb_build_object('store', v_store);
  v_counts := v_counts || jsonb_build_object('store', 1);
  v_bytes := octet_length(v_payload::text);
  insert into public.store_backups(store_id, day, payload, bytes, row_counts)
  values (p_store, v_day, v_payload, v_bytes, v_counts)
  on conflict (store_id, day) do update
    set payload = excluded.payload, bytes = excluded.bytes, row_counts = excluded.row_counts, created_at = now()
  returning id into v_id;
  delete from public.store_backups where store_id = p_store and day < v_day - 30;
  return jsonb_build_object('ok', true, 'id', v_id, 'day', v_day, 'bytes', v_bytes, 'row_counts', v_counts);
end $function$


CREATE OR REPLACE FUNCTION public.pos_backup_take_all()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_out jsonb := '[]'::jsonb; v_id uuid; v_res jsonb; v_err text;
begin
  for v_id in select id from public.stores where is_active loop
    begin
      v_res := public.pos_backup_take(v_id);
      v_out := v_out || jsonb_build_array(jsonb_build_object('store_id', v_id, 'ok', true, 'id', v_res->>'id', 'bytes', v_res->'bytes'));
    exception when others then
      v_err := sqlerrm;
      v_out := v_out || jsonb_build_array(jsonb_build_object('store_id', v_id, 'ok', false, 'error', v_err));
    end;
  end loop;
  return jsonb_build_object('ok', true, 'at', now(), 'stores', v_out);
end $function$


CREATE OR REPLACE FUNCTION public.pos_branch_create(p_token uuid, p_name text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_role text; v_grp uuid; v_new uuid; v_code text; v_cnt int;
begin
  select store_id, user_id into v_store, v_user from public.require_session(p_token);
  select role into v_role from public.store_users where id = v_user;
  if coalesce(v_role,'') <> 'manager' then raise exception 'فتح فرع جديد محتاج صلاحية مدير' using errcode = 'P0001'; end if;
  if coalesce(trim(p_name),'') = '' then raise exception 'اكتب اسم الفرع' using errcode = 'P0001'; end if;
  select coalesce(branch_group_id, id) into v_grp from public.stores where id = v_store;
  select count(*) into v_cnt from public.stores where coalesce(branch_group_id, id) = v_grp;
  v_code := coalesce((select coalesce(code, store_code) from public.stores where id = v_store), 'store') || '-f' || (v_cnt + 1)::text || substr(md5(random()::text), 1, 3);
  insert into public.stores (store_code, owner_name, email, is_active, subscription_type, trial_started_at, subscription_ends_at,
                             code, name, address, phone, tax_reg_no, register_id, vat_bp, vat_mode, scale_mode, qr_payload,
                             invoice_start, password_hash, recovery_hash, loyalty_earn_per, loyalty_point_value,
                             branch_group_id, branch_name)
  select v_code, s.owner_name, s.email, true, s.subscription_type, s.trial_started_at, s.subscription_ends_at,
         v_code, s.name, s.address, s.phone, s.tax_reg_no, s.register_id, s.vat_bp, s.vat_mode, s.scale_mode, s.qr_payload,
         s.invoice_start, s.password_hash, s.recovery_hash, s.loyalty_earn_per, s.loyalty_point_value,
         v_grp, trim(p_name)
    from public.stores s where s.id = v_store
  returning id into v_new;
  insert into public.store_users (store_id, name, role, pin_hash, active)
  select v_new, u.name, u.role, u.pin_hash, u.active from public.store_users u where u.store_id = v_store and u.active;
  perform public.seed_store_roles(v_new);
  insert into public.categories (store_id, name, active)
  select v_new, c.name, c.active from public.categories c where c.store_id = v_store;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, '', 'branch_create', 'فتح فرع جديد: ' || trim(p_name), 'store:' || v_new);
  return jsonb_build_object('ok', true, 'store_id', v_new, 'name', trim(p_name), 'code', v_code);
end $function$


CREATE OR REPLACE FUNCTION public.pos_branch_switch(p_token uuid, p_store_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_grp uuid; v_tgrp uuid; v_name text; v_newuser uuid; v_new uuid; s public.stores;
begin
  select store_id, user_id into v_store, v_user from public.require_session(p_token);
  select coalesce(branch_group_id, id) into v_grp from public.stores where id = v_store;
  select coalesce(branch_group_id, id) into v_tgrp from public.stores where id = p_store_id and is_active;
  if v_tgrp is null or v_tgrp <> v_grp then raise exception 'الفرع ده مش تابع لنفس المحل' using errcode = 'P0001'; end if;
  select * into s from public.stores where id = p_store_id;
  if p_store_id = v_store then
    return jsonb_build_object('ok', true, 'token', p_token, 'store_id', v_store, 'store', jsonb_build_object(
      'id', s.id, 'code', s.code, 'name', coalesce(nullif(s.branch_name,''), s.name), 'address', s.address, 'phone', s.phone, 'tax_reg_no', s.tax_reg_no,
      'register_id', s.register_id, 'vat_bp', s.vat_bp, 'vat_mode', s.vat_mode, 'scale_mode', s.scale_mode,
      'qr_payload', s.qr_payload, 'invoice_start', s.invoice_start, 'subscription_type', s.subscription_type,
      'subscription_ends_at', s.subscription_ends_at, 'loyalty_earn_per', coalesce(s.loyalty_earn_per,0),
      'loyalty_point_value', coalesce(s.loyalty_point_value,0)));
  end if;
  select name into v_name from public.store_users where id = v_user;
  select id into v_newuser from public.store_users where store_id = p_store_id and name = v_name and active limit 1;
  if v_newuser is null then
    insert into public.store_users (store_id, name, role, pin_hash, active)
    select p_store_id, u.name, u.role, u.pin_hash, true from public.store_users u where u.id = v_user
    returning id into v_newuser;
    perform public.seed_store_roles(p_store_id);
  end if;
  insert into public.store_sessions (store_id, user_id, kind, expires_at)
  values (p_store_id, v_newuser, 'session', now() + interval '12 hours')
  returning token into v_new;
  return jsonb_build_object('ok', true, 'token', v_new, 'store_id', p_store_id, 'user_id', v_newuser,
    'store', jsonb_build_object('id', s.id, 'code', s.code, 'name', coalesce(nullif(s.branch_name,''), s.name), 'address', s.address, 'phone', s.phone,
      'tax_reg_no', s.tax_reg_no, 'register_id', s.register_id, 'vat_bp', s.vat_bp, 'vat_mode', s.vat_mode,
      'scale_mode', s.scale_mode, 'qr_payload', s.qr_payload, 'invoice_start', s.invoice_start,
      'subscription_type', s.subscription_type, 'subscription_ends_at', s.subscription_ends_at,
      'loyalty_earn_per', coalesce(s.loyalty_earn_per,0), 'loyalty_point_value', coalesce(s.loyalty_point_value,0)));
end $function$


CREATE OR REPLACE FUNCTION public.pos_branches(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_grp uuid; r jsonb;
begin
  select store_id into v_store from public.require_session(p_token);
  select coalesce(branch_group_id, id) into v_grp from public.stores where id = v_store;
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', s.id,
           'name', coalesce(nullif(s.branch_name,''), s.name),
           'store_name', s.name,
           'code', coalesce(s.code, s.store_code),
           'is_current', s.id = v_store) order by coalesce(nullif(s.branch_name,''), s.name)), '[]'::jsonb)
    into r
    from public.stores s
   where coalesce(s.branch_group_id, s.id) = v_grp and s.is_active;
  return jsonb_build_object('group', v_grp, 'branches', r);
end $function$


CREATE OR REPLACE FUNCTION public.pos_categories_list(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'inventory_edit');
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', c.id, 'name', c.name, 'active', c.active,
             'products', (select count(*) from public.products p where p.category_id = c.id))
             order by c.name)
      from public.categories c where c.store_id = v_s), '[]'::jsonb);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_category_delete(p_token uuid, p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_name text; v_count int;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'inventory_edit');
  select name into v_name from public.categories where id = p_id and store_id = v_s;
  if v_name is null then
    raise exception 'القسم مش موجود' using errcode = '22023';
  end if;
  select count(*) into v_count from public.products where category_id = p_id and store_id = v_s;
  if v_count > 0 then
    raise exception 'مينفعش تمسح قسم «%» وفيه % صنف — انقل الأصناف لقسم تاني الأول', v_name, v_count using errcode = '22023';
  end if;
  delete from public.categories where id = p_id and store_id = v_s;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'category_delete', v_name, p_id::text);
  return jsonb_build_object('ok', true);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_category_save(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_id uuid; v_name text;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'inventory_edit');
  v_id := nullif(p_payload->>'id','')::uuid;
  v_name := trim(coalesce(p_payload->>'name',''));
  if v_name = '' then
    raise exception 'اسم القسم مطلوب' using errcode = '22023';
  end if;
  if exists (select 1 from public.categories where store_id = v_s and name = v_name and id is distinct from v_id) then
    raise exception 'فيه قسم بالاسم ده بالفعل' using errcode = '22023';
  end if;
  if v_id is null then
    insert into public.categories (store_id, name) values (v_s, v_name) returning id into v_id;
  else
    update public.categories set name = v_name where id = v_id and store_id = v_s;
    if not found then
      raise exception 'القسم مش موجود' using errcode = '22023';
    end if;
    update public.products set category = v_name where category_id = v_id and store_id = v_s;
  end if;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'category_save', v_name, v_id::text);
  return jsonb_build_object('id', v_id, 'name', v_name);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_consolidated(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_grp uuid; v_today date; r jsonb; t jsonb; v_out bigint;
begin
  select store_id into v_store from public.require_session(p_token);
  select coalesce(branch_group_id, id) into v_grp from public.stores where id = v_store;
  v_today := (now() at time zone 'Africa/Cairo')::date;
  with br as (
    select s.id, coalesce(nullif(s.branch_name,''), s.name) as nm
      from public.stores s
     where coalesce(s.branch_group_id, s.id) = v_grp and s.is_active
  ), row as (
    select b.id, b.nm, b.id = v_store as cur,
           coalesce((select sum(x.total) from public.sales x
                      where x.store_id = b.id and x.type = 'sale' and x.void = false and x.deleted_at is null
                        and x.created_at >= v_today and x.created_at < v_today + 1), 0)::bigint as today_total,
           coalesce((select count(*) from public.sales x
                      where x.store_id = b.id and x.type = 'sale' and x.void = false and x.deleted_at is null
                        and x.created_at >= v_today and x.created_at < v_today + 1), 0)::bigint as today_count,
           coalesce((select sum(case when x.type = 'sale' then x.credit_amount else -x.credit_amount end)
                       from public.sales x
                      where x.store_id = b.id and x.void = false and x.deleted_at is null), 0)::bigint as credit_issued,
           coalesce((select round(sum(p.buy_price::numeric * p.stock_milli / 1000)) from public.products p
                      where p.store_id = b.id and p.active), 0)::bigint as stock_value,
           exists(select 1 from public.shifts sh where sh.store_id = b.id and sh.status = 'open') as shift_open
      from br b
  )
  select jsonb_agg(jsonb_build_object('id', row.id, 'name', row.nm, 'is_current', row.cur,
                                      'today_total', row.today_total, 'today_count', row.today_count,
                                      'credit_issued', row.credit_issued, 'stock_value', row.stock_value,
                                      'shift_open', row.shift_open) order by row.nm),
         jsonb_build_object('today_total', coalesce(sum(row.today_total),0),
                            'today_count', coalesce(sum(row.today_count),0),
                            'credit_issued', coalesce(sum(row.credit_issued),0),
                            'stock_value', coalesce(sum(row.stock_value),0),
                            'branches', count(*))
    into r, t
    from row;
  select coalesce(sum(c.balance),0) into v_out from public.customers c where c.branch_group_id = v_grp and c.active;
  return jsonb_build_object('date', v_today, 'branches', coalesce(r,'[]'::jsonb), 'totals', t, 'credit_outstanding', v_out);
end $function$


CREATE OR REPLACE FUNCTION public.pos_customer_pay_impl(p_token uuid, p_customer_id uuid, p_amount bigint, p_note text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$ declare v_store uuid; v_user uuid; v_uname text; v_cust text; v_bal bigint; begin select store_id, user_id into v_store, v_user from public.require_session(p_token); perform set_config('app.store_id', v_store::text, true); if p_amount is null or p_amount <= 0 then raise exception 'المبلغ لازم يكون أكبر من صفر' using errcode = 'P0001'; end if; select name, balance into v_cust, v_bal from public.customers where id = p_customer_id and branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_store) for update; if not found then raise exception 'العميل مش موجود' using errcode = 'P0001'; end if; if p_amount > v_bal then raise exception 'المبلغ أكبر من المستحق على العميل (%)', round(v_bal::numeric/100,2)::text using errcode = 'P0001'; end if; select name into v_uname from public.store_users where id = v_user; update public.customers set balance = balance - p_amount where id = p_customer_id; insert into public.customer_ledger(store_id, customer_id, kind, amount, note, user_name) values (v_store, p_customer_id, 'payment', -p_amount, coalesce(p_note, 'تحصيل من العميل'), v_uname); insert into public.audit_log(store_id, user_id, user_name, action, details, ref) values (v_store, v_user, v_uname, 'customer_payment', 'تحصيل ' || round(p_amount::numeric/100,2)::text || ' من العميل ' || v_cust, 'customer:' || p_customer_id); return jsonb_build_object('ok', true, 'customer', v_cust, 'balance', v_bal - p_amount); end $function$


CREATE OR REPLACE FUNCTION public.pos_customer_pay_v2(p_token uuid, p_customer_id uuid, p_amount bigint, p_note text DEFAULT NULL::text, p_method text DEFAULT 'cash'::text, p_op_id text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_s uuid; v_u uuid; v_uname text; v_cust text; v_bal bigint; v_method text; v_prev uuid;
begin
  select store_id, user_id into v_s, v_u from public.require_session(p_token);
  perform set_config('app.store_id', v_s::text, true);
  v_method := coalesce(nullif(p_method,''), 'cash');
  if v_method not in ('cash','card','wallet') then
    raise exception 'طريقة التحصيل غلط' using errcode = '22023';
  end if;
  if p_amount is null or p_amount <= 0 then
    raise exception 'المبلغ لازم يكون أكبر من صفر' using errcode = 'P0001';
  end if;
  if p_op_id is not null then
    select id into v_prev from public.customer_ledger where store_id = v_s and op_id = p_op_id limit 1;
    if found then
      select name, balance into v_cust, v_bal from public.customers where id = p_customer_id;
      return jsonb_build_object('ok', true, 'duplicate', true, 'customer', v_cust, 'balance', coalesce(v_bal,0), 'method', v_method);
    end if;
  end if;
  select name, balance into v_cust, v_bal from public.customers
    where id = p_customer_id
      and branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_s)
    for update;
  if not found then
    raise exception 'العميل مش موجود' using errcode = 'P0001';
  end if;
  if p_amount > v_bal then
    raise exception 'المبلغ أكبر من المستحق على العميل (%)', round(v_bal::numeric/100,2)::text using errcode = 'P0001';
  end if;
  select name into v_uname from public.store_users where id = v_u;
  update public.customers set balance = balance - p_amount where id = p_customer_id;
  insert into public.customer_ledger(store_id, customer_id, kind, amount, note, user_name, method, op_id)
  values (v_s, p_customer_id, 'payment', -p_amount, coalesce(p_note,'تحصيل من العميل'), v_uname, v_method, p_op_id);
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, v_uname, 'customer_payment',
          'تحصيل ' || round(p_amount::numeric/100,2)::text || ' (' || v_method || ') من العميل ' || v_cust,
          'customer:' || p_customer_id);
  return jsonb_build_object('ok', true, 'duplicate', false, 'customer', v_cust, 'balance', v_bal - p_amount, 'method', v_method);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_customer_save_impl(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$ declare v_store uuid; v_user uuid; v_id uuid; v_row public.customers; begin select store_id, user_id into v_store, v_user from public.require_session(p_token); perform set_config('app.store_id', v_store::text, true); v_id := coalesce((p_payload->>'id')::uuid, gen_random_uuid()); insert into public.customers (id, store_id, branch_group_id, name, phone, address, notes, credit_limit, points, active) values (v_id, v_store, (select coalesce(branch_group_id, id) from public.stores where id = v_store), coalesce(p_payload->>'name',''), nullif(p_payload->>'phone',''), nullif(p_payload->>'address',''), nullif(p_payload->>'notes',''), coalesce((p_payload->>'credit_limit')::bigint, 0), coalesce((p_payload->>'points')::bigint, 0), coalesce((p_payload->>'active')::boolean, true)) on conflict (id) do update set name = excluded.name, phone = excluded.phone, address = excluded.address, notes = excluded.notes, credit_limit = excluded.credit_limit, points = excluded.points, active = excluded.active where public.customers.branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_store) returning * into v_row; if v_row.id is null then raise exception 'العميل مش موجود' using errcode = 'P0001'; end if; insert into public.audit_log(store_id, user_id, user_name, action, details, ref) values (v_store, v_user, coalesce(p_payload->>'user_name',''), 'customer_save', 'حفظ بيانات العميل ' || v_row.name, 'customer:' || v_row.id); return jsonb_build_object('ok', true, 'id', v_row.id, 'name', v_row.name, 'balance', v_row.balance, 'points', v_row.points); end $function$


CREATE OR REPLACE FUNCTION public.pos_customers(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$ declare v_store uuid; r jsonb; begin select store_id into v_store from public.require_session(p_token); perform set_config('app.store_id', v_store::text, true); select coalesce(jsonb_agg(jsonb_build_object( 'id', c.id, 'store_id', c.store_id, 'name', c.name, 'phone', c.phone, 'address', c.address, 'notes', c.notes, 'credit_limit', c.credit_limit, 'balance', c.balance, 'points', c.points, 'active', c.active, 'created_at', c.created_at) order by c.name), '[]'::jsonb) into r from public.customers c where c.branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_store); return r; end $function$


CREATE OR REPLACE FUNCTION public.pos_customers_set_group()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  if new.branch_group_id is null then
    select coalesce(s.branch_group_id, s.id) into new.branch_group_id from public.stores s where s.id = new.store_id;
  end if;
  return new;
end $function$


CREATE OR REPLACE FUNCTION public.pos_delete_sale(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  perform public.require_perm(p_token, 'delete_sale');
  return public.pos_delete_sale_impl(p_token, p_payload);
end; $function$


CREATE OR REPLACE FUNCTION public.pos_delete_sale_impl(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_role text; v_id uuid; v_s public.sales; v_shift public.shifts;
        v_reason text; v_items int; v_actor text;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  perform set_config('app.store_id', v_store::text, true);
  v_id := nullif(p_payload->>'id','')::uuid;
  if v_id is null then raise exception 'مفيش رقم فاتورة' using errcode='P0001'; end if;
  select * into v_s from public.sales where id = v_id and store_id = v_store;
  if not found then raise exception 'الفاتورة مش موجودة في المحل ده' using errcode='P0001'; end if;
  if v_s.type <> 'sale' then raise exception 'المرتجعات والاستبدالات مالهاش حذف' using errcode='P0001'; end if;
  if v_s.void then raise exception 'الفاتورة رقم % ملغاة أصلاً', v_s.invoice_no using errcode='P0001'; end if;
  if v_s.deleted_at is not null then return jsonb_build_object('ok', true, 'duplicate', true, 'invoice_no', v_s.invoice_no); end if;
  if exists (select 1 from public.sales x where x.ref_invoice_id = v_id and x.store_id = v_store) then
    raise exception 'الفاتورة رقم % عليها مرتجع أو استبدال — مش ممكن تتحذف', v_s.invoice_no using errcode='P0001';
  end if;
  if v_s.shift_id is not null then
    select * into v_shift from public.shifts where id = v_s.shift_id and store_id = v_store;
    if found and v_shift.status = 'closed' then
      raise exception 'الفاتورة رقم % تابعة لوردية مقفولة (%) — مينفعش تتحذف. المدير يقدر يلغيها بدل كده.',
        v_s.invoice_no, to_char(coalesce(v_shift.closed_at, v_shift.opened_at),'DD-MM HH24:MI') using errcode='P0001';
    end if;
  end if;
  v_reason := coalesce(nullif(p_payload->>'reason',''), 'بدون سبب');
  v_actor  := coalesce(nullif(p_payload->>'deleted_by',''), v_role);
  update public.products p set stock_milli = p.stock_milli + (i.milli * coalesce(i.factor,1)), updated_at = now()
    from public.sale_items i where i.sale_id = v_id and p.id = i.product_id and p.store_id = v_store;
  get diagnostics v_items = row_count;
  insert into public.stock_moves(store_id, product_id, kind, qty_milli, unit_cost, reason, note, ref_type, ref_id, user_id, user_name)
  select v_store, i.product_id, 'adjust_in', (i.milli * coalesce(i.factor,1)), p.buy_price,
         'حذف فاتورة رقم ' || v_s.invoice_no, v_reason, 'invoice', v_s.invoice_no::text, v_user, v_actor
    from public.sale_items i join public.products p on p.id = i.product_id and p.store_id = v_store
   where i.sale_id = v_id;
  update public.sales set deleted_at = now(), deleted_by = v_actor, delete_reason = v_reason where id = v_id;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, v_actor, 'delete_sale',
          'حذف فاتورة رقم ' || v_s.invoice_no || ' بقيمة ' || (v_s.total/100.0)::text || ' — ' || v_reason,
          'invoice:' || v_s.invoice_no);
  return jsonb_build_object('ok', true, 'id', v_id, 'invoice_no', v_s.invoice_no, 'stock_lines', v_items);
end; $function$


CREATE OR REPLACE FUNCTION public.pos_device_register(p_token uuid, p_device_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_store uuid; v_user uuid; v_reg public.store_registers; v_num integer;
begin
  select store_id, user_id into v_store, v_user from public.require_session(p_token);
  if p_device_id is null or length(btrim(p_device_id)) = 0 then
    raise exception 'الجهاز مش معرّف' using errcode='P0001';
  end if;
  select r.* into v_reg from public.store_devices d join public.store_registers r on r.id = d.register_id
   where d.store_id = v_store and d.device_id = p_device_id;
  if v_reg.id is not null then
    update public.store_devices set last_seen = now() where store_id = v_store and device_id = p_device_id;
    return jsonb_build_object('ok',true,'id',v_reg.id,'number',v_reg.number,'name',v_reg.name);
  end if;
  select r.number into v_num from public.store_registers r
   where r.store_id = v_store and r.active
     and not exists (select 1 from public.store_devices d where d.store_id = v_store and d.register_id = r.id)
   order by r.number limit 1;
  if v_num is null then
    select coalesce(max(number),0) + 1 into v_num from public.store_registers where store_id = v_store;
    insert into public.store_registers(store_id, number, name) values (v_store, v_num, 'ماكينة ' || v_num)
    returning * into v_reg;
  else
    select * into v_reg from public.store_registers where store_id = v_store and number = v_num;
  end if;
  insert into public.store_devices(store_id, device_id, register_id) values (v_store, p_device_id, v_reg.id)
  on conflict (store_id, device_id) do update set register_id = excluded.register_id, last_seen = now();
  return jsonb_build_object('ok',true,'id',v_reg.id,'number',v_reg.number,'name',v_reg.name);
end $function$


CREATE OR REPLACE FUNCTION public.pos_exchange(p_token uuid, p_payload jsonb, p_approval uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_orig uuid; v_reg text; v_ret jsonb; v_sale jsonb;
        v_ret_id uuid; v_sale_id uuid; v_ret_total bigint; v_sale_total bigint; v_balance bigint;
        v_orig_no int; v_user_name text;
        v_cust uuid; v_credit bigint; v_pts_earn bigint; v_pts_use bigint; v_total_orig bigint;
        v_credit_prev bigint; v_credit_rev bigint; v_cum_ret bigint; v_prior_pts bigint; v_delta bigint;
        v_name text; v_bal bigint; v_pts bigint; v_limit bigint; v_cust_credit bigint;
        v_pays_new jsonb; v_remaining bigint; v_take bigint; v_chosen text; v_credit_new bigint; v_p record;
begin
  select * into v_store, v_user from public.require_perm(p_token, 'exchange');
  perform set_config('app.store_id', v_store::text, true);
  v_orig := (p_payload->>'ref_invoice_id')::uuid;
  v_ret_id := (p_payload->>'ret_id')::uuid;
  v_sale_id := (p_payload->>'sale_id')::uuid;
  v_reg := coalesce(p_payload->>'register_id','1');
  if v_orig is null or v_ret_id is null or v_sale_id is null then
    raise exception 'بيانات الاستبدال ناقصة' using errcode = '22023';
  end if;
  select invoice_no, customer_id, coalesce(credit_amount,0), coalesce(points_earned,0), coalesce(points_used,0), total
    into v_orig_no, v_cust, v_credit, v_pts_earn, v_pts_use, v_total_orig
    from public.sales where id = v_orig and store_id = v_store and type = 'sale' and not void;
  if v_orig_no is null then
    raise exception 'الفاتورة الأصلية مش موجودة أو ملغاة' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.sales where id = v_ret_id) then
    return jsonb_build_object('ok', true, 'duplicate', true, 'return_no', (select invoice_no from public.sales where id = v_ret_id));
  end if;
  select name into v_user_name from public.store_users where id = v_user;

  -- 1) نستلم الصنف القديم (يرجّع المخزون ويسجل مرتجع)
  v_ret := public.pos_return_impl(p_token, jsonb_build_object(
     'id', v_ret_id, 'invoice_no', p_payload->>'ret_no', 'register_id', v_reg,
     'ref_invoice_id', v_orig, 'ref_no', v_orig_no, 'shift_id', p_payload->>'shift_id',
     'cashier_name', coalesce(p_payload->>'cashier_name', v_user_name),
     'pay_method', coalesce(p_payload->>'pay_method','cash'),
     'reason', coalesce(p_payload->>'reason', 'استبدال'), 'created_at', p_payload->>'created_at',
     'lines', coalesce(p_payload->'lines', '[]'::jsonb)), p_approval);
  v_ret_total := coalesce((v_ret->>'total')::bigint, 0);

  -- 1ب) حساب العميل للجزء الراجع: آجل + نقاط (نفس منطق pos_return)
  if v_cust is not null and coalesce(v_total_orig,0) > 0 then
    select coalesce(sum(case when l.amount < 0 then -l.amount else 0 end),0) into v_credit_prev
      from public.customer_ledger l
     where l.store_id = v_store and l.customer_id = v_cust and l.kind = 'return'
       and l.sale_id in (select s2.id from public.sales s2
                          where s2.type = 'return' and s2.ref_invoice_id = v_orig and s2.id <> v_ret_id);
    v_credit_rev := least(greatest(v_credit - v_credit_prev, 0), v_ret_total);

    select coalesce(sum(s2.total),0) into v_cum_ret
      from public.sales s2
     where s2.type = 'return' and s2.ref_invoice_id = v_orig and not s2.void and s2.id <> v_ret_id;
    select coalesce(sum(l.points),0) into v_prior_pts
      from public.customer_ledger l
     where l.store_id = v_store and l.customer_id = v_cust and l.kind = 'return'
       and l.sale_id in (select s2.id from public.sales s2
                          where s2.type = 'return' and s2.ref_invoice_id = v_orig and s2.id <> v_ret_id);
    v_cum_ret := v_cum_ret + v_ret_total;
    v_delta := (floor(v_pts_use::numeric * v_cum_ret / v_total_orig)
                - floor(v_pts_earn::numeric * v_cum_ret / v_total_orig)) - v_prior_pts;

    update public.customers
       set balance = greatest(balance - v_credit_rev, 0),
           points  = greatest(points + v_delta, 0)
     where id = v_cust and branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_store)
     returning name, balance, points into v_name, v_bal, v_pts;

    if v_credit_rev <> 0 or v_delta <> 0 then
      insert into public.customer_ledger(store_id, customer_id, sale_id, kind, amount, points, note, user_name)
      values (v_store, v_cust, v_ret_id, 'return', -v_credit_rev, v_delta,
              'مرتجع استبدال على الفاتورة الأصلية', coalesce(p_payload->>'cashier_name', v_user_name));
    end if;

    update public.sales
       set customer_id = v_cust, credit_amount = v_credit_rev,
           pay_method = case when v_credit_rev >= v_ret_total and v_ret_total > 0 then 'credit'
                             when v_credit_rev > 0 then 'split'
                             else pay_method end
     where id = v_ret_id;
    delete from public.sale_payments where sale_id = v_ret_id;
    if v_credit_rev > 0 then
      insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret_id, 'credit', v_credit_rev);
    end if;
    if v_ret_total - v_credit_rev > 0 then
      insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret_id, 'cash', v_ret_total - v_credit_rev);
    end if;
  end if;

  -- 2) نسلّم الصنف الجديد (بيخصم المخزون ويسجل فاتورة). بنبعت العميل عشان النقاط تتحسب عليه
  v_sale := public.pos_sale_impl(p_token, jsonb_build_object(
     'id', v_sale_id, 'invoice_no', p_payload->>'sale_no', 'register_id', v_reg,
     'shift_id', p_payload->>'shift_id', 'cashier_name', coalesce(p_payload->>'cashier_name', v_user_name),
     'pay_method', coalesce(p_payload->>'pay_method','cash'), 'discount', 0,
     'created_at', p_payload->>'created_at',
     'customer_id', v_cust,
     'lines', coalesce(p_payload->'new_lines', '[]'::jsonb)));
  v_sale_total := coalesce((v_sale->>'total')::bigint, 0);
  v_balance := v_sale_total - v_ret_total;   -- موجب: العميل يدفع. سالب: المحل يرد.

  -- 2ب) دفعات الفاتورة الجديدة: الجزء المكافئ للراجع بنفس طريقة تسويته،
  --     والفرق بالطريقة اللي الكاشير اختارها (نقدي / شبكة / فيزا / محفظة / آجل).
  if v_cust is not null and v_sale_total > 0 then
    v_chosen := coalesce(p_payload->>'pay_method','cash');
    if v_chosen not in ('cash','card','visa','wallet','credit') then v_chosen := 'cash'; end if;
    v_remaining := v_sale_total;
    v_pays_new := '[]'::jsonb;
    for v_p in select method, amount from public.sale_payments where sale_id = v_ret_id and amount > 0 order by (method = 'credit') desc
    loop
      exit when v_remaining <= 0;
      v_take := least(v_p.amount, v_remaining);
      if v_take > 0 then
        v_pays_new := v_pays_new || jsonb_build_object('method', v_p.method, 'amount', v_take);
        v_remaining := v_remaining - v_take;
      end if;
    end loop;
    if v_remaining > 0 then
      v_pays_new := v_pays_new || jsonb_build_object('method', v_chosen, 'amount', v_remaining);
      v_remaining := 0;
    end if;
    select coalesce(sum((x->>'amount')::bigint),0) into v_credit_new
      from jsonb_array_elements(v_pays_new) x where x->>'method' = 'credit';
    if v_credit_new > 0 then
      select balance, credit_limit into v_bal, v_limit from public.customers where id = v_cust and branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_store);
      if coalesce(v_limit,0) > 0 and (coalesce(v_bal,0) + v_credit_new) > v_limit then
        raise exception 'الحد الائتماني للعميل اتعدّى — المستحق عليه % والمتاح %',
          round(coalesce(v_bal,0)::numeric/100,2)::text,
          round((v_limit - coalesce(v_bal,0))::numeric/100,2)::text using errcode = 'P0001';
      end if;
      update public.customers set balance = balance + v_credit_new where id = v_cust and branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_store);
      insert into public.customer_ledger(store_id, customer_id, sale_id, kind, amount, note, user_name)
      values (v_store, v_cust, v_sale_id, 'sale', v_credit_new,
              'فاتورة استبدال رقم ' || coalesce(v_sale->>'invoice_no',''), coalesce(p_payload->>'cashier_name', v_user_name));
    end if;
    update public.sales
       set credit_amount = v_credit_new,
           pay_method = case when (select count(*) from jsonb_array_elements(v_pays_new) x where (x->>'amount')::bigint > 0) > 1 then 'split'
                             else coalesce((select x->>'method' from jsonb_array_elements(v_pays_new) x where (x->>'amount')::bigint > 0 limit 1), 'cash') end,
           paid = greatest(v_sale_total - v_credit_new, 0), change = 0
     where id = v_sale_id and store_id = v_store;
    delete from public.sale_payments where sale_id = v_sale_id;
    insert into public.sale_payments(store_id, sale_id, method, amount)
    select v_store, v_sale_id, x->>'method', (x->>'amount')::bigint
      from jsonb_array_elements(v_pays_new) x where (x->>'amount')::bigint > 0;
  end if;

  -- نربط فاتورة البيع بالفاتورة الأصلية ونوضح إنها استبدال
  update public.sales set ref_invoice_id = v_orig, ref_no = v_orig_no,
         reason = 'استبدال على فاتورة ' || v_orig_no
   where id = v_sale_id and store_id = v_store;
  update public.sales set reason = coalesce(nullif(reason,''), 'استبدال') where id = v_ret_id and store_id = v_store;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, coalesce(v_user_name,''), 'exchange',
          'استبدال على فاتورة ' || v_orig_no || ' — مرتجع ' || (v_ret_total::numeric/100)::text
          || ' / بيع ' || (v_sale_total::numeric/100)::text || ' — الفرق ' || (v_balance::numeric/100)::text,
          'exchange:' || (v_ret->>'invoice_no') || '/' || (v_sale->>'invoice_no'));
  return jsonb_build_object('ok', true,
    'return_no', (v_ret->>'invoice_no')::int, 'sale_no', (v_sale->>'invoice_no')::int,
    'return_total', v_ret_total, 'sale_total', v_sale_total, 'balance', v_balance,
    'due', greatest(v_balance, 0), 'refund', greatest(-v_balance, 0), 'ref_no', v_orig_no,
    'customer_name', v_name, 'credit_reversed', v_credit_rev, 'points_delta', v_delta);
end $function$


CREATE OR REPLACE FUNCTION public.pos_exchange_impl(p_token uuid, p_payload jsonb, p_approval uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_orig uuid; v_reg text; v_ret jsonb; v_sale jsonb;
        v_ret_id uuid; v_sale_id uuid; v_ret_total bigint; v_sale_total bigint; v_balance bigint;
        v_orig_no int; v_user_name text;
        v_cust uuid; v_credit bigint; v_pts_earn bigint; v_pts_use bigint; v_total_orig bigint;
        v_credit_prev bigint; v_credit_rev bigint; v_cum_ret bigint; v_prior_pts bigint; v_delta bigint;
        v_name text; v_bal bigint; v_pts bigint; v_limit bigint; v_cust_credit bigint;
        v_pays_new jsonb; v_remaining bigint; v_take bigint; v_chosen text; v_credit_new bigint; v_p record;
begin
  select * into v_store, v_user from public.require_perm(p_token, 'exchange');
  perform set_config('app.store_id', v_store::text, true);
  v_orig := (p_payload->>'ref_invoice_id')::uuid;
  v_ret_id := (p_payload->>'ret_id')::uuid;
  v_sale_id := (p_payload->>'sale_id')::uuid;
  v_reg := coalesce(p_payload->>'register_id','1');
  if v_orig is null or v_ret_id is null or v_sale_id is null then
    raise exception 'بيانات الاستبدال ناقصة' using errcode = '22023';
  end if;
  select invoice_no, customer_id, coalesce(credit_amount,0), coalesce(points_earned,0), coalesce(points_used,0), total
    into v_orig_no, v_cust, v_credit, v_pts_earn, v_pts_use, v_total_orig
    from public.sales where id = v_orig and store_id = v_store and type = 'sale' and not void;
  if v_orig_no is null then
    raise exception 'الفاتورة الأصلية مش موجودة أو ملغاة' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.sales where id = v_ret_id) then
    return jsonb_build_object('ok', true, 'duplicate', true, 'return_no', (select invoice_no from public.sales where id = v_ret_id));
  end if;
  select name into v_user_name from public.store_users where id = v_user;

  -- 1) نستلم الصنف القديم (يرجّع المخزون ويسجل مرتجع)
  v_ret := public.pos_return_impl(p_token, jsonb_build_object(
     'id', v_ret_id, 'invoice_no', p_payload->>'ret_no', 'register_id', v_reg,
     'ref_invoice_id', v_orig, 'ref_no', v_orig_no, 'shift_id', p_payload->>'shift_id',
     'cashier_name', coalesce(p_payload->>'cashier_name', v_user_name),
     'pay_method', coalesce(p_payload->>'pay_method','cash'),
     'reason', coalesce(p_payload->>'reason', 'استبدال'), 'created_at', p_payload->>'created_at',
     'lines', coalesce(p_payload->'lines', '[]'::jsonb)), p_approval);
  v_ret_total := coalesce((v_ret->>'total')::bigint, 0);

  -- 1ب) حساب العميل للجزء الراجع: آجل + نقاط (نفس منطق pos_return)
  if v_cust is not null and coalesce(v_total_orig,0) > 0 then
    select coalesce(sum(case when l.amount < 0 then -l.amount else 0 end),0) into v_credit_prev
      from public.customer_ledger l
     where l.store_id = v_store and l.customer_id = v_cust and l.kind = 'return'
       and l.sale_id in (select s2.id from public.sales s2
                          where s2.type = 'return' and s2.ref_invoice_id = v_orig and s2.id <> v_ret_id);
    v_credit_rev := least(greatest(v_credit - v_credit_prev, 0), v_ret_total);

    select coalesce(sum(s2.total),0) into v_cum_ret
      from public.sales s2
     where s2.type = 'return' and s2.ref_invoice_id = v_orig and not s2.void and s2.id <> v_ret_id;
    select coalesce(sum(l.points),0) into v_prior_pts
      from public.customer_ledger l
     where l.store_id = v_store and l.customer_id = v_cust and l.kind = 'return'
       and l.sale_id in (select s2.id from public.sales s2
                          where s2.type = 'return' and s2.ref_invoice_id = v_orig and s2.id <> v_ret_id);
    v_cum_ret := v_cum_ret + v_ret_total;
    v_delta := (floor(v_pts_use::numeric * v_cum_ret / v_total_orig)
                - floor(v_pts_earn::numeric * v_cum_ret / v_total_orig)) - v_prior_pts;

    update public.customers
       set balance = greatest(balance - v_credit_rev, 0),
           points  = greatest(points + v_delta, 0)
     where id = v_cust and branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_store)
     returning name, balance, points into v_name, v_bal, v_pts;

    if v_credit_rev <> 0 or v_delta <> 0 then
      insert into public.customer_ledger(store_id, customer_id, sale_id, kind, amount, points, note, user_name)
      values (v_store, v_cust, v_ret_id, 'return', -v_credit_rev, v_delta,
              'مرتجع استبدال على الفاتورة الأصلية', coalesce(p_payload->>'cashier_name', v_user_name));
    end if;

    update public.sales
       set customer_id = v_cust, credit_amount = v_credit_rev,
           pay_method = case when v_credit_rev >= v_ret_total and v_ret_total > 0 then 'credit'
                             when v_credit_rev > 0 then 'split'
                             else pay_method end
     where id = v_ret_id;
    delete from public.sale_payments where sale_id = v_ret_id;
    if v_credit_rev > 0 then
      insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret_id, 'credit', v_credit_rev);
    end if;
    if v_ret_total - v_credit_rev > 0 then declare v_left bigint := v_ret_total - v_credit_rev; v_takeo bigint; v_po record; begin for v_po in select method, amount from public.sale_payments where sale_id = v_orig and method <> 'credit' and amount > 0 order by amount desc loop exit when v_left <= 0; v_takeo := least(v_po.amount, v_left); if v_takeo > 0 then insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret_id, v_po.method, v_takeo); v_left := v_left - v_takeo; end if; end loop; if v_left > 0 then insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret_id, 'cash', v_left); end if; end; end if;
  end if;

  -- 2) نسلّم الصنف الجديد (بيخصم المخزون ويسجل فاتورة). بنبعت العميل عشان النقاط تتحسب عليه
  v_sale := public.pos_sale_impl(p_token, jsonb_build_object(
     'id', v_sale_id, 'invoice_no', p_payload->>'sale_no', 'register_id', v_reg,
     'shift_id', p_payload->>'shift_id', 'cashier_name', coalesce(p_payload->>'cashier_name', v_user_name),
     'pay_method', coalesce(p_payload->>'pay_method','cash'), 'discount', 0,
     'created_at', p_payload->>'created_at',
     'customer_id', v_cust,
     'lines', coalesce(p_payload->'new_lines', '[]'::jsonb)));
  v_sale_total := coalesce((v_sale->>'total')::bigint, 0);
  v_balance := v_sale_total - v_ret_total;   -- موجب: العميل يدفع. سالب: المحل يرد.

  -- 2ب) دفعات الفاتورة الجديدة: الجزء المكافئ للراجع بنفس طريقة تسويته،
  --     والفرق بالطريقة اللي الكاشير اختارها (نقدي / شبكة / فيزا / محفظة / آجل).
  if v_cust is not null and v_sale_total > 0 then
    v_chosen := coalesce(p_payload->>'pay_method','cash');
    if v_chosen not in ('cash','card','visa','wallet','credit') then v_chosen := 'cash'; end if;
    v_remaining := v_sale_total;
    v_pays_new := '[]'::jsonb;
    for v_p in select method, amount from public.sale_payments where sale_id = v_ret_id and amount > 0 order by (method = 'credit') desc
    loop
      exit when v_remaining <= 0;
      v_take := least(v_p.amount, v_remaining);
      if v_take > 0 then
        v_pays_new := v_pays_new || jsonb_build_object('method', v_p.method, 'amount', v_take);
        v_remaining := v_remaining - v_take;
      end if;
    end loop;
    if v_remaining > 0 then
      v_pays_new := v_pays_new || jsonb_build_object('method', v_chosen, 'amount', v_remaining);
      v_remaining := 0;
    end if;
    select coalesce(sum((x->>'amount')::bigint),0) into v_credit_new
      from jsonb_array_elements(v_pays_new) x where x->>'method' = 'credit';
    if v_credit_new > 0 then
      select balance, credit_limit into v_bal, v_limit from public.customers where id = v_cust and branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_store);
      if coalesce(v_limit,0) > 0 and (coalesce(v_bal,0) + v_credit_new) > v_limit then
        raise exception 'الحد الائتماني للعميل اتعدّى — المستحق عليه % والمتاح %',
          round(coalesce(v_bal,0)::numeric/100,2)::text,
          round((v_limit - coalesce(v_bal,0))::numeric/100,2)::text using errcode = 'P0001';
      end if;
      update public.customers set balance = balance + v_credit_new where id = v_cust and branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_store);
      insert into public.customer_ledger(store_id, customer_id, sale_id, kind, amount, note, user_name)
      values (v_store, v_cust, v_sale_id, 'sale', v_credit_new,
              'فاتورة استبدال رقم ' || coalesce(v_sale->>'invoice_no',''), coalesce(p_payload->>'cashier_name', v_user_name));
    end if;
    update public.sales
       set credit_amount = v_credit_new,
           pay_method = case when (select count(*) from jsonb_array_elements(v_pays_new) x where (x->>'amount')::bigint > 0) > 1 then 'split'
                             else coalesce((select x->>'method' from jsonb_array_elements(v_pays_new) x where (x->>'amount')::bigint > 0 limit 1), 'cash') end,
           paid = greatest(v_sale_total - v_credit_new, 0), change = 0
     where id = v_sale_id and store_id = v_store;
    delete from public.sale_payments where sale_id = v_sale_id;
    insert into public.sale_payments(store_id, sale_id, method, amount)
    select v_store, v_sale_id, x->>'method', (x->>'amount')::bigint
      from jsonb_array_elements(v_pays_new) x where (x->>'amount')::bigint > 0;
  end if;

  -- نربط فاتورة البيع بالفاتورة الأصلية ونوضح إنها استبدال
  update public.sales set ref_invoice_id = v_orig, ref_no = v_orig_no,
         reason = 'استبدال على فاتورة ' || v_orig_no
   where id = v_sale_id and store_id = v_store;
  update public.sales set reason = coalesce(nullif(reason,''), 'استبدال') where id = v_ret_id and store_id = v_store;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, coalesce(v_user_name,''), 'exchange',
          'استبدال على فاتورة ' || v_orig_no || ' — مرتجع ' || (v_ret_total::numeric/100)::text
          || ' / بيع ' || (v_sale_total::numeric/100)::text || ' — الفرق ' || (v_balance::numeric/100)::text,
          'exchange:' || (v_ret->>'invoice_no') || '/' || (v_sale->>'invoice_no'));
  return jsonb_build_object('ok', true,
    'return_no', (v_ret->>'invoice_no')::int, 'sale_no', (v_sale->>'invoice_no')::int,
    'return_total', v_ret_total, 'sale_total', v_sale_total, 'balance', v_balance,
    'due', greatest(v_balance, 0), 'refund', greatest(-v_balance, 0), 'ref_no', v_orig_no,
    'customer_name', v_name, 'credit_reversed', v_credit_rev, 'points_delta', v_delta);
end $function$


CREATE OR REPLACE FUNCTION public.pos_exchange_v2(p_token uuid, p_payload jsonb, p_approval uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_res jsonb; v_orig uuid; v_ret uuid; v_sale uuid; v_chosen text; v_store uuid;
        v_ret_total bigint; v_sale_total bigint; v_credit bigint; v_left bigint; v_take bigint; v_cap bigint; v_p record;
begin
  v_res := public.pos_exchange_impl(p_token, p_payload, p_approval);
  v_orig := nullif(p_payload->>'ref_invoice_id','')::uuid;
  v_ret := nullif(p_payload->>'ret_id','')::uuid;
  v_sale := nullif(p_payload->>'sale_id','')::uuid;
  v_chosen := coalesce(p_payload->>'pay_method','cash');
  if v_chosen not in ('cash','card','visa','wallet','credit') then v_chosen := 'cash'; end if;
  select store_id, total, coalesce(credit_amount,0) into v_store, v_ret_total, v_credit from public.sales where id = v_ret;
  select total into v_sale_total from public.sales where id = v_sale;
  if v_store is null or v_orig is null or v_sale is null then return v_res; end if;
  v_cap := least(coalesce(v_ret_total,0), coalesce(v_sale_total,0));
  /* فاتورة المرتجع: الجزء اللي الجديد غطاه بنفس طريقة دفع الفاتورة الأصلية، وأي زيادة ترجع للعميل بالطريقة اللي اختارها */
  delete from public.sale_payments where sale_id = v_ret;
  v_left := v_cap;
  if v_credit > 0 and v_left > 0 then
    v_take := least(v_credit, v_left);
    insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret, 'credit', v_take);
    v_left := v_left - v_take;
  end if;
  if v_left > 0 then
    for v_p in select method, amount from public.sale_payments where sale_id = v_orig and method <> 'credit' and amount > 0 order by amount desc loop
      exit when v_left <= 0;
      v_take := least(v_p.amount, v_left);
      if v_take > 0 then insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret, v_p.method, v_take); v_left := v_left - v_take; end if;
    end loop;
    if v_left > 0 then insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret, 'cash', v_left); v_left := 0; end if;
  end if;
  if coalesce(v_ret_total,0) > v_cap then
    insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret, v_chosen, coalesce(v_ret_total,0) - v_cap);
  end if;
  /* فاتورة البيع الجديدة: نفس تقسيم الأصل لحد قيمتها، والباقي بالطريقة اللي اختارها الكاشير */
  delete from public.sale_payments where sale_id = v_sale;
  v_left := coalesce(v_sale_total,0);
  if v_credit > 0 and v_left > 0 then
    v_take := least(v_credit, v_left);
    insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_sale, 'credit', v_take);
    v_left := v_left - v_take;
  end if;
  if v_left > 0 then
    for v_p in select method, amount from public.sale_payments where sale_id = v_orig and method <> 'credit' and amount > 0 order by amount desc loop
      exit when v_left <= 0;
      v_take := least(v_p.amount, v_left);
      if v_take > 0 then insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_sale, v_p.method, v_take); v_left := v_left - v_take; end if;
    end loop;
    if v_left > 0 then insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_sale, v_chosen, v_left); v_left := 0; end if;
  end if;
  update public.sales set pay_method = (select case when count(*) > 1 then 'split' else min(method) end from public.sale_payments where sale_id = v_sale) where id = v_sale;
  v_res := coalesce(v_res, '{}'::jsonb) || jsonb_build_object(
    'payments_ret', coalesce((select jsonb_agg(jsonb_build_object('method', method, 'amount', amount) order by amount desc) from public.sale_payments where sale_id = v_ret), '[]'::jsonb),
    'payments_sale', coalesce((select jsonb_agg(jsonb_build_object('method', method, 'amount', amount) order by amount desc) from public.sale_payments where sale_id = v_sale), '[]'::jsonb));
  return v_res;
end $function$


CREATE OR REPLACE FUNCTION public.pos_invoice_block(p_token uuid, p_register_id text, p_device_id text, p_force boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_store uuid; v_user uuid; v_role text; v_reg text; v_dev text; v_blk public.invoice_blocks;
        v_base bigint; v_start int; v_bno int; v_rn int; v_floor int;
begin
  perform public.require_perm(p_token, 'sell');
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  v_reg := coalesce(nullif(btrim(coalesce(p_register_id,'')),''), '1');
  v_dev := nullif(btrim(coalesce(p_device_id,'')), '');
  if v_dev is null then raise exception 'الجهاز مش معروف — مفيش أرقام جديدة' using errcode='P0001'; end if;
  v_rn := greatest(1, coalesce(nullif(regexp_replace(v_reg,'\D','','g'),'')::int, 1));
  v_floor := v_rn * 1000;
  perform pg_advisory_xact_lock(hashtext(v_store::text || ':' || v_reg));
  select * into v_blk from public.invoice_blocks where store_id=v_store and register_id=v_reg and device_id=v_dev order by block_no desc limit 1;
  if found and v_blk.next_no <= v_blk.block_end then
    return jsonb_build_object('block_no', v_blk.block_no, 'block_start', v_blk.block_start, 'block_end', v_blk.block_end, 'next_no', v_blk.next_no);
  end if;
  select greatest(
    coalesce((select max(invoice_no) from public.sales where store_id=v_store and register_id=v_reg and invoice_no > v_floor), 0),
    coalesce((select max(block_end) from public.invoice_blocks where store_id=v_store and register_id=v_reg and block_end > v_floor), 0),
    v_floor) into v_base;
  v_start := ((v_base / 1000) * 1000 + 1)::int;
  if v_start < v_floor + 1 then v_start := v_floor + 1; end if;
  select coalesce(max(block_no),0) + 1 into v_bno from public.invoice_blocks where store_id=v_store and register_id=v_reg and device_id=v_dev;
  insert into public.invoice_blocks(store_id, register_id, device_id, block_no, block_start, block_end, next_no)
  values (v_store, v_reg, v_dev, v_bno, v_start, least(v_start + 999, v_floor + 999), v_start)
  returning * into v_blk;
  return jsonb_build_object('block_no', v_blk.block_no, 'block_start', v_blk.block_start, 'block_end', v_blk.block_end, 'next_no', v_blk.next_no);
end $function$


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
$function$


CREATE OR REPLACE FUNCTION public.pos_moves_list(p_token uuid, p_from date, p_to date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'inventory_edit');
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', m.id, 'kind', m.kind, 'product', p.name, 'qty_milli', m.qty_milli,
             'unit_cost', m.unit_cost, 'reason', m.reason, 'user_name', m.user_name, 'created_at', m.created_at)
             order by m.created_at desc)
      from public.stock_moves m join public.products p on p.id = m.product_id
     where m.store_id = v_s and m.created_at::date between p_from and p_to), '[]'::jsonb);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_perms_list(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'manage_roles');
  return coalesce((select jsonb_agg(jsonb_build_object('key', key, 'name', name_ar, 'grp', grp) order by grp, key)
                     from public.permissions), '[]'::jsonb);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_ping()
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$ select jsonb_build_object('ok', true, 'version', 'v2'); $function$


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
              from public.purchase_order_lines l where l.po_id = p_po), '[]'::jsonb));
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_po_list(p_token uuid, p_status text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'purchase_manage');
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', o.id, 'po_no', o.po_no, 'status', o.status, 'expected_total', o.expected_total,
      'supplier_id', o.supplier_id, 'supplier_name', s.name,
      'created_at', o.created_at, 'received_at', o.received_at,
      'lines', (select count(*) from public.purchase_order_lines l where l.po_id = o.id))
      order by o.created_at desc)
      from public.purchase_orders o join public.suppliers s on s.id = o.supplier_id
     where o.store_id = v_s and (p_status is null or o.status = p_status)), '[]'::jsonb);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_po_save(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_id uuid; v_sup uuid; v_total bigint := 0; v_status text; v_no int; l jsonb;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'purchase_manage');
  v_id := nullif(p_payload->>'id','')::uuid;
  v_sup := nullif(p_payload->>'supplier_id','')::uuid;
  if v_sup is null or not exists (select 1 from public.suppliers where id = v_sup and store_id = v_s) then
    raise exception 'اختار مورد صحيح' using errcode = '22023';
  end if;
  if jsonb_array_length(coalesce(p_payload->'lines','[]'::jsonb)) = 0 then
    raise exception 'أمر الشراء لازم يكون فيه صنف واحد على الأقل' using errcode = '22023';
  end if;

  for l in select * from jsonb_array_elements(p_payload->'lines') loop
    v_total := v_total + round(coalesce((l->>'expected_cost')::numeric,0) * coalesce((l->>'milli')::numeric,0) / 1000);
  end loop;

  if v_id is null then
    v_no := public.next_doc_no(v_s, 'po');
    insert into public.purchase_orders (store_id, supplier_id, po_no, status, expected_total, notes,
                                        created_by, created_by_name)
    values (v_s, v_sup, v_no, 'draft', v_total, nullif(p_payload->>'notes',''), v_u,
            (select name from public.store_users where id = v_u))
    returning id into v_id;
  else
    select status into v_status from public.purchase_orders where id = v_id and store_id = v_s;
    if v_status is null then
      raise exception 'أمر الشراء مش موجود' using errcode = '22023';
    end if;
    if v_status <> 'draft' then
      raise exception 'أمر الشراء اتستلم خلاص — مينفعش يتعدل' using errcode = '22023';
    end if;
    update public.purchase_orders
       set supplier_id = v_sup, expected_total = v_total, notes = nullif(p_payload->>'notes','')
     where id = v_id and store_id = v_s;
    delete from public.purchase_order_lines where po_id = v_id;
  end if;

  insert into public.purchase_order_lines (po_id, store_id, product_id, name, unit, factor, milli, expected_cost, line_total)
  select v_id, v_s, nullif(ln->>'product_id','')::uuid, coalesce(ln->>'name','صنف'), coalesce(ln->>'unit','piece'),
         coalesce((ln->>'factor')::int,1), coalesce((ln->>'milli')::bigint,0), coalesce((ln->>'expected_cost')::bigint,0),
         round(coalesce((ln->>'expected_cost')::numeric,0) * coalesce((ln->>'milli')::numeric,0) / 1000)
    from jsonb_array_elements(p_payload->'lines') ln;

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'po_save',
          'أمر شراء ' || v_total::text || ' قرش', 'po:' || v_id::text);

  return jsonb_build_object('id', v_id, 'po_no', coalesce(v_no, (select po_no from public.purchase_orders where id = v_id)),
                            'expected_total', v_total, 'status', 'draft');
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_printer_get(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v uuid; r jsonb;
begin
  select store_id into v from public.require_session(p_token);
  select jsonb_build_object('mode', coalesce(mode,'browser'), 'paper', coalesce(paper,80), 'auto', coalesce(auto,false), 'name', coalesce(name,''))
    into r from public.store_printers where store_id = v;
  return coalesce(r, '{}'::jsonb);
end $function$


CREATE OR REPLACE FUNCTION public.pos_printer_save(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v uuid; u uuid;
begin
  select store_id, user_id into v, u from public.require_session(p_token);
  insert into public.store_printers(store_id, mode, paper, auto, name, updated_at)
  values (v, coalesce(p_payload->>'mode','browser'), coalesce((p_payload->>'paper')::int, 80),
          coalesce((p_payload->>'auto')::boolean, false), coalesce(p_payload->>'name',''), now())
  on conflict (store_id) do update set mode = excluded.mode, paper = excluded.paper,
    auto = excluded.auto, name = excluded.name, updated_at = now();
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v, u, '', 'printer_save', 'حفظ إعدادات الطباعة للفرع', 'printer:' || v::text);
  return jsonb_build_object('ok', true);
end $function$


CREATE OR REPLACE FUNCTION public.pos_product_upsert(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'inventory_edit');
  -- تعديل سعر البيع لوحده محتاج صلاحية تعديل الأسعار
  if (p_payload ? 'sell_price') and exists (
       select 1 from public.products p
        where p.id = nullif(p_payload->>'id','')::uuid and p.store_id = v_s
          and p.sell_price is distinct from (p_payload->>'sell_price')::int)
     and not public.has_perm(v_s, v_u, 'edit_price') then
    raise exception 'تعديل سعر البيع محتاج صلاحية تعديل الأسعار' using errcode = '42501';
  end if;
  return public.pos_product_upsert_impl(p_token, p_payload);
end; $function$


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
$function$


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
$function$


CREATE OR REPLACE FUNCTION public.pos_promo_delete(p_token uuid, p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_role text; v_name text;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  perform set_config('app.store_id', v_store::text, true);
  perform public.require_perm(p_token, 'settings');
  select name into v_name from public.promotions where id = p_id and store_id = v_store;
  if v_name is null then raise exception 'العرض مش موجود' using errcode='P0001'; end if;
  delete from public.promotions where id = p_id and store_id = v_store;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, '', 'promo_delete', 'حذف عرض: ' || v_name, 'promo:' || p_id);
  return jsonb_build_object('ok', true);
end $function$


CREATE OR REPLACE FUNCTION public.pos_promo_list(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_role text;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  perform set_config('app.store_id', v_store::text, true);
  return coalesce((select jsonb_agg(jsonb_build_object(
    'id', p.id, 'name', p.name, 'kind', p.kind, 'scope', p.scope,
    'product_id', p.product_id, 'category', p.category,
    'value_bp', p.value_bp, 'value_amount', p.value_amount,
    'min_qty_milli', p.min_qty_milli, 'bundle_price', p.bundle_price,
    'buy_milli', p.buy_milli, 'free_milli', p.free_milli,
    'starts_at', p.starts_at, 'ends_at', p.ends_at, 'active', p.active
  ) order by p.created_at desc) from public.promotions p where p.store_id = v_store), '[]'::jsonb);
end $function$


CREATE OR REPLACE FUNCTION public.pos_promo_save(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_role text; v_id uuid; v_kind text; v_scope text;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  perform set_config('app.store_id', v_store::text, true);
  perform public.require_perm(p_token, 'settings');
  v_id := nullif(p_payload->>'id','')::uuid;
  v_kind := coalesce(p_payload->>'kind','percent');
  v_scope := coalesce(p_payload->>'scope','product');
  if coalesce(trim(p_payload->>'name'),'') = '' then raise exception 'اكتب اسم العرض' using errcode='P0001'; end if;
  if v_kind not in ('percent','amount','qty_break','bxgy') then raise exception 'نوع العرض مش معروف' using errcode='P0001'; end if;
  if v_scope = 'product' and nullif(p_payload->>'product_id','') is null then raise exception 'اختار الصنف' using errcode='P0001'; end if;
  if v_scope = 'category' and coalesce(trim(p_payload->>'category'),'') = '' then raise exception 'اكتب اسم الفئة' using errcode='P0001'; end if;
  if v_id is null then
    insert into public.promotions(store_id, name, kind, scope, product_id, category, value_bp, value_amount,
      min_qty_milli, bundle_price, buy_milli, free_milli, starts_at, ends_at, active, created_by)
    values (v_store, trim(p_payload->>'name'), v_kind, v_scope,
      nullif(p_payload->>'product_id','')::uuid, nullif(trim(p_payload->>'category'),''),
      nullif(p_payload->>'value_bp','')::int, nullif(p_payload->>'value_amount','')::bigint,
      nullif(p_payload->>'min_qty_milli','')::bigint, nullif(p_payload->>'bundle_price','')::bigint,
      nullif(p_payload->>'buy_milli','')::bigint, nullif(p_payload->>'free_milli','')::bigint,
      coalesce(nullif(p_payload->>'starts_at','')::timestamptz, now()),
      nullif(p_payload->>'ends_at','')::timestamptz,
      coalesce((p_payload->>'active')::boolean, true), coalesce(p_payload->>'user_name',''))
    returning id into v_id;
  else
    update public.promotions set
      name = trim(p_payload->>'name'), kind = v_kind, scope = v_scope,
      product_id = nullif(p_payload->>'product_id','')::uuid, category = nullif(trim(p_payload->>'category'),''),
      value_bp = nullif(p_payload->>'value_bp','')::int, value_amount = nullif(p_payload->>'value_amount','')::bigint,
      min_qty_milli = nullif(p_payload->>'min_qty_milli','')::bigint, bundle_price = nullif(p_payload->>'bundle_price','')::bigint,
      buy_milli = nullif(p_payload->>'buy_milli','')::bigint, free_milli = nullif(p_payload->>'free_milli','')::bigint,
      starts_at = coalesce(nullif(p_payload->>'starts_at','')::timestamptz, now()),
      ends_at = nullif(p_payload->>'ends_at','')::timestamptz,
      active = coalesce((p_payload->>'active')::boolean, true)
    where id = v_id and store_id = v_store;
    if not found then raise exception 'العرض مش موجود' using errcode='P0001'; end if;
  end if;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, coalesce(p_payload->>'user_name',''), 'promo_save',
    'حفظ عرض: ' || trim(p_payload->>'name') || ' (' || v_kind || ')', 'promo:' || v_id);
  return jsonb_build_object('ok', true, 'id', v_id);
end $function$


CREATE OR REPLACE FUNCTION public.pos_receive(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_s uuid; v_u uuid; v_sup uuid; v_po uuid; v_receipt uuid; v_no int;
  v_total bigint := 0; l jsonb; v_pid uuid; v_milli bigint; v_factor bigint; v_cost bigint;
  v_need bigint; v_old_stock bigint; v_old_buy bigint; v_name text; v_exp date;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'receive_stock');
  perform set_config('app.store_id', v_s::text, true);

  v_sup := nullif(p_payload->>'supplier_id','')::uuid;
  v_po := nullif(p_payload->>'po_id','')::uuid;
  if v_sup is null or not exists (select 1 from public.suppliers where id = v_sup and store_id = v_s) then
    raise exception 'اختار مورد صحيح' using errcode = '22023';
  end if;
  if jsonb_array_length(coalesce(p_payload->'lines','[]'::jsonb)) = 0 then
    raise exception 'الاستلام لازم يكون فيه صنف واحد على الأقل' using errcode = '22023';
  end if;
  if v_po is not null then
    if not exists (select 1 from public.purchase_orders where id = v_po and store_id = v_s) then
      raise exception 'أمر الشراء مش موجود' using errcode = '22023';
    end if;
    if exists (select 1 from public.purchase_orders where id = v_po and status = 'received') then
      raise exception 'أمر الشراء ده اتستلم قبل كده' using errcode = '22023';
    end if;
  end if;

  v_no := public.next_doc_no(v_s, 'receipt');
  insert into public.goods_receipts (store_id, supplier_id, po_id, receipt_no, received_by, received_by_name, notes)
  values (v_s, v_sup, v_po, v_no, v_u, (select name from public.store_users where id = v_u), nullif(p_payload->>'notes',''))
  returning id into v_receipt;

  for l in select * from jsonb_array_elements(p_payload->'lines') loop
    v_pid := nullif(l->>'product_id','')::uuid;
    v_milli := coalesce((l->>'milli')::bigint, 0);
    v_factor := coalesce((l->>'factor')::bigint, 1);
    v_cost := coalesce((l->>'unit_cost')::bigint, 0);
    v_exp := nullif(l->>'expiry','')::date;
    if v_milli <= 0 then
      raise exception 'كمية غير صحيحة في %', coalesce(l->>'name','') using errcode = '22023';
    end if;
    if v_cost <= 0 then
      raise exception 'تكلفة غير صحيحة في %', coalesce(l->>'name','') using errcode = '22023';
    end if;
    v_need := v_milli * v_factor;

    insert into public.goods_receipt_lines (receipt_id, store_id, product_id, name, unit, factor, milli, unit_cost, line_total)
    values (v_receipt, v_s, v_pid, coalesce(l->>'name','صنف'), coalesce(l->>'unit','piece'),
            v_factor::int, v_milli, v_cost, round(v_cost::numeric * v_milli::numeric / 1000));

    v_total := v_total + round(v_cost::numeric * v_milli::numeric / 1000);

    if v_pid is not null then
      select stock_milli, coalesce(buy_price,0), name into v_old_stock, v_old_buy, v_name
        from public.products where id = v_pid and store_id = v_s for update;
      if v_name is null then
        raise exception 'الصنف مش موجود في المحل ده' using errcode = '22023';
      end if;
      update public.products
         set stock_milli = stock_milli + v_need,
             buy_price = case when (v_old_stock + v_need) > 0
                              then round(((v_old_stock * v_old_buy) + (v_need * v_cost))::numeric / (v_old_stock + v_need))
                              else v_cost end,
             updated_at = now()
       where id = v_pid and store_id = v_s;

      -- تشغيلة جديدة بالصلاحية (لو اتحددت) — عشان FEFO
      insert into public.product_batches (store_id, product_id, batch_no, expiry, qty_milli, unit_cost, supplier_id, receipt_id)
      values (v_s, v_pid, nullif(l->>'batch_no',''), v_exp, v_need, v_cost, v_sup, v_receipt);

      insert into public.stock_moves (store_id, product_id, kind, qty_milli, unit_cost, ref_type, ref_id, user_id, user_name)
      values (v_s, v_pid, 'adjust_in', v_need, v_cost, 'receipt', v_no::text, v_u,
              (select name from public.store_users where id = v_u));
    end if;
  end loop;

  update public.goods_receipts set total_cost = v_total where id = v_receipt;
  if v_po is not null then
    update public.purchase_orders
       set status = 'received', received_at = now(),
           received_by_name = (select name from public.store_users where id = v_u)
     where id = v_po and store_id = v_s;
  end if;

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'receipt',
          'استلام بضاعة ' || v_total::text || ' قرش', 'receipt:' || v_no);

  return jsonb_build_object('ok', true, 'receipt_no', v_no, 'receipt_id', v_receipt, 'total_cost', v_total);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_receive_v2(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_s uuid; v_u uuid; v_uname text; v_sup uuid; v_total bigint; v_mode text; v_op text;
  v_r jsonb; v_rid uuid; v_inv uuid; v_bal bigint;
  v_prev uuid; v_prev_no int; v_prev_total bigint;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'receive_stock'::text);
  perform set_config('app.store_id', v_s::text, true);
  v_mode := coalesce(nullif(p_payload->>'pay_mode',''), 'credit');
  if v_mode not in ('credit','cash') then
    raise exception 'طريقة الدفع غلط' using errcode = '22023';
  end if;
  v_op := nullif(p_payload->>'op_id','');
  if v_op is not null then
    select id, receipt_no, total_cost into v_prev, v_prev_no, v_prev_total
      from public.goods_receipts where store_id = v_s and op_id = v_op limit 1;
    if found then
      return jsonb_build_object('ok', true, 'duplicate', true, 'receipt_id', v_prev,
                                'receipt_no', v_prev_no, 'total_cost', coalesce(v_prev_total,0),
                                'pay_mode', v_mode, 'supplier_balance', public.supplier_balance(v_s, nullif(p_payload->>'supplier_id','')::uuid));
    end if;
  end if;
  v_r := public.pos_receive(p_token, p_payload);
  v_total := coalesce((v_r->>'total_cost')::bigint, 0);
  v_rid := nullif(v_r->>'receipt_id','')::uuid;
  v_sup := nullif(p_payload->>'supplier_id','')::uuid;
  if v_op is not null and v_rid is not null then
    begin
      update public.goods_receipts set op_id = v_op where id = v_rid;
    exception when unique_violation then
      raise exception 'الاستلام ده اتسجل قبل كده — مفيش استلام مكرر.' using errcode = 'P0001';
    end;
  end if;
  select store_id, received_by, received_by_name into v_s, v_u, v_uname from public.goods_receipts where id = v_rid;
  if v_total > 0 and v_s is not null then
    insert into public.supplier_invoices (store_id, supplier_id, receipt_id, invoice_no, issued_at, total, notes)
    values (v_s, v_sup, v_rid, 'R' || (v_r->>'receipt_no'), current_date, v_total, 'فاتورة استلام بضاعة')
    returning id into v_inv;
    insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
    values (v_s, v_u, v_uname, 'supplier_invoice', 'فاتورة مورد من استلام ' || v_total::text || ' قرش', 'sinv:' || v_inv::text);
    if v_mode = 'cash' then
      insert into public.supplier_payments (store_id, supplier_id, invoice_id, amount, method, paid_at, notes, created_by, created_by_name)
      values (v_s, v_sup, v_inv, v_total, 'cash', current_date, 'دفع نقدي مع الاستلام', v_u, v_uname);
      insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
      values (v_s, v_u, v_uname, 'supplier_payment', 'دفعة لمورد ' || v_total::text || ' قرش', 'spay:' || v_inv::text);
    end if;
  end if;
  v_bal := public.supplier_balance(v_s, v_sup);
  return v_r || jsonb_build_object('pay_mode', v_mode, 'supplier_balance', v_bal, 'duplicate', false);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_register_claim(p_token uuid, p_register_id text, p_device_id text, p_instance_id text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_store uuid; v_user uuid; v_role text; v_row public.register_claims; v_reg text; v_live boolean;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  if p_device_id is null or length(btrim(p_device_id)) = 0 then
    raise exception 'الجهاز مش معرّف' using errcode='P0001';
  end if;
  v_reg := coalesce(nullif(btrim(p_register_id),''),'1');
  insert into public.register_claims(store_id, register_id, device_id, instance_id, user_id)
    values (v_store, v_reg, p_device_id, p_instance_id, v_user)
    on conflict (store_id, register_id) do nothing;
  select * into v_row from public.register_claims where store_id=v_store and register_id=v_reg;
  v_live := v_row.last_seen > now() - interval '3 minutes';
  if v_live and v_row.device_id <> p_device_id then
    raise exception 'الماكينة رقم % مفتوحة على جهاز تاني دلوقتي — اقفلها من الجهاز الأول أو استنى ٣ دقايق', v_reg using errcode='P0001';
  end if;
  if v_live and p_instance_id is not null and v_row.instance_id is not null and v_row.instance_id <> p_instance_id then
    raise exception 'الماكينة رقم % مفتوحة في نافذة تانية على نفس الجهاز — اقفل التانية الأول أو استنى ٣ دقايق', v_reg using errcode='P0001';
  end if;
  update public.register_claims set device_id=p_device_id, instance_id=coalesce(p_instance_id, instance_id), user_id=v_user, last_seen=now(),
    claimed_at = case when device_id <> p_device_id then now() else claimed_at end
    where store_id=v_store and register_id=v_reg;
  return jsonb_build_object('ok',true,'register_id',v_reg,'device_id',p_device_id,'instance_id',p_instance_id);
end $function$


CREATE OR REPLACE FUNCTION public.pos_register_rename(p_token uuid, p_register_id uuid, p_name text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_store uuid; v_name text;
begin
  select store_id into v_store from public.require_session(p_token);
  v_name := nullif(btrim(coalesce(p_name,'')),'');
  if v_name is null then raise exception 'اسم الماكينة مطلوب' using errcode='P0001'; end if;
  update public.store_registers set name = left(v_name, 40) where id = p_register_id and store_id = v_store;
  if not found then raise exception 'الماكينة مش موجودة في المحل ده' using errcode='P0001'; end if;
  return jsonb_build_object('ok',true,'name',left(v_name,40));
end $function$


CREATE OR REPLACE FUNCTION public.pos_register_store(p_code text, p_password text, p_name text, p_manager_name text, p_pin text, p_phone text DEFAULT NULL::text, p_address text DEFAULT NULL::text, p_tax text DEFAULT NULL::text, p_register_id text DEFAULT '1'::text, p_vat_bp integer DEFAULT 1400, p_vat_mode text DEFAULT 'included'::text, p_activation text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_id uuid; v_user uuid; v_token uuid; v_act text; v_recovery text;
begin
  select value into v_act from public.app_settings where key = 'activation_code';
  if v_act is null then
    raise exception 'التسجيل مقفول — كود التفعيل مش متظبط' using errcode = 'P0001';
  end if;
  if crypt(coalesce(trim(p_activation),''), v_act) <> v_act then
    raise exception 'كود التفعيل غلط — اطلب الكود من صاحب البرنامج' using errcode = 'P0001';
  end if;
  if coalesce(trim(p_code),'') = '' or coalesce(trim(p_name),'') = '' then
    raise exception 'كود المحل واسم المحل مطلوبين' using errcode = '22023';
  end if;
  if exists (select 1 from public.stores where code = trim(p_code)) then
    raise exception 'كود المحل ده مستخدم قبل كده — اختار كود تاني' using errcode = 'P0001';
  end if;
  if length(coalesce(p_password,'')) < 4 or length(coalesce(p_pin,'')) < 4 then
    raise exception 'كلمة السر ورقم المدير لازم ٤ خانات أو أكتر' using errcode = '22023';
  end if;

  v_recovery := upper(substr(md5(random()::text || clock_timestamp()::text), 1, 4)) || '-' ||
                upper(substr(md5(random()::text || clock_timestamp()::text), 1, 4)) || '-' ||
                upper(substr(md5(random()::text || clock_timestamp()::text), 1, 4));

  insert into public.stores (code, store_code, name, address, phone, tax_reg_no, register_id, vat_bp, vat_mode,
                             password_hash, recovery_hash, subscription_type, subscription_ends_at)
  values (trim(p_code), trim(p_code), p_name, p_address, p_phone, p_tax, coalesce(p_register_id,'1'),
          coalesce(p_vat_bp,1400), coalesce(p_vat_mode,'included'),
          crypt(p_password, gen_salt('bf')), crypt(v_recovery, gen_salt('bf')), 'trial', now() + interval '14 days')
  returning id into v_id;

  insert into public.store_users (store_id, name, role, pin_hash)
  values (v_id, p_manager_name, 'manager', crypt(p_pin, gen_salt('bf')))
  returning id into v_user;

  insert into public.store_sessions(store_id, user_id, kind, expires_at)
  values (v_id, v_user, 'session', now() + interval '12 hours')
  returning token into v_token;

  return jsonb_build_object(
    'token', v_token,
    'recovery_code', v_recovery,
    'store', jsonb_build_object('id', v_id, 'code', trim(p_code), 'name', p_name, 'address', p_address,
      'phone', p_phone, 'tax_reg_no', p_tax, 'register_id', coalesce(p_register_id,'1'),
      'vat_bp', coalesce(p_vat_bp,1400), 'vat_mode', coalesce(p_vat_mode,'included'),
      'scale_mode', 'weight', 'qr_payload', null, 'invoice_start', 1001,
      'subscription_type', 'trial', 'subscription_ends_at', now() + interval '14 days'),
    'user', jsonb_build_object('id', v_user, 'name', p_manager_name, 'role', 'manager'));
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_registers_list(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_store uuid; v_out jsonb;
begin
  select store_id into v_store from public.require_session(p_token);
  select coalesce(jsonb_agg(jsonb_build_object('id',r.id,'number',r.number,'name',r.name,
           'device',(select d.device_id from public.store_devices d where d.register_id=r.id limit 1)) order by r.number),'[]'::jsonb)
    into v_out from public.store_registers r where r.store_id = v_store;
  return jsonb_build_object('ok',true,'registers',v_out);
end $function$


CREATE OR REPLACE FUNCTION public.pos_report_day(p_token uuid, p_from timestamp with time zone, p_to timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_s uuid; v_u uuid; v_grp uuid;
  v_sales bigint; v_rets bigint; v_inv int; v_ret int; v_disc bigint; v_vat bigint;
  v_cash bigint; v_card bigint; v_visa bigint; v_wallet bigint; v_credit bigint;
  v_credit_issued bigint; v_credit_count int;
  v_col_cash bigint; v_col_card bigint; v_col_wallet bigint; v_col_count int;
  v_recv bigint; v_cust int; v_over int; v_pts bigint;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'view_reports'::text);
  select coalesce(branch_group_id, id) into v_grp from public.stores where id = v_s;
  select coalesce(sum(case when s.type='sale' then s.total else 0 end),0),
         coalesce(sum(case when s.type='return' then s.total else 0 end),0),
         count(*) filter (where s.type='sale'),
         count(*) filter (where s.type='return'),
         coalesce(sum(s.discount),0),
         coalesce(sum(case when s.type='return' then -s.vat else s.vat end),0)
    into v_sales, v_rets, v_inv, v_ret, v_disc, v_vat
    from public.sales s
   where s.store_id in (select id from public.stores where coalesce(branch_group_id, id) = v_grp)
     and s.created_at >= p_from and s.created_at < p_to
     and s.void is not true and s.deleted_at is null;
  select coalesce(sum(case when q.m='cash' then q.a else 0 end),0),
         coalesce(sum(case when q.m='card' then q.a else 0 end),0),
         coalesce(sum(case when q.m='visa' then q.a else 0 end),0),
         coalesce(sum(case when q.m='wallet' then q.a else 0 end),0),
         coalesce(sum(case when q.m='credit' then q.a else 0 end),0)
    into v_cash, v_card, v_visa, v_wallet, v_credit
    from (select p.method m, case when s.type='return' then -p.amount else p.amount end a
            from public.sale_payments p join public.sales s on s.id = p.sale_id
           where s.store_id in (select id from public.stores where coalesce(branch_group_id, id) = v_grp)
             and s.created_at >= p_from and s.created_at < p_to
             and s.void is not true and s.deleted_at is null) q;
  select coalesce(sum(p.amount),0), count(distinct s.id)
    into v_credit_issued, v_credit_count
    from public.sale_payments p join public.sales s on s.id = p.sale_id
   where s.store_id in (select id from public.stores where coalesce(branch_group_id, id) = v_grp)
     and s.created_at >= p_from and s.created_at < p_to
     and s.void is not true and s.deleted_at is null
     and s.type = 'sale' and p.method = 'credit';
  select coalesce(sum(case when l.method='cash' then -l.amount else 0 end),0),
         coalesce(sum(case when l.method='card' then -l.amount else 0 end),0),
         coalesce(sum(case when l.method='wallet' then -l.amount else 0 end),0),
         count(*)
    into v_col_cash, v_col_card, v_col_wallet, v_col_count
    from public.customer_ledger l
   where l.store_id in (select id from public.stores where coalesce(branch_group_id, id) = v_grp)
     and l.kind = 'payment' and l.created_at >= p_from and l.created_at < p_to;
  select coalesce(sum(c.balance),0), count(*),
         count(*) filter (where c.credit_limit > 0 and c.balance >= c.credit_limit),
         coalesce(sum(c.points),0)
    into v_recv, v_cust, v_over, v_pts
    from public.customers c
   where coalesce(c.branch_group_id, c.store_id) = v_grp and c.active;
  return jsonb_build_object(
    'sales_total', v_sales, 'returns_total', v_rets, 'net', v_sales - v_rets,
    'invoice_count', v_inv, 'return_count', v_ret,
    'discount_total', v_disc, 'vat_total', v_vat,
    'by_method', jsonb_build_object('cash', v_cash, 'card', v_card, 'visa', v_visa, 'wallet', v_wallet, 'credit', v_credit),
    'credit_issued', v_credit_issued, 'credit_count', v_credit_count,
    'collections', jsonb_build_object('cash', v_col_cash, 'card', v_col_card, 'wallet', v_col_wallet,
                                      'total', v_col_cash + v_col_card + v_col_wallet, 'count', v_col_count),
    'customers', jsonb_build_object('receivable', v_recv, 'count', v_cust, 'over_limit', v_over, 'points', v_pts)
  );
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_report_expiry(p_token uuid, p_days integer DEFAULT 30)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'view_reports');
  return jsonb_build_object(
    'days', p_days,
    'expired', coalesce((select jsonb_agg(jsonb_build_object('product', p.name, 'batch_no', b.batch_no,
                 'expiry', b.expiry, 'qty_milli', b.qty_milli, 'unit_cost', b.unit_cost) order by b.expiry)
                 from public.product_batches b join public.products p on p.id = b.product_id
                where b.store_id = v_s and b.qty_milli > 0 and b.expiry < current_date), '[]'::jsonb),
    'soon', coalesce((select jsonb_agg(jsonb_build_object('product', p.name, 'batch_no', b.batch_no,
                 'expiry', b.expiry, 'qty_milli', b.qty_milli, 'unit_cost', b.unit_cost) order by b.expiry)
                 from public.product_batches b join public.products p on p.id = b.product_id
                where b.store_id = v_s and b.qty_milli > 0 and b.expiry >= current_date
                  and b.expiry <= current_date + (p_days || ' days')::interval), '[]'::jsonb));
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_report_purchases(p_token uuid, p_from date, p_to date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'view_reports');
  return jsonb_build_object(
    'from', p_from, 'to', p_to,
    'total', coalesce((select sum(total_cost) from public.goods_receipts
                        where store_id = v_s and received_at::date between p_from and p_to), 0),
    'receipts', coalesce((select jsonb_agg(jsonb_build_object('receipt_no', r.receipt_no, 'supplier', s.name,
                        'total_cost', r.total_cost, 'received_at', r.received_at) order by r.received_at desc)
                   from public.goods_receipts r join public.suppliers s on s.id = r.supplier_id
                  where r.store_id = v_s and r.received_at::date between p_from and p_to), '[]'::jsonb),
    'by_supplier', coalesce((select jsonb_agg(jsonb_build_object('name', s.name, 'total', t.tot) order by t.tot desc)
                       from (select supplier_id, sum(total_cost) as tot from public.goods_receipts
                              where store_id = v_s and received_at::date between p_from and p_to
                              group by supplier_id) t
                       join public.suppliers s on s.id = t.supplier_id), '[]'::jsonb));
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_report_supplier_balances(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'view_reports');
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', s.id, 'name', s.name, 'phone', s.phone,
             'balance', public.supplier_balance(v_s, s.id)) order by public.supplier_balance(v_s, s.id) desc)
      from public.suppliers s where s.store_id = v_s and s.active), '[]'::jsonb);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_restore_sale(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  perform public.require_perm(p_token, 'delete_sale');
  return public.pos_restore_sale_impl(p_token, p_payload);
end; $function$


CREATE OR REPLACE FUNCTION public.pos_restore_sale_impl(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_role text; v_id uuid; v_s public.sales; v_short text; v_actor text;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  perform set_config('app.store_id', v_store::text, true);
  v_id := nullif(p_payload->>'id','')::uuid;
  if v_id is null then raise exception 'مفيش رقم فاتورة' using errcode='P0001'; end if;
  select * into v_s from public.sales where id = v_id and store_id = v_store;
  if not found then raise exception 'الفاتورة مش موجودة في المحل ده' using errcode='P0001'; end if;
  if v_s.deleted_at is null then return jsonb_build_object('ok', true, 'duplicate', true); end if;
  select string_agg(i.name, '، ') into v_short
    from public.sale_items i join public.products p on p.id = i.product_id and p.store_id = v_store
    where i.sale_id = v_id and p.stock_milli < (i.milli * coalesce(i.factor,1));
  if v_short is not null then raise exception 'المخزون مش كافي لاسترجاع الفاتورة: %', v_short using errcode='P0001'; end if;
  v_actor := coalesce(nullif(p_payload->>'user_name',''), v_role);
  update public.products p set stock_milli = p.stock_milli - (i.milli * coalesce(i.factor,1)), updated_at = now()
    from public.sale_items i where i.sale_id = v_id and p.id = i.product_id and p.store_id = v_store;
  insert into public.stock_moves(store_id, product_id, kind, qty_milli, unit_cost, reason, note, ref_type, ref_id, user_id, user_name)
  select v_store, i.product_id, 'adjust_out', (i.milli * coalesce(i.factor,1)), p.buy_price,
         'استرجاع فاتورة رقم ' || v_s.invoice_no, 'من سلة المحذوفات', 'invoice', v_s.invoice_no::text, v_user, v_actor
    from public.sale_items i join public.products p on p.id = i.product_id and p.store_id = v_store
   where i.sale_id = v_id;
  update public.sales set deleted_at = null, restored_at = now() where id = v_id;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, v_actor, 'restore_sale',
          'استرجاع فاتورة رقم ' || v_s.invoice_no || ' من سلة المحذوفات', 'invoice:' || v_s.invoice_no);
  return jsonb_build_object('ok', true, 'id', v_id);
end; $function$


CREATE OR REPLACE FUNCTION public.pos_return(p_token uuid, p_payload jsonb, p_approval uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare r jsonb; v_store uuid; v_user uuid; v_orig uuid; v_ret uuid; v_cust uuid;
        v_credit bigint; v_pts_earn bigint; v_pts_use bigint; v_total_orig bigint;
        v_ret_total bigint; v_credit_prev bigint; v_credit_rev bigint;
        v_earn_rev bigint; v_use_back bigint; v_delta bigint; v_ret_no int;
        v_name text; v_bal bigint; v_cum_ret bigint; v_prior_pts bigint;
begin
  perform public.require_perm(p_token, 'refund');
  r := public.pos_return_impl(p_token, p_payload, p_approval);
  if r is null or coalesce((r->>'ok')::boolean, false) is not true then return r; end if;

  select store_id, user_id into v_store, v_user from public.require_session(p_token);
  v_orig := nullif(p_payload->>'ref_invoice_id','')::uuid;
  select customer_id, coalesce(credit_amount,0), coalesce(points_earned,0), coalesce(points_used,0), total
    into v_cust, v_credit, v_pts_earn, v_pts_use, v_total_orig
    from public.sales where id = v_orig and store_id = v_store;
  if v_cust is null then return r; end if;

  v_ret := nullif(p_payload->>'id','')::uuid;
  v_ret_total := coalesce((r->>'total')::bigint, 0);
  v_ret_no := coalesce((r->>'invoice_no')::int, 0);

  select coalesce(sum(case when l.amount < 0 then -l.amount else 0 end),0) into v_credit_prev
    from public.customer_ledger l
   where l.store_id = v_store and l.customer_id = v_cust and l.kind = 'return'
     and l.sale_id in (select s2.id from public.sales s2 where s2.type = 'return' and s2.ref_invoice_id = v_orig);
  v_credit_rev := least(greatest(v_credit - v_credit_prev, 0), v_ret_total);

  /* النقاط: بنحسب المستهدف التراكمي لكل المرتجعات على الفاتورة (مش كل مرتجع لوحده)
     عشان التقريب ميسيبش نقاط معلقة لما الفاتورة ترجع بالكامل. */
  select coalesce(sum(s2.total),0) into v_cum_ret
    from public.sales s2
   where s2.type = 'return' and s2.ref_invoice_id = v_orig and not s2.void and s2.id <> v_ret;
  select coalesce(sum(l.points),0) into v_prior_pts
    from public.customer_ledger l
   where l.store_id = v_store and l.customer_id = v_cust and l.kind = 'return'
     and l.sale_id in (select s2.id from public.sales s2
                        where s2.type = 'return' and s2.ref_invoice_id = v_orig and s2.id <> v_ret);
  v_cum_ret := v_cum_ret + v_ret_total;
  if coalesce(v_total_orig,0) > 0 then
    v_delta := (floor(v_pts_use::numeric * v_cum_ret / v_total_orig)
                - floor(v_pts_earn::numeric * v_cum_ret / v_total_orig)) - v_prior_pts;
  else
    v_delta := 0;
  end if;
  v_earn_rev := 0; v_use_back := 0;

  update public.customers
     set balance = greatest(balance - v_credit_rev, 0),
         points  = greatest(points + v_delta, 0)
   where id = v_cust and branch_group_id = (select coalesce(branch_group_id, id) from public.stores where id = v_store)
   returning name, balance into v_name, v_bal;

  if v_credit_rev <> 0 or v_delta <> 0 then
    insert into public.customer_ledger(store_id, customer_id, sale_id, kind, amount, points, note, user_name)
    values (v_store, v_cust, v_ret, 'return', -v_credit_rev, v_delta,
            'مرتجع فاتورة رقم ' || v_ret_no || ' على الفاتورة الأصلية', p_payload->>'cashier_name');
    insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
    values (v_store, v_user, p_payload->>'cashier_name', 'customer_return',
            'مرتجع على حساب العميل ' || coalesce(v_name,'') || ' — آجل اتخصم ' || v_credit_rev
            || ' قرش · نقاط ' || v_delta, 'invoice:' || v_ret_no);
  end if;

  update public.sales set customer_id = v_cust where id = v_ret;

  -- طريقة رد المبلغ: الجزء اللي اتخصم من الآجل مش كاش، والباقي كاش
  update public.sales
     set credit_amount = v_credit_rev,
         pay_method = case when v_credit_rev >= v_ret_total and v_ret_total > 0 then 'credit'
                           when v_credit_rev > 0 then 'split'
                           else pay_method end
   where id = v_ret;
  delete from public.sale_payments where sale_id = v_ret;
  if v_credit_rev > 0 then
    insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret, 'credit', v_credit_rev);
  end if;
  if v_ret_total - v_credit_rev > 0 then
    insert into public.sale_payments(store_id, sale_id, method, amount) values (v_store, v_ret, 'cash', v_ret_total - v_credit_rev);
  end if;

  return r || jsonb_build_object('customer_name', v_name, 'credit_reversed', v_credit_rev,
                                 'points_delta', v_delta, 'customer_balance', v_bal);
end $function$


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
end; $function$


CREATE OR REPLACE FUNCTION public.pos_role_delete(p_token uuid, p_role_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_sys boolean;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'manage_roles');
  select is_system into v_sys from public.store_roles where id = p_role_id and store_id = v_s;
  if v_sys is null then
    raise exception 'الدور مش موجود في المحل ده' using errcode = '22023';
  end if;
  if v_sys then
    raise exception 'الأدوار المبدئية مش بتتمسح' using errcode = '22023';
  end if;
  if exists (select 1 from public.store_users where role_id = p_role_id and active) then
    raise exception 'فيه مستخدمين على الدور ده — انقلهم لدور تاني الأول' using errcode = '22023';
  end if;
  delete from public.store_roles where id = p_role_id and store_id = v_s;
  insert into public.audit_log (store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'role_delete', p_role_id::text, p_role_id::text);
  return jsonb_build_object('id', p_role_id, 'deleted', true);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_role_save(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_id uuid; v_name text; v_perms jsonb; v_key text;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'manage_roles');
  perform public.seed_store_roles(v_s);
  v_id := nullif(p_payload->>'id','')::uuid;
  v_name := trim(coalesce(p_payload->>'name',''));
  v_perms := coalesce(p_payload->'perms', '[]'::jsonb);

  if v_name = '' then
    raise exception 'اسم الدور مطلوب' using errcode = '22023';
  end if;

  if v_id is null then
    v_key := 'role_' || substr(replace(gen_random_uuid()::text,'-',''),1,8);
    insert into public.store_roles (store_id, key, name, is_system)
    values (v_s, v_key, v_name, false) returning id into v_id;
  else
    if not exists (select 1 from public.store_roles where id = v_id and store_id = v_s) then
      raise exception 'الدور مش موجود في المحل ده' using errcode = '22023';
    end if;
    update public.store_roles set name = v_name where id = v_id and store_id = v_s;
  end if;

  delete from public.role_permissions where role_id = v_id;
  insert into public.role_permissions (role_id, perm)
  select v_id, value::text from jsonb_array_elements_text(v_perms)
   where value::text in (select key from public.permissions)
  on conflict do nothing;

  insert into public.audit_log (store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'role_save', v_name, v_id::text);

  return jsonb_build_object('id', v_id, 'name', v_name);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_roles_list(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'manage_roles');
  perform public.seed_store_roles(v_s);
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', r.id, 'key', r.key, 'name', r.name, 'is_system', r.is_system,
             'perms', coalesce((select jsonb_agg(rp.perm order by rp.perm)
                                  from public.role_permissions rp where rp.role_id = r.id), '[]'::jsonb),
             'users', (select count(*) from public.store_users u where u.role_id = r.id))
           order by r.is_system desc, r.created_at)
      from public.store_roles r where r.store_id = v_s), '[]'::jsonb);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_sale(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_store uuid; v_user uuid; v_role text; v_dev text; v_inst text; v_reg text; v_row public.register_claims; v_live boolean; v_client_no int; v_blk public.invoice_blocks; v_have_blk boolean := false; v_seq_before bigint; v_res jsonb; begin perform public.require_perm(p_token, 'sell'); if p_payload is null or coalesce(jsonb_array_length(p_payload->'lines'), 0) = 0 then raise exception 'الفاتورة فاضية — مفيش أصناف، مش هتتسجل' using errcode='P0001'; end if; v_dev := nullif(btrim(coalesce(p_payload->>'device_id','')), ''); if v_dev is not null then v_inst := nullif(btrim(coalesce(p_payload->>'instance_id','')), ''); v_reg := coalesce(nullif(btrim(p_payload->>'register_id'),''), '1'); select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token); select * into v_row from public.register_claims where store_id=v_store and register_id=v_reg; v_live := found and v_row.last_seen > now() - interval '3 minutes'; if v_live and v_row.device_id <> v_dev then raise exception 'الماكينة رقم % مفتوحة على جهاز تاني دلوقتي — البيع من الجهاز ده مرفوض', v_reg using errcode='P0001'; end if; if v_live and v_inst is not null and v_row.instance_id is not null and v_row.instance_id <> v_inst then raise exception 'الماكينة رقم % مفتوحة في نافذة تانية على نفس الجهاز — البيع من النافذة دي مرفوض', v_reg using errcode='P0001'; end if; v_client_no := nullif(btrim(coalesce(p_payload->>'invoice_no','')), '')::int; select * into v_blk from public.invoice_blocks where store_id=v_store and register_id=v_reg and device_id=v_dev and (v_client_no is null or (v_client_no >= block_start and v_client_no <= block_end)) order by block_no desc limit 1; v_have_blk := found; if v_client_no is not null and v_client_no > 0 and not v_have_blk then if exists (select 1 from public.invoice_blocks where store_id=v_store and register_id=v_reg and device_id=v_dev) then raise exception 'رقم الفاتورة % مش جوه أرقام الماكينة دي — الفاتورة ما اتسجلتش', v_client_no using errcode='P0001'; end if; end if; end if; select next_no into v_seq_before from public.invoice_sequences where store_id = v_store and register_id = v_reg; if v_have_blk and v_client_no is not null then update public.invoice_sequences set next_no = least(next_no, v_client_no) where store_id = v_store and register_id = v_reg; end if; v_res := public.pos_sale_impl(p_token, p_payload); if v_have_blk and v_client_no is not null then update public.invoice_sequences set next_no = greatest(next_no, coalesce(v_seq_before, 0)) where store_id = v_store and register_id = v_reg; end if; if v_dev is not null and v_have_blk and v_client_no is not null then update public.invoice_blocks set next_no = greatest(next_no, v_client_no + 1) where store_id=v_store and register_id=v_reg and device_id=v_dev and block_no=v_blk.block_no; end if; return v_res; end $function$


CREATE OR REPLACE FUNCTION public.pos_sale_by_no(p_token uuid, p_invoice_no integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_store uuid; v_user uuid; v_role text; v_sale jsonb; v_items jsonb; v_ret jsonb; v_id uuid;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  select to_jsonb(s) into v_sale from public.sales s
   where s.store_id = v_store and s.invoice_no = p_invoice_no and s.type = 'sale' and coalesce(s.void,false) = false
   order by s.created_at desc limit 1;
  if v_sale is null then return jsonb_build_object('found', false); end if;
  v_id := (v_sale->>'id')::uuid;
  select coalesce(jsonb_agg(to_jsonb(i)), '[]'::jsonb) into v_items from public.sale_items i where i.sale_id = v_id;
  select coalesce(jsonb_agg(jsonb_build_object('product_id', x.product_id, 'milli', x.milli)), '[]'::jsonb) into v_ret
    from (select i.product_id, sum(i.milli) as milli from public.sale_items i
            join public.sales r on r.id = i.sale_id
           where r.store_id = v_store and r.type = 'return' and r.ref_invoice_id = v_id
           group by i.product_id) x;
  return jsonb_build_object('found', true, 'sale', v_sale, 'items', v_items, 'returned', v_ret);
end $function$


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
$function$


CREATE OR REPLACE FUNCTION public.pos_shift_close(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  perform public.require_perm(p_token, 'shift_close');
  return public.pos_shift_close_impl(p_token, p_payload);
end; $function$


CREATE OR REPLACE FUNCTION public.pos_shift_close_impl(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$ select public.pos_shift_close_impl(p_token::text, p_payload) $function$


CREATE OR REPLACE FUNCTION public.pos_shift_close_impl(p_token text, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_role text; v_id uuid;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token::uuid);
  perform set_config('app.store_id', v_store::text, true);
  v_id := (p_payload->>'id')::uuid;
  update public.shifts set
    status = 'closed',
    closed_at = coalesce((p_payload->>'closed_at')::timestamptz, now()),
    counted_cash = (p_payload->>'counted_cash')::bigint,
    expected_cash = (p_payload->>'expected_cash')::bigint,
    over_short = (p_payload->>'over_short')::bigint,
    invoice_count = coalesce((p_payload->>'invoice_count')::int, 0),
    net_total = coalesce((p_payload->>'net_total')::bigint, 0),
    sales_total = coalesce((p_payload->>'sales_total')::bigint, 0),
    ret_total = coalesce((p_payload->>'ret_total')::bigint, 0),
    cash_total = coalesce((p_payload->>'cash_total')::bigint, 0),
    card_total = coalesce((p_payload->>'card_total')::bigint, 0),
    wallet_total = coalesce((p_payload->>'wallet_total')::bigint, 0),
    visa_total = coalesce((p_payload->>'visa_total')::bigint, 0),
    credit_total = coalesce((p_payload->>'credit_total')::bigint, 0),
    closed_by = coalesce(p_payload->>'closed_by','')
  where id = v_id and store_id = v_store;
  if not found then raise exception 'الوردية مش موجودة' using errcode = 'P0001'; end if;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, p_payload->>'closed_by', 'shift',
          'إغلاق وردية — متوقع ' || coalesce(p_payload->>'expected_cash','0') || ' · معدود ' || coalesce(p_payload->>'counted_cash','0')
          || ' · فرق ' || coalesce(p_payload->>'over_short','0') || ' · آجل ' || coalesce(p_payload->>'credit_total','0'),
          'shift:' || v_id);
  return jsonb_build_object('ok', true);
end $function$


CREATE OR REPLACE FUNCTION public.pos_shift_open(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  perform public.require_perm(p_token, 'shift_open');
  return public.pos_shift_open_impl(p_token, p_payload);
end; $function$


CREATE OR REPLACE FUNCTION public.pos_shift_open_impl(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_store uuid; v_user uuid; v_role text;
  v_id uuid;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  perform set_config('app.store_id', v_store::text, true);

  v_id := coalesce((p_payload->>'id')::uuid, gen_random_uuid());

  insert into public.shifts (id, store_id, register_id, cashier_id, cashier_name, opened_at, opening_float, status)
  values (v_id, v_store, coalesce(p_payload->>'register_id','1'), v_user,
          coalesce(p_payload->>'cashier_name',''), coalesce((p_payload->>'opened_at')::timestamptz, now()),
          coalesce((p_payload->>'opening_float')::bigint, 0), 'open')
  on conflict (id) do nothing;

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, p_payload->>'cashier_name', 'shift',
          'فتح وردية بعُهدة ' || coalesce(p_payload->>'opening_float','0'), 'shift:' || v_id);

  return jsonb_build_object('ok', true, 'id', v_id);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_stock_batches(p_token uuid, p_product uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'inventory_edit');
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', b.id, 'batch_no', b.batch_no, 'expiry', b.expiry,
             'qty_milli', b.qty_milli, 'unit_cost', b.unit_cost, 'created_at', b.created_at)
             order by b.expiry nulls last, b.created_at)
      from public.product_batches b where b.store_id = v_s and b.product_id = p_product), '[]'::jsonb);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_stock_move(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_s uuid; v_u uuid; v_pid uuid; v_kind text; v_qty bigint; v_cost bigint;
  v_reason text; v_stock bigint; v_name text; v_buy bigint; v_new bigint;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'inventory_edit');
  perform set_config('app.store_id', v_s::text, true);

  v_pid := nullif(p_payload->>'product_id','')::uuid;
  v_kind := coalesce(p_payload->>'kind','adjust_in');
  v_qty := coalesce((p_payload->>'milli')::bigint, 0);
  v_reason := nullif(trim(coalesce(p_payload->>'reason','')), '');
  if v_kind not in ('adjust_in','adjust_out','waste','count') then
    raise exception 'نوع الحركة غير معروف' using errcode = '22023';
  end if;
  if v_qty <= 0 then
    raise exception 'الكمية لازم تكون أكبر من صفر' using errcode = '22023';
  end if;
  if v_kind in ('waste','adjust_out') and v_reason is null then
    raise exception 'لازم تكتب سبب الهالك أو النقص' using errcode = '22023';
  end if;

  select stock_milli, name, coalesce(buy_price,0) into v_stock, v_name, v_buy
    from public.products where id = v_pid and store_id = v_s for update;
  if v_name is null then
    raise exception 'الصنف مش موجود في المحل ده' using errcode = '22023';
  end if;

  if v_kind in ('adjust_in','count') then
    v_new := v_stock + v_qty;
  else
    if v_qty > v_stock then
      raise exception 'الكمية أكبر من المتاح في المخزون (%)', v_name using errcode = '22023';
    end if;
    v_new := v_stock - v_qty;
  end if;

  update public.products set stock_milli = v_new, updated_at = now() where id = v_pid;

  if v_kind in ('adjust_out','waste') then
    perform public.consume_batches(v_s, v_pid, v_qty);
  end if;

  v_cost := coalesce(nullif((p_payload->>'unit_cost')::bigint,0), v_buy);
  insert into public.stock_moves (store_id, product_id, kind, qty_milli, unit_cost, reason, note,
                                  ref_type, ref_id, user_id, user_name)
  values (v_s, v_pid, v_kind, v_qty, v_cost, v_reason, nullif(p_payload->>'note',''),
          'manual', null, v_u, (select name from public.store_users where id = v_u));

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'stock_move',
          v_kind || ' — ' || v_name || ' — ' || v_qty::text || ' (ملي)', 'product:' || v_pid::text);

  return jsonb_build_object('ok', true, 'stock_milli', v_new, 'kind', v_kind, 'qty_milli', v_qty);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_store_get(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid;
begin
  select store_id into v_store from public.require_session(p_token);
  return (select to_jsonb(s) - 'password_hash' - 'recovery_hash' from public.stores s where s.id = v_store);
end $function$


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
      'scale_mode', s.scale_mode, 'qr_payload', s.qr_payload, 'logo', s.logo, 'invoice_start', s.invoice_start,
      'subscription_type', s.subscription_type, 'subscription_ends_at', s.subscription_ends_at,
      'loyalty_earn_per', coalesce(s.loyalty_earn_per, 0), 'loyalty_point_value', coalesce(s.loyalty_point_value, 0)),
    'users', v_users);
end $function$


CREATE OR REPLACE FUNCTION public.pos_store_recover(p_code text, p_recovery text, p_new_password text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_hash text; v_new text;
begin
  select id, recovery_hash into v_store, v_hash from public.stores where code = trim(coalesce(p_code,''));
  if v_store is null or v_hash is null then
    raise exception 'كود المحل أو كود الاسترجاع غلط' using errcode = 'P0001';
  end if;
  if crypt(coalesce(trim(p_recovery),''), v_hash) <> v_hash then
    raise exception 'كود المحل أو كود الاسترجاع غلط' using errcode = 'P0001';
  end if;
  if length(coalesce(p_new_password,'')) < 4 then
    raise exception 'كلمة السر الجديدة لازم ٤ خانات أو أكتر' using errcode = '22023';
  end if;
  v_new := upper(substr(md5(random()::text || clock_timestamp()::text), 1, 4)) || '-' ||
           upper(substr(md5(random()::text || clock_timestamp()::text), 1, 4)) || '-' ||
           upper(substr(md5(random()::text || clock_timestamp()::text), 1, 4));
  update public.stores
     set password_hash = crypt(p_new_password, gen_salt('bf')),
         recovery_hash = crypt(v_new, gen_salt('bf'))
   where id = v_store;
  delete from public.store_sessions where store_id = v_store;
  return jsonb_build_object('ok', true, 'code', trim(p_code), 'recovery_code', v_new);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_store_update(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  perform public.require_perm(p_token, 'settings');
  return public.pos_store_update_impl(p_token, p_payload);
end; $function$


CREATE OR REPLACE FUNCTION public.pos_store_update_impl(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$ select public.pos_store_update_impl(p_token::text, p_payload) $function$


CREATE OR REPLACE FUNCTION public.pos_store_update_impl(p_token text, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_store uuid; v_user uuid; v_role text;
        v_earn bigint; v_val bigint; v_earn2 bigint; v_val2 bigint;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token::uuid);
  if v_role <> 'manager' then raise exception 'تعديل بيانات المحل للمدير بس' using errcode = '42501'; end if;
  perform set_config('app.store_id', v_store::text, true);
  v_earn := coalesce((p_payload->>'loyalty_earn_per')::bigint, -1);
  v_val  := coalesce((p_payload->>'loyalty_point_value')::bigint, -1);
  if p_payload ? 'logo' and length(coalesce(p_payload->>'logo','')) > 300000 then
    raise exception 'شعار المحل كبير أوي' using errcode = '22023';
  end if;
  update public.stores set
    name = coalesce(p_payload->>'name', name),
    address = coalesce(p_payload->>'address', address),
    phone = coalesce(p_payload->>'phone', phone),
    tax_reg_no = coalesce(p_payload->>'tax_reg_no', tax_reg_no),
    register_id = coalesce(p_payload->>'register_id', register_id),
    vat_bp = coalesce((p_payload->>'vat_bp')::int, vat_bp),
    vat_mode = coalesce(p_payload->>'vat_mode', vat_mode),
    scale_mode = coalesce(p_payload->>'scale_mode', scale_mode),
    qr_payload = coalesce(p_payload->>'qr_payload', qr_payload),
    logo = case when p_payload ? 'logo' then nullif(p_payload->>'logo', '') else logo end,
    loyalty_earn_per = case when v_earn >= 0 then v_earn else loyalty_earn_per end,
    loyalty_point_value = case when v_val >= 0 then v_val else loyalty_point_value end
  where id = v_store;
  if v_earn >= 0 or v_val >= 0 then
    select loyalty_earn_per, loyalty_point_value into v_earn2, v_val2 from public.stores where id = v_store;
    insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
    values (v_store, v_user, coalesce(p_payload->>'user_name',''), 'loyalty',
            'تعديل إعدادات النقاط — نقطة لكل ' || coalesce(v_earn2,0) || ' قرش · قيمة النقطة ' || coalesce(v_val2,0) || ' قرش',
            'store:' || v_store);
  end if;
  return jsonb_build_object('ok', true);
end $function$


CREATE OR REPLACE FUNCTION public.pos_supplier_detail(p_token uuid, p_supplier uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'purchase_manage');
  if not exists (select 1 from public.suppliers where id = p_supplier and store_id = v_s) then
    raise exception 'المورد مش موجود في المحل ده' using errcode = '22023';
  end if;
  return jsonb_build_object(
    'supplier', (select to_jsonb(s) from public.suppliers s where s.id = p_supplier),
    'balance', public.supplier_balance(v_s, p_supplier),
    'orders', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'po_no', o.po_no, 'status', o.status,
                       'expected_total', o.expected_total, 'created_at', o.created_at, 'received_at', o.received_at)
                       order by o.created_at desc)
                 from public.purchase_orders o where o.supplier_id = p_supplier), '[]'::jsonb),
    'receipts', coalesce((select jsonb_agg(jsonb_build_object('id', r.id, 'receipt_no', r.receipt_no,
                        'total_cost', r.total_cost, 'received_at', r.received_at, 'received_by_name', r.received_by_name)
                        order by r.received_at desc)
                  from public.goods_receipts r where r.supplier_id = p_supplier), '[]'::jsonb),
    'invoices', coalesce((select jsonb_agg(jsonb_build_object('id', i.id, 'invoice_no', i.invoice_no, 'issued_at', i.issued_at,
                        'total', i.total, 'paid', public.supplier_invoice_paid(i.id))
                        order by i.issued_at desc)
                  from public.supplier_invoices i where i.supplier_id = p_supplier), '[]'::jsonb),
    'payments', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'amount', p.amount, 'method', p.method,
                        'paid_at', p.paid_at, 'invoice_id', p.invoice_id, 'notes', p.notes)
                        order by p.paid_at desc)
                  from public.supplier_payments p where p.supplier_id = p_supplier), '[]'::jsonb));
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_supplier_invoice_save(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_id uuid; v_sup uuid; v_total bigint;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'purchase_manage');
  v_sup := nullif(p_payload->>'supplier_id','')::uuid;
  v_total := coalesce((p_payload->>'total')::bigint, 0);
  if v_sup is null or not exists (select 1 from public.suppliers where id = v_sup and store_id = v_s) then
    raise exception 'اختار مورد صحيح' using errcode = '22023';
  end if;
  if v_total <= 0 then
    raise exception 'إجمالي الفاتورة لازم يكون أكبر من صفر' using errcode = '22023';
  end if;
  insert into public.supplier_invoices (store_id, supplier_id, receipt_id, invoice_no, issued_at, total, notes)
  values (v_s, v_sup, nullif(p_payload->>'receipt_id','')::uuid, nullif(p_payload->>'invoice_no',''),
          coalesce((p_payload->>'issued_at')::date, current_date), v_total, nullif(p_payload->>'notes',''))
  returning id into v_id;

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'supplier_invoice',
          'فاتورة مورد ' || v_total::text || ' قرش', 'sinv:' || v_id::text);

  return jsonb_build_object('id', v_id, 'balance', public.supplier_balance(v_s, v_sup));
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_supplier_payment_save(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_id uuid; v_sup uuid; v_amt bigint;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'pay_supplier');
  v_sup := nullif(p_payload->>'supplier_id','')::uuid;
  v_amt := coalesce((p_payload->>'amount')::bigint, 0);
  if v_sup is null or not exists (select 1 from public.suppliers where id = v_sup and store_id = v_s) then
    raise exception 'اختار مورد صحيح' using errcode = '22023';
  end if;
  if v_amt <= 0 then
    raise exception 'مبلغ الدفعة لازم يكون أكبر من صفر' using errcode = '22023';
  end if;
  insert into public.supplier_payments (store_id, supplier_id, invoice_id, amount, method, paid_at, notes,
                                        created_by, created_by_name)
  values (v_s, v_sup, nullif(p_payload->>'invoice_id','')::uuid, v_amt,
          coalesce(nullif(p_payload->>'method',''),'cash'),
          coalesce((p_payload->>'paid_at')::date, current_date), nullif(p_payload->>'notes',''),
          v_u, (select name from public.store_users where id = v_u))
  returning id into v_id;

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'supplier_payment',
          'دفعة لمورد ' || v_amt::text || ' قرش', 'spay:' || v_id::text);

  return jsonb_build_object('id', v_id, 'balance', public.supplier_balance(v_s, v_sup));
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_supplier_save(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_id uuid; v_name text;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'purchase_manage');
  v_id := nullif(p_payload->>'id','')::uuid;
  v_name := trim(coalesce(p_payload->>'name',''));
  if v_name = '' then
    raise exception 'اسم المورد مطلوب' using errcode = '22023';
  end if;

  if v_id is null then
    insert into public.suppliers (store_id, name, phone, notes, opening_balance)
    values (v_s, v_name, nullif(p_payload->>'phone',''), nullif(p_payload->>'notes',''),
            coalesce((p_payload->>'opening_balance')::bigint, 0))
    returning id into v_id;
  else
    update public.suppliers
       set name = v_name,
           phone = nullif(p_payload->>'phone',''),
           notes = nullif(p_payload->>'notes',''),
           opening_balance = coalesce((p_payload->>'opening_balance')::bigint, opening_balance),
           active = coalesce((p_payload->>'active')::boolean, active),
           updated_at = now()
     where id = v_id and store_id = v_s;
    if not found then
      raise exception 'المورد مش موجود في المحل ده' using errcode = '22023';
    end if;
  end if;

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'supplier_save', v_name, v_id::text);

  return jsonb_build_object('id', v_id, 'name', v_name, 'balance', public.supplier_balance(v_s, v_id));
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_suppliers_list(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'purchase_manage');
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', s.id, 'name', s.name, 'phone', s.phone, 'notes', s.notes,
      'opening_balance', s.opening_balance, 'active', s.active,
      'balance', public.supplier_balance(v_s, s.id),
      'orders', (select count(*) from public.purchase_orders o where o.supplier_id = s.id),
      'invoices', (select count(*) from public.supplier_invoices i where i.supplier_id = s.id))
      order by s.name)
      from public.suppliers s where s.store_id = v_s), '[]'::jsonb);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_transfer_save(p_token uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_id uuid; v_no int; l jsonb; v_branch text;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'inventory_edit');
  v_branch := trim(coalesce(p_payload->>'to_branch',''));
  if v_branch = '' then
    raise exception 'اكتب اسم الفرع المستلم' using errcode = '22023';
  end if;
  if jsonb_array_length(coalesce(p_payload->'lines','[]'::jsonb)) = 0 then
    raise exception 'التحويل لازم يكون فيه صنف واحد على الأقل' using errcode = '22023';
  end if;
  v_no := public.next_doc_no(v_s, 'transfer');
  insert into public.stock_transfers (store_id, transfer_no, to_branch, notes, created_by_name)
  values (v_s, v_no, v_branch, nullif(p_payload->>'notes',''), (select name from public.store_users where id = v_u))
  returning id into v_id;

  insert into public.stock_transfer_lines (transfer_id, store_id, product_id, name, unit, factor, milli, unit_cost)
  select v_id, v_s, nullif(x->>'product_id','')::uuid, coalesce(x->>'name','صنف'), coalesce(x->>'unit','piece'),
         coalesce((x->>'factor')::int,1), coalesce((x->>'milli')::bigint,0), coalesce((x->>'unit_cost')::bigint,0)
    from jsonb_array_elements(p_payload->'lines') x;

  return jsonb_build_object('id', v_id, 'transfer_no', v_no, 'status', 'draft');
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_transfer_send(p_token uuid, p_transfer uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_tr record; l record; v_stock bigint; v_name text; v_total bigint := 0;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'inventory_edit');
  perform set_config('app.store_id', v_s::text, true);
  select * into v_tr from public.stock_transfers where id = p_transfer and store_id = v_s for update;
  if v_tr.id is null then
    raise exception 'التحويل مش موجود' using errcode = '22023';
  end if;
  if v_tr.status <> 'draft' then
    raise exception 'التحويل اتبعت خلاص' using errcode = '22023';
  end if;

  for l in select * from public.stock_transfer_lines where transfer_id = p_transfer loop
    select stock_milli, name into v_stock, v_name from public.products
      where id = l.product_id and store_id = v_s for update;
    if v_name is null then
      raise exception 'الصنف مش موجود: %', l.name using errcode = '22023';
    end if;
    if (l.milli * l.factor) > v_stock then
      raise exception 'الكمية أكبر من المتاح في % — المتاح %', v_name, v_stock using errcode = '22023';
    end if;
    update public.products set stock_milli = stock_milli - (l.milli * l.factor), updated_at = now()
      where id = l.product_id;
    perform public.consume_batches(v_s, l.product_id, l.milli * l.factor);
    insert into public.stock_moves (store_id, product_id, kind, qty_milli, unit_cost, reason, ref_type, ref_id,
                                    user_id, user_name)
    values (v_s, l.product_id, 'transfer_out', l.milli * l.factor, l.unit_cost,
            'تحويل لفرع ' || v_tr.to_branch, 'transfer', p_transfer::text, v_u,
            (select name from public.store_users where id = v_u));
    v_total := v_total + round(l.unit_cost::numeric * l.milli::numeric / 1000);
  end loop;

  update public.stock_transfers set status = 'sent', sent_at = now() where id = p_transfer;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id = v_u), 'transfer_send',
          'تحويل لفرع ' || v_tr.to_branch || ' — ' || v_total::text || ' قرش', 'transfer:' || v_tr.transfer_no);
  return jsonb_build_object('ok', true, 'transfer_no', v_tr.transfer_no, 'total_cost', v_total);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_transfers_list(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'inventory_edit');
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', t.id, 'transfer_no', t.transfer_no, 'to_branch', t.to_branch,
             'status', t.status, 'created_at', t.created_at, 'sent_at', t.sent_at,
             'lines', (select count(*) from public.stock_transfer_lines l where l.transfer_id = t.id))
             order by t.created_at desc)
      from public.stock_transfers t where t.store_id = v_s), '[]'::jsonb);
end;
$function$


CREATE OR REPLACE FUNCTION public.pos_user_add(p_token uuid, p_name text, p_role text, p_pin text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid; v_role_id uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'manage_users');
  perform public.seed_store_roles(v_s);
  select id into v_role_id from public.store_roles
   where store_id = v_s and key = case when p_role = 'manager' then 'manager' else 'cashier' end;
  return public.pos_user_save(p_token, jsonb_build_object('name', p_name, 'role_id', v_role_id, 'pin', p_pin));
end; $function$


CREATE OR REPLACE FUNCTION public.pos_user_add_impl(p_token uuid, p_name text, p_role text, p_pin text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select store_id into v_s from public.store_sessions
   where token = p_token and expires_at > now() and kind = 'session';
  if v_s is null then
    raise exception 'الجلسة انتهت — اعمل دخول تاني' using errcode = '28000';
  end if;
  if coalesce(trim(p_name),'') = '' or length(coalesce(p_pin,'')) < 4 then
    raise exception 'اسم المستخدم والرقم السري مطلوبين (٤ أرقام على الأقل)' using errcode = '22023';
  end if;
  if p_role not in ('manager','cashier') then
    raise exception 'الدور لازم يكون manager أو cashier' using errcode = '22023';
  end if;
  insert into public.store_users (store_id, name, role, pin_hash)
  values (v_s, p_name, p_role, crypt(p_pin, gen_salt('bf')))
  returning id into v_u;
  return jsonb_build_object('id', v_u, 'name', p_name, 'role', p_role, 'store_id', v_s);
end;
$function$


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
$function$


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
$function$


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
$function$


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
$function$


CREATE OR REPLACE FUNCTION public.pos_users_list(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s uuid; v_u uuid;
begin
  select * into v_s, v_u from public.require_perm(p_token, 'manage_users');
  perform public.seed_store_roles(v_s);
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', u.id, 'name', u.name, 'role', u.role, 'role_id', u.role_id,
             'role_name', coalesce(r.name, case when u.role = 'manager' then 'مدير' else 'كاشير' end),
             'active', u.active, 'created_at', u.created_at, 'updated_at', u.updated_at)
           order by u.active desc, u.created_at)
      from public.store_users u
      left join public.store_roles r on r.id = u.role_id
     where u.store_id = v_s), '[]'::jsonb);
end;
$function$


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
end; $function$


CREATE OR REPLACE FUNCTION public.pos_void(p_token uuid, p_payload jsonb, p_approval uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  perform public.require_perm(p_token, 'void_sale');
  return public.pos_void_impl(p_token, p_payload, p_approval);
end; $function$


CREATE OR REPLACE FUNCTION public.pos_void_impl(p_token uuid, p_payload jsonb, p_approval uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare
  v_store uuid; v_user uuid; v_role text;
  v_sale public.sales;
begin
  select store_id, user_id, role into v_store, v_user, v_role from public.require_session(p_token);
  perform public.assert_manager_approval(v_store, p_approval, nullif(p_payload->>'id','')::uuid, nullif(p_payload->>'total','')::bigint);
  perform set_config('app.store_id', v_store::text, true);

  select * into v_sale from public.sales
   where id = (p_payload->>'id')::uuid and store_id = v_store and type = 'sale' and not void;
  if not found then
    raise exception 'الفاتورة مش موجودة أو ملغاة بالفعل' using errcode = 'P0001';
  end if;

  update public.products p
     set stock_milli = p.stock_milli + (si.milli * si.factor), updated_at = now()
    from public.sale_items si
   where si.sale_id = v_sale.id and p.id = si.product_id;

  update public.sales
     set void = true, voided_at = now(), voided_by = coalesce(p_payload->>'voided_by','')
   where id = v_sale.id;

  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_store, v_user, p_payload->>'voided_by', 'void',
          'إلغاء فاتورة رقم ' || v_sale.invoice_no, 'invoice:' || v_sale.invoice_no);

  return jsonb_build_object('ok', true, 'invoice_no', v_sale.invoice_no);
end;
$function$


CREATE OR REPLACE FUNCTION public.products_category_sync()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  if NEW.category_id is not null then
    select name into NEW.category from public.categories where id = NEW.category_id and store_id = NEW.store_id;
  elsif NEW.category is not null and btrim(NEW.category) <> '' and NEW.store_id is not null then
    select id into NEW.category_id from public.categories
     where store_id = NEW.store_id and name = btrim(NEW.category) limit 1;
  end if;
  return NEW;
end $function$


CREATE OR REPLACE FUNCTION public.promo_apply(p_store uuid, p_lines jsonb, p_at timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_out jsonb := '[]'::jsonb; v_line jsonb; v_i int := 0; v_pid uuid; v_milli bigint; v_price bigint;
        v_cat text; v_gross bigint; v_best bigint; v_best_name text; v_best_id uuid; v_disc bigint; v_p record;
begin
  for v_line in select * from jsonb_array_elements(coalesce(p_lines,'[]'::jsonb)) loop
    v_pid := nullif(v_line->>'product_id','')::uuid;
    v_milli := coalesce((v_line->>'milli')::bigint, 0);
    v_price := coalesce((v_line->>'unit_price')::bigint, 0);
    select category into v_cat from public.products where id = v_pid and store_id = p_store;
    v_gross := round(v_price::numeric * v_milli / 1000);
    v_best := 0; v_best_name := null; v_best_id := null;
    if v_pid is not null and v_milli > 0 and v_price > 0 then
      for v_p in select * from public.promotions pr
        where pr.store_id = p_store and pr.active
          and pr.starts_at <= p_at and (pr.ends_at is null or pr.ends_at >= p_at)
          and ((pr.scope = 'product' and pr.product_id = v_pid)
            or (pr.scope = 'category' and pr.category is not null and pr.category = v_cat))
      loop
        v_disc := 0;
        if v_p.kind = 'percent' then
          v_disc := round(v_gross * coalesce(v_p.value_bp,0) / 10000.0);
        elsif v_p.kind = 'amount' then
          v_disc := least(coalesce(v_p.value_amount,0), v_gross);
        elsif v_p.kind = 'qty_break' and coalesce(v_p.min_qty_milli,0) > 0 and v_milli >= v_p.min_qty_milli then
          v_disc := v_gross - ( (v_milli / v_p.min_qty_milli) * coalesce(v_p.bundle_price,0)
                     + round( (v_milli % v_p.min_qty_milli) * v_price::numeric / 1000 ) );
        elsif v_p.kind = 'bxgy' and coalesce(v_p.buy_milli,0) > 0 and coalesce(v_p.free_milli,0) > 0 then
          v_disc := round( ((v_milli / (v_p.buy_milli + v_p.free_milli)) * v_p.free_milli) * v_price::numeric / 1000 );
        end if;
        if v_disc > v_best then v_best := v_disc; v_best_name := v_p.name; v_best_id := v_p.id; end if;
      end loop;
    end if;
    if v_best > v_gross then v_best := v_gross; end if;
    if v_best < 0 then v_best := 0; end if;
    v_out := v_out || jsonb_build_object('idx', v_i, 'disc', v_best, 'promo', v_best_name, 'promo_id', v_best_id);
    v_i := v_i + 1;
  end loop;
  return v_out;
end $function$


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
$function$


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
$function$


CREATE OR REPLACE FUNCTION public.sale_items_batch_sync()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_type text; v_store uuid; v_factor bigint;
begin
  select s.type, s.store_id into v_type, v_store from public.sales s where s.id = NEW.sale_id;
  v_factor := coalesce(NEW.factor, 1);
  if v_type = 'sale' then
    perform public.consume_batches(v_store, NEW.product_id, NEW.milli * v_factor);
  elsif v_type = 'return' then
    insert into public.product_batches (store_id, product_id, batch_no, qty_milli, unit_cost)
    values (v_store, NEW.product_id, 'مرتجع', NEW.milli * v_factor, coalesce(NEW.unit_price, 0));
  end if;
  return NEW;
end;
$function$


CREATE OR REPLACE FUNCTION public.sales_shift_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
begin
  if NEW.shift_id is not null and not exists (select 1 from public.shifts s where s.id = NEW.shift_id and s.store_id = NEW.store_id) then
    select s.id into NEW.shift_id from public.shifts s
     where s.store_id = NEW.store_id and s.status = 'open'
     order by s.opened_at desc limit 1;
  end if;
  return NEW;
end $function$


CREATE OR REPLACE FUNCTION public.seed_store_roles(p_store uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_mgr uuid; v_cash uuid; v_stock uuid;
begin
  insert into public.store_roles (store_id, key, name, is_system)
  values (p_store, 'manager', 'مدير', true)
  on conflict (store_id, key) do update set name = excluded.name
  returning id into v_mgr;

  insert into public.store_roles (store_id, key, name, is_system)
  values (p_store, 'cashier', 'كاشير', true)
  on conflict (store_id, key) do update set name = excluded.name
  returning id into v_cash;

  insert into public.store_roles (store_id, key, name, is_system)
  values (p_store, 'stock', 'أمين المخزن', true)
  on conflict (store_id, key) do update set name = excluded.name
  returning id into v_stock;

  insert into public.role_permissions (role_id, perm)
  select v_mgr, key from public.permissions
  on conflict do nothing;

  insert into public.role_permissions (role_id, perm)
  select v_cash, key from public.permissions
   where key in ('sell','shift_open','shift_close')
  on conflict do nothing;

  insert into public.role_permissions (role_id, perm)
  select v_stock, key from public.permissions
   where key in ('receive_stock','inventory_edit','view_cost','view_reports','purchase_manage')
  on conflict do nothing;

  -- ربط المستخدمين القدامى بالدور المناسب حسب عمود role
  update public.store_users u set role_id = v_mgr
   where u.store_id = p_store and u.role = 'manager' and u.role_id is null;
  update public.store_users u set role_id = v_cash
   where u.store_id = p_store and u.role <> 'manager' and u.role_id is null;
end;
$function$


CREATE OR REPLACE FUNCTION public.stock_move_from_sale_item()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare v_s public.sales; v_kind text; v_reason text; v_note text; v_cost bigint;
begin
  select * into v_s from public.sales where id = new.sale_id;
  if v_s.id is null then return new; end if;
  select coalesce(buy_price,0) into v_cost from public.products where id = new.product_id;
  if v_s.type = 'return' then
    v_kind := 'return'; v_reason := 'مرتجع';
    v_note := 'أصل الفاتورة #' || coalesce(v_s.ref_no::text,'') || ' (' || coalesce(v_s.ref_invoice_id::text,'') || ')';
  else
    v_kind := 'sale'; v_reason := 'بيع'; v_note := null;
  end if;
  insert into public.stock_moves (store_id, product_id, kind, qty_milli, unit_cost, reason, note, ref_type, ref_id, user_id, user_name, created_at)
  values (new.store_id, new.product_id, v_kind, new.milli, coalesce(v_cost, new.unit_price), v_reason, v_note, v_kind, v_s.id::text, v_s.cashier_id, v_s.cashier_name, coalesce(v_s.created_at, now()));
  return new;
end $function$


CREATE OR REPLACE FUNCTION public.subscription_active(p_store uuid)
 RETURNS boolean
 LANGUAGE sql
AS $function$ select subscription_ends_at > now() from stores where id = p_store; $function$


CREATE OR REPLACE FUNCTION public.supplier_balance(p_store uuid, p_supplier uuid)
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
  select coalesce((select opening_balance from public.suppliers where id = p_supplier and store_id = p_store), 0)
       + coalesce((select sum(total) from public.supplier_invoices where supplier_id = p_supplier and store_id = p_store), 0)
       - coalesce((select sum(amount) from public.supplier_payments where supplier_id = p_supplier and store_id = p_store), 0);
$function$


CREATE OR REPLACE FUNCTION public.supplier_invoice_paid(p_invoice uuid)
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$ select coalesce((select sum(amount) from public.supplier_payments where invoice_id = p_invoice), 0); $function$


CREATE TRIGGER products_category_sync BEFORE INSERT OR UPDATE ON public.products FOR EACH ROW EXECUTE FUNCTION products_category_sync();
CREATE TRIGGER sale_items_batch_sync AFTER INSERT ON public.sale_items FOR EACH ROW EXECUTE FUNCTION sale_items_batch_sync();
CREATE TRIGGER sales_shift_guard_bi BEFORE INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION sales_shift_guard();
CREATE TRIGGER trg_customers_group BEFORE INSERT OR UPDATE OF store_id ON public.customers FOR EACH ROW EXECUTE FUNCTION pos_customers_set_group();
CREATE TRIGGER trg_stock_move_sale_item AFTER INSERT ON public.sale_items FOR EACH ROW EXECUTE FUNCTION stock_move_from_sale_item();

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

grant execute on function public.admin_create_store(p_name text, p_code text, p_password text, p_type text, p_owner text, p_phone text, p_email text, p_ends_at timestamp with time zone) to anon;
grant execute on function public.admin_create_store(p_name text, p_code text, p_password text, p_type text, p_owner text, p_phone text, p_email text, p_ends_at timestamp with time zone) to authenticated;
grant execute on function public.admin_create_store(p_name text, p_code text, p_password text, p_type text, p_owner text, p_phone text, p_email text, p_ends_at timestamp with time zone) to service_role;
grant execute on function public.admin_reset_store_password(p_store uuid) to anon;
grant execute on function public.admin_reset_store_password(p_store uuid) to authenticated;
grant execute on function public.admin_reset_store_password(p_store uuid) to service_role;
grant execute on function public.admin_set_store_password(p_store uuid, p_password text) to anon;
grant execute on function public.admin_set_store_password(p_store uuid, p_password text) to authenticated;
grant execute on function public.admin_set_store_password(p_store uuid, p_password text) to service_role;

CREATE OR REPLACE FUNCTION public.audit_log_block_change()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
begin
  raise exception 'سجل التدقيق append-only — التعديل والحذف ممنوعين' using errcode = '42501';
end;
$function$;

CREATE OR REPLACE FUNCTION public.pos_audit_list(p_token uuid, p_limit int DEFAULT 300)
 RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public', 'extensions'
AS $function$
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

drop trigger if exists audit_log_append_only on public.audit_log;
create trigger audit_log_append_only before update or delete on public.audit_log
  for each row execute function public.audit_log_block_change();
revoke all on table public.audit_log from public, anon, authenticated;
grant execute on function public.pos_audit_list(uuid, int) to anon, authenticated, service_role;
revoke execute on function public.audit_log_block_change() from public, anon, authenticated;

grant execute on function public.assert_manager_approval(p_store uuid, p_approval uuid) to service_role;
grant execute on function public.assert_manager_approval(p_store uuid, p_approval uuid, p_op_id uuid, p_amount bigint) to service_role;
grant execute on function public.consume_batches(p_store uuid, p_product uuid, p_qty bigint) to service_role;
grant execute on function public.current_store_id() to anon;
grant execute on function public.current_store_id() to authenticated;
grant execute on function public.current_store_id() to service_role;
grant execute on function public.has_perm(p_store uuid, p_user uuid, p_perm text) to service_role;
grant execute on function public.is_platform_admin() to anon;
grant execute on function public.is_platform_admin() to authenticated;
grant execute on function public.is_platform_admin() to service_role;
grant execute on function public.next_doc_no(p_store uuid, p_kind text) to service_role;
grant execute on function public.pos_after_register(p_store uuid, p_user uuid) to service_role;
grant execute on function public.pos_audit(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_audit(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_audit(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_audit_impl(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_backup_get(p_token uuid, p_id uuid) to anon;
grant execute on function public.pos_backup_get(p_token uuid, p_id uuid) to authenticated;
grant execute on function public.pos_backup_get(p_token uuid, p_id uuid) to service_role;
grant execute on function public.pos_backup_list(p_token uuid) to anon;
grant execute on function public.pos_backup_list(p_token uuid) to authenticated;
grant execute on function public.pos_backup_list(p_token uuid) to service_role;
grant execute on function public.pos_backup_restore(p_token uuid, p_id uuid, p_pin text) to anon;
grant execute on function public.pos_backup_restore(p_token uuid, p_id uuid, p_pin text) to authenticated;
grant execute on function public.pos_backup_restore(p_token uuid, p_id uuid, p_pin text) to service_role;
grant execute on function public.pos_backup_take(p_store uuid) to service_role;
grant execute on function public.pos_backup_take_all() to service_role;
grant execute on function public.pos_branch_create(p_token uuid, p_name text) to anon;
grant execute on function public.pos_branch_create(p_token uuid, p_name text) to authenticated;
grant execute on function public.pos_branch_create(p_token uuid, p_name text) to service_role;
grant execute on function public.pos_branch_switch(p_token uuid, p_store_id uuid) to anon;
grant execute on function public.pos_branch_switch(p_token uuid, p_store_id uuid) to authenticated;
grant execute on function public.pos_branch_switch(p_token uuid, p_store_id uuid) to service_role;
grant execute on function public.pos_branches(p_token uuid) to anon;
grant execute on function public.pos_branches(p_token uuid) to authenticated;
grant execute on function public.pos_branches(p_token uuid) to service_role;
grant execute on function public.pos_categories_list(p_token uuid) to anon;
grant execute on function public.pos_categories_list(p_token uuid) to authenticated;
grant execute on function public.pos_categories_list(p_token uuid) to service_role;
grant execute on function public.pos_category_delete(p_token uuid, p_id uuid) to anon;
grant execute on function public.pos_category_delete(p_token uuid, p_id uuid) to authenticated;
grant execute on function public.pos_category_delete(p_token uuid, p_id uuid) to service_role;
grant execute on function public.pos_category_save(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_category_save(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_category_save(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_consolidated(p_token uuid) to anon;
grant execute on function public.pos_consolidated(p_token uuid) to authenticated;
grant execute on function public.pos_consolidated(p_token uuid) to service_role;
grant execute on function public.pos_customer_pay_impl(p_token uuid, p_customer_id uuid, p_amount bigint, p_note text) to service_role;
grant execute on function public.pos_customer_pay_v2(p_token uuid, p_customer_id uuid, p_amount bigint, p_note text, p_method text, p_op_id text) to anon;
grant execute on function public.pos_customer_pay_v2(p_token uuid, p_customer_id uuid, p_amount bigint, p_note text, p_method text, p_op_id text) to authenticated;
grant execute on function public.pos_customer_pay_v2(p_token uuid, p_customer_id uuid, p_amount bigint, p_note text, p_method text, p_op_id text) to service_role;
grant execute on function public.pos_customer_save_impl(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_customers(p_token uuid) to anon;
grant execute on function public.pos_customers(p_token uuid) to authenticated;
grant execute on function public.pos_customers(p_token uuid) to service_role;
grant execute on function public.pos_customers_set_group() to service_role;
grant execute on function public.pos_delete_sale(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_delete_sale(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_delete_sale(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_delete_sale_impl(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_device_register(p_token uuid, p_device_id text) to anon;
grant execute on function public.pos_device_register(p_token uuid, p_device_id text) to authenticated;
grant execute on function public.pos_device_register(p_token uuid, p_device_id text) to service_role;
grant execute on function public.pos_exchange(p_token uuid, p_payload jsonb, p_approval uuid) to anon;
grant execute on function public.pos_exchange(p_token uuid, p_payload jsonb, p_approval uuid) to authenticated;
grant execute on function public.pos_exchange(p_token uuid, p_payload jsonb, p_approval uuid) to service_role;
grant execute on function public.pos_exchange_impl(p_token uuid, p_payload jsonb, p_approval uuid) to service_role;
grant execute on function public.pos_exchange_v2(p_token uuid, p_payload jsonb, p_approval uuid) to anon;
grant execute on function public.pos_exchange_v2(p_token uuid, p_payload jsonb, p_approval uuid) to authenticated;
grant execute on function public.pos_exchange_v2(p_token uuid, p_payload jsonb, p_approval uuid) to service_role;
grant execute on function public.pos_invoice_block(p_token uuid, p_register_id text, p_device_id text, p_force boolean) to anon;
grant execute on function public.pos_invoice_block(p_token uuid, p_register_id text, p_device_id text, p_force boolean) to authenticated;
grant execute on function public.pos_invoice_block(p_token uuid, p_register_id text, p_device_id text, p_force boolean) to service_role;
grant execute on function public.pos_me_perms(p_token uuid) to anon;
grant execute on function public.pos_me_perms(p_token uuid) to authenticated;
grant execute on function public.pos_me_perms(p_token uuid) to service_role;
grant execute on function public.pos_moves_list(p_token uuid, p_from date, p_to date) to anon;
grant execute on function public.pos_moves_list(p_token uuid, p_from date, p_to date) to authenticated;
grant execute on function public.pos_moves_list(p_token uuid, p_from date, p_to date) to service_role;
grant execute on function public.pos_perms_list(p_token uuid) to anon;
grant execute on function public.pos_perms_list(p_token uuid) to authenticated;
grant execute on function public.pos_perms_list(p_token uuid) to service_role;
grant execute on function public.pos_ping() to anon;
grant execute on function public.pos_ping() to authenticated;
grant execute on function public.pos_ping() to service_role;
grant execute on function public.pos_po_detail(p_token uuid, p_po uuid) to anon;
grant execute on function public.pos_po_detail(p_token uuid, p_po uuid) to authenticated;
grant execute on function public.pos_po_detail(p_token uuid, p_po uuid) to service_role;
grant execute on function public.pos_po_list(p_token uuid, p_status text) to anon;
grant execute on function public.pos_po_list(p_token uuid, p_status text) to authenticated;
grant execute on function public.pos_po_list(p_token uuid, p_status text) to service_role;
grant execute on function public.pos_po_save(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_po_save(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_po_save(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_printer_get(p_token uuid) to anon;
grant execute on function public.pos_printer_get(p_token uuid) to authenticated;
grant execute on function public.pos_printer_get(p_token uuid) to service_role;
grant execute on function public.pos_printer_save(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_printer_save(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_printer_save(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_product_upsert(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_product_upsert(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_product_upsert(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_product_upsert_impl(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_products(p_token uuid) to anon;
grant execute on function public.pos_products(p_token uuid) to authenticated;
grant execute on function public.pos_products(p_token uuid) to service_role;
grant execute on function public.pos_promo_delete(p_token uuid, p_id uuid) to anon;
grant execute on function public.pos_promo_delete(p_token uuid, p_id uuid) to authenticated;
grant execute on function public.pos_promo_delete(p_token uuid, p_id uuid) to service_role;
grant execute on function public.pos_promo_list(p_token uuid) to anon;
grant execute on function public.pos_promo_list(p_token uuid) to authenticated;
grant execute on function public.pos_promo_list(p_token uuid) to service_role;
grant execute on function public.pos_promo_save(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_promo_save(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_promo_save(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_receive(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_receive(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_receive(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_receive_v2(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_receive_v2(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_receive_v2(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_register_claim(p_token uuid, p_register_id text, p_device_id text, p_instance_id text) to anon;
grant execute on function public.pos_register_claim(p_token uuid, p_register_id text, p_device_id text, p_instance_id text) to authenticated;
grant execute on function public.pos_register_claim(p_token uuid, p_register_id text, p_device_id text, p_instance_id text) to service_role;
grant execute on function public.pos_register_rename(p_token uuid, p_register_id uuid, p_name text) to anon;
grant execute on function public.pos_register_rename(p_token uuid, p_register_id uuid, p_name text) to authenticated;
grant execute on function public.pos_register_rename(p_token uuid, p_register_id uuid, p_name text) to service_role;
grant execute on function public.pos_register_store(p_code text, p_password text, p_name text, p_manager_name text, p_pin text, p_phone text, p_address text, p_tax text, p_register_id text, p_vat_bp integer, p_vat_mode text, p_activation text) to anon;
grant execute on function public.pos_register_store(p_code text, p_password text, p_name text, p_manager_name text, p_pin text, p_phone text, p_address text, p_tax text, p_register_id text, p_vat_bp integer, p_vat_mode text, p_activation text) to authenticated;
grant execute on function public.pos_register_store(p_code text, p_password text, p_name text, p_manager_name text, p_pin text, p_phone text, p_address text, p_tax text, p_register_id text, p_vat_bp integer, p_vat_mode text, p_activation text) to service_role;
grant execute on function public.pos_registers_list(p_token uuid) to anon;
grant execute on function public.pos_registers_list(p_token uuid) to authenticated;
grant execute on function public.pos_registers_list(p_token uuid) to service_role;
grant execute on function public.pos_report_day(p_token uuid, p_from timestamp with time zone, p_to timestamp with time zone) to anon;
grant execute on function public.pos_report_day(p_token uuid, p_from timestamp with time zone, p_to timestamp with time zone) to authenticated;
grant execute on function public.pos_report_day(p_token uuid, p_from timestamp with time zone, p_to timestamp with time zone) to service_role;
grant execute on function public.pos_report_expiry(p_token uuid, p_days integer) to anon;
grant execute on function public.pos_report_expiry(p_token uuid, p_days integer) to authenticated;
grant execute on function public.pos_report_expiry(p_token uuid, p_days integer) to service_role;
grant execute on function public.pos_report_purchases(p_token uuid, p_from date, p_to date) to anon;
grant execute on function public.pos_report_purchases(p_token uuid, p_from date, p_to date) to authenticated;
grant execute on function public.pos_report_purchases(p_token uuid, p_from date, p_to date) to service_role;
grant execute on function public.pos_report_supplier_balances(p_token uuid) to anon;
grant execute on function public.pos_report_supplier_balances(p_token uuid) to authenticated;
grant execute on function public.pos_report_supplier_balances(p_token uuid) to service_role;
grant execute on function public.pos_restore_sale(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_restore_sale(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_restore_sale(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_restore_sale_impl(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_return(p_token uuid, p_payload jsonb, p_approval uuid) to anon;
grant execute on function public.pos_return(p_token uuid, p_payload jsonb, p_approval uuid) to authenticated;
grant execute on function public.pos_return(p_token uuid, p_payload jsonb, p_approval uuid) to service_role;
grant execute on function public.pos_return_impl(p_token uuid, p_payload jsonb, p_approval uuid) to service_role;
grant execute on function public.pos_role_delete(p_token uuid, p_role_id uuid) to anon;
grant execute on function public.pos_role_delete(p_token uuid, p_role_id uuid) to authenticated;
grant execute on function public.pos_role_delete(p_token uuid, p_role_id uuid) to service_role;
grant execute on function public.pos_role_save(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_role_save(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_role_save(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_roles_list(p_token uuid) to anon;
grant execute on function public.pos_roles_list(p_token uuid) to authenticated;
grant execute on function public.pos_roles_list(p_token uuid) to service_role;
grant execute on function public.pos_sale(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_sale(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_sale(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_sale_by_no(p_token uuid, p_invoice_no integer) to anon;
grant execute on function public.pos_sale_by_no(p_token uuid, p_invoice_no integer) to authenticated;
grant execute on function public.pos_sale_by_no(p_token uuid, p_invoice_no integer) to service_role;
grant execute on function public.pos_sale_impl(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_shift_close(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_shift_close(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_shift_close(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_shift_close_impl(p_token text, p_payload jsonb) to service_role;
grant execute on function public.pos_shift_close_impl(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_shift_open(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_shift_open(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_shift_open(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_shift_open_impl(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_stock_batches(p_token uuid, p_product uuid) to anon;
grant execute on function public.pos_stock_batches(p_token uuid, p_product uuid) to authenticated;
grant execute on function public.pos_stock_batches(p_token uuid, p_product uuid) to service_role;
grant execute on function public.pos_stock_move(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_stock_move(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_stock_move(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_store_get(p_token uuid) to anon;
grant execute on function public.pos_store_get(p_token uuid) to authenticated;
grant execute on function public.pos_store_get(p_token uuid) to service_role;
grant execute on function public.pos_store_login(p_code text, p_password text) to anon;
grant execute on function public.pos_store_login(p_code text, p_password text) to authenticated;
grant execute on function public.pos_store_login(p_code text, p_password text) to service_role;
grant execute on function public.pos_store_recover(p_code text, p_recovery text, p_new_password text) to anon;
grant execute on function public.pos_store_recover(p_code text, p_recovery text, p_new_password text) to authenticated;
grant execute on function public.pos_store_recover(p_code text, p_recovery text, p_new_password text) to service_role;
grant execute on function public.pos_store_update(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_store_update(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_store_update(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_store_update_impl(p_token text, p_payload jsonb) to service_role;
grant execute on function public.pos_store_update_impl(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_supplier_detail(p_token uuid, p_supplier uuid) to anon;
grant execute on function public.pos_supplier_detail(p_token uuid, p_supplier uuid) to authenticated;
grant execute on function public.pos_supplier_detail(p_token uuid, p_supplier uuid) to service_role;
grant execute on function public.pos_supplier_invoice_save(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_supplier_invoice_save(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_supplier_invoice_save(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_supplier_payment_save(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_supplier_payment_save(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_supplier_payment_save(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_supplier_save(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_supplier_save(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_supplier_save(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_suppliers_list(p_token uuid) to anon;
grant execute on function public.pos_suppliers_list(p_token uuid) to authenticated;
grant execute on function public.pos_suppliers_list(p_token uuid) to service_role;
grant execute on function public.pos_transfer_save(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_transfer_save(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_transfer_save(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_transfer_send(p_token uuid, p_transfer uuid) to anon;
grant execute on function public.pos_transfer_send(p_token uuid, p_transfer uuid) to authenticated;
grant execute on function public.pos_transfer_send(p_token uuid, p_transfer uuid) to service_role;
grant execute on function public.pos_transfers_list(p_token uuid) to anon;
grant execute on function public.pos_transfers_list(p_token uuid) to authenticated;
grant execute on function public.pos_transfers_list(p_token uuid) to service_role;
grant execute on function public.pos_user_add(p_token uuid, p_name text, p_role text, p_pin text) to anon;
grant execute on function public.pos_user_add(p_token uuid, p_name text, p_role text, p_pin text) to authenticated;
grant execute on function public.pos_user_add(p_token uuid, p_name text, p_role text, p_pin text) to service_role;
grant execute on function public.pos_user_add_impl(p_token uuid, p_name text, p_role text, p_pin text) to service_role;
grant execute on function public.pos_user_login(p_token uuid, p_user_id uuid, p_pin text) to anon;
grant execute on function public.pos_user_login(p_token uuid, p_user_id uuid, p_pin text) to authenticated;
grant execute on function public.pos_user_login(p_token uuid, p_user_id uuid, p_pin text) to service_role;
grant execute on function public.pos_user_reset_pin(p_token uuid, p_user_id uuid, p_pin text) to anon;
grant execute on function public.pos_user_reset_pin(p_token uuid, p_user_id uuid, p_pin text) to authenticated;
grant execute on function public.pos_user_reset_pin(p_token uuid, p_user_id uuid, p_pin text) to service_role;
grant execute on function public.pos_user_save(p_token uuid, p_payload jsonb) to anon;
grant execute on function public.pos_user_save(p_token uuid, p_payload jsonb) to authenticated;
grant execute on function public.pos_user_save(p_token uuid, p_payload jsonb) to service_role;
grant execute on function public.pos_user_set_active(p_token uuid, p_user_id uuid, p_active boolean) to anon;
grant execute on function public.pos_user_set_active(p_token uuid, p_user_id uuid, p_active boolean) to authenticated;
grant execute on function public.pos_user_set_active(p_token uuid, p_user_id uuid, p_active boolean) to service_role;
grant execute on function public.pos_users_list(p_token uuid) to anon;
grant execute on function public.pos_users_list(p_token uuid) to authenticated;
grant execute on function public.pos_users_list(p_token uuid) to service_role;
grant execute on function public.pos_verify_manager(p_token uuid, p_pin text, p_ops jsonb) to anon;
grant execute on function public.pos_verify_manager(p_token uuid, p_pin text, p_ops jsonb) to authenticated;
grant execute on function public.pos_verify_manager(p_token uuid, p_pin text, p_ops jsonb) to service_role;
grant execute on function public.pos_void(p_token uuid, p_payload jsonb, p_approval uuid) to anon;
grant execute on function public.pos_void(p_token uuid, p_payload jsonb, p_approval uuid) to authenticated;
grant execute on function public.pos_void(p_token uuid, p_payload jsonb, p_approval uuid) to service_role;
grant execute on function public.pos_void_impl(p_token uuid, p_payload jsonb, p_approval uuid) to service_role;
grant execute on function public.products_category_sync() to service_role;
grant execute on function public.promo_apply(p_store uuid, p_lines jsonb, p_at timestamp with time zone) to service_role;
grant execute on function public.require_perm(p_token uuid, p_perm text) to service_role;
grant execute on function public.require_session(p_token uuid) to service_role;
grant execute on function public.sale_items_batch_sync() to service_role;
grant execute on function public.sales_shift_guard() to service_role;
grant execute on function public.seed_store_roles(p_store uuid) to service_role;
grant execute on function public.stock_move_from_sale_item() to service_role;
grant execute on function public.subscription_active(p_store uuid) to service_role;
grant execute on function public.supplier_balance(p_store uuid, p_supplier uuid) to service_role;
grant execute on function public.supplier_invoice_paid(p_invoice uuid) to service_role;

-- ===== 2026-12-20 cash moves + customer statement (see db/2026-12-20-cash-moves-statement.sql) =====
-- ===== مصروفات الصندوق + كشف حساب عميل — 2026-12-20 =====
-- حركات صندوق (مصروف/سحب/تغذية) بالقرش، مربوطة بالوردية،
-- وبتأثر في النقدية المتوقعة. الإدخال من أي مستخدم داخل (العميل
-- بيفرض رقم سر المدير على المصروف والسحب)، والحذف للمدير بس.
-- كشف الحساب: قراءة سجل العميل من السيرفر.
-- آمن يتنفذ أكتر من مرة.

create table if not exists public.cash_moves (
  id uuid not null default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete cascade,
  shift_id uuid,
  kind text not null check (kind in ('expense','withdraw','deposit')),
  category text,
  amount bigint not null check (amount > 0),
  note text,
  receipt_img text,
  user_name text,
  approved_by text,
  status text not null default 'approved',
  created_at timestamp with time zone not null default now(),
  primary key (id)
);
create index if not exists cash_moves_store_idx on public.cash_moves (store_id, created_at desc);
create index if not exists cash_moves_shift_idx on public.cash_moves (shift_id);
alter table public.cash_moves enable row level security;
drop policy if exists cash_moves_no_anon on public.cash_moves;
create policy cash_moves_no_anon on public.cash_moves for all to anon using (false) with check (false);
revoke all on table public.cash_moves from public, anon, authenticated;
grant all on table public.cash_moves to service_role;

create or replace function public.pos_cash_move(p_token uuid, p_payload jsonb)
 returns jsonb language plpgsql security definer set search_path to 'public','extensions'
as $function$
declare v_s uuid; v_u uuid; v_id uuid; v_kind text; v_amt bigint; v_shift uuid;
begin
  select store_id, user_id into v_s, v_u from public.require_session(p_token);
  perform set_config('app.store_id', v_s::text, true);
  v_id := coalesce((p_payload->>'id')::uuid, gen_random_uuid());
  v_kind := p_payload->>'kind';
  v_amt := coalesce((p_payload->>'amount')::bigint, 0);
  v_shift := nullif(p_payload->>'shift_id','')::uuid;
  if v_kind not in ('expense','withdraw','deposit') then
    raise exception 'نوع حركة الصندوق غير صحيح' using errcode='22023';
  end if;
  if v_amt <= 0 then raise exception 'المبلغ لازم يكون أكبر من صفر' using errcode='22023'; end if;
  if v_shift is not null and not exists (select 1 from public.shifts where id=v_shift and store_id=v_s) then
    raise exception 'الوردية مش موجودة في المحل ده' using errcode='22023';
  end if;
  if length(coalesce(p_payload->>'receipt_img','')) > 400000 then
    raise exception 'صورة الإيصال كبيرة زيادة' using errcode='22023';
  end if;
  insert into public.cash_moves(id, store_id, shift_id, kind, category, amount, note, receipt_img, user_name, approved_by, status, created_at)
  values (v_id, v_s, v_shift, v_kind, nullif(p_payload->>'category',''), v_amt,
          nullif(p_payload->>'note',''), nullif(p_payload->>'receipt_img',''),
          coalesce(p_payload->>'user_name',''), coalesce(p_payload->>'approved_by',''), 'approved',
          coalesce((p_payload->>'created_at')::timestamptz, now()))
  on conflict (id) do update set kind=excluded.kind, category=excluded.category,
    amount=excluded.amount, note=excluded.note, receipt_img=excluded.receipt_img,
    approved_by=excluded.approved_by
  where public.cash_moves.store_id = v_s;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, coalesce(p_payload->>'user_name',''), 'cash_move',
          v_kind || ' ' || round(v_amt::numeric/100,2)::text || ' ج', 'cash:' || v_id);
  return jsonb_build_object('ok', true, 'id', v_id);
end;
$function$;

create or replace function public.pos_cash_moves(p_token uuid)
 returns jsonb language plpgsql security definer set search_path to 'public','extensions'
as $function$
declare v_s uuid; r jsonb;
begin
  select store_id into v_s from public.require_session(p_token);
  perform set_config('app.store_id', v_s::text, true);
  select coalesce(jsonb_agg(to_jsonb(m) order by m.created_at desc), '[]'::jsonb) into r
  from (select * from public.cash_moves where store_id=v_s order by created_at desc limit 500) m;
  return r;
end;
$function$;

create or replace function public.pos_cash_move_delete(p_token uuid, p_id uuid)
 returns jsonb language plpgsql security definer set search_path to 'public','extensions'
as $function$
declare v_s uuid; v_u uuid;
begin
  select store_id, user_id into v_s, v_u from public.require_session(p_token);
  perform set_config('app.store_id', v_s::text, true);
  if not exists (select 1 from public.store_users where id=v_u and store_id=v_s and active and role='manager') then
    raise exception 'حذف حركة الصندوق للمدير بس' using errcode='42501';
  end if;
  delete from public.cash_moves where id=p_id and store_id=v_s;
  insert into public.audit_log(store_id, user_id, user_name, action, details, ref)
  values (v_s, v_u, (select name from public.store_users where id=v_u), 'cash_move_delete', 'حذف حركة صندوق', 'cash:' || p_id);
  return jsonb_build_object('ok', true, 'id', p_id, 'deleted', true);
end;
$function$;

create or replace function public.pos_customer_ledger(p_token uuid, p_customer_id uuid)
 returns jsonb language plpgsql security definer set search_path to 'public','extensions'
as $function$
declare v_s uuid; r jsonb;
begin
  select store_id into v_s from public.require_session(p_token);
  perform set_config('app.store_id', v_s::text, true);
  if not exists (select 1 from public.customers where id=p_customer_id
                 and branch_group_id = (select coalesce(branch_group_id,id) from public.stores where id=v_s)) then
    raise exception 'العميل مش موجود' using errcode='22023';
  end if;
  select coalesce(jsonb_agg(to_jsonb(l) order by l.created_at), '[]'::jsonb) into r
  from public.customer_ledger l
  where l.customer_id = p_customer_id
    and l.store_id in (select id from public.stores
                       where coalesce(branch_group_id,id) = (select coalesce(branch_group_id,id) from public.stores where id=v_s));
  return r;
end;
$function$;

revoke all on function public.pos_cash_move(uuid,jsonb) from public;
revoke all on function public.pos_cash_moves(uuid) from public;
revoke all on function public.pos_cash_move_delete(uuid,uuid) from public;
revoke all on function public.pos_customer_ledger(uuid,uuid) from public;
grant execute on function public.pos_cash_move(uuid,jsonb) to anon, authenticated, service_role;
grant execute on function public.pos_cash_moves(uuid) to anon, authenticated, service_role;
grant execute on function public.pos_cash_move_delete(uuid,uuid) to anon, authenticated, service_role;
grant execute on function public.pos_customer_ledger(uuid,uuid) to anon, authenticated, service_role;
