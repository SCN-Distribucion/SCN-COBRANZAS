-- SCN COBRANZAS V1 - Esquema inicial para revisión antes de ejecutar en producción
create extension if not exists pgcrypto;
create type public.app_role as enum ('VENDEDOR','ADMINISTRACION','SUPERVISOR','ADMIN');
create type public.settlement_status as enum ('ABIERTA','CERRADA_POR_VENDEDOR','CERRADA_POR_ADMIN','EN_ARQUEO','OBSERVADA','HABILITADA_CORRECCION','CORREGIDA','APROBADA','CERRADA_DEFINITIVA');
create type public.receipt_status as enum ('DISPONIBLE','ASIGNADO','UTILIZADO','RENDIDO','ANULADO','PERDIDO','OBSERVADO','BLOQUEADO');
create type public.payment_type as enum ('EFECTIVO','TRANSFERENCIA','DEPOSITO','MERCADO_PAGO','CHEQUE','RETENCION','GASTO_AUTORIZADO','OTRO');
create table public.profiles(id uuid primary key references auth.users(id),email text unique not null,full_name text not null,role app_role not null default 'VENDEDOR',seller_code text,active boolean not null default true,created_at timestamptz default now());
create table public.customers(id uuid primary key default gen_random_uuid(),external_code text unique not null,name text not null,business_group text,active boolean default true);
create table public.customer_locations(id uuid primary key default gen_random_uuid(),customer_id uuid not null references public.customers(id),external_pdv text not null,address_original text,address_normalized text,city text,province text,postal_code text,latitude numeric,longitude numeric,geo_validated boolean default false,assigned_seller_id uuid references public.profiles(id),active boolean default true,unique(customer_id,external_pdv));
create table public.documents(id uuid primary key default gen_random_uuid(),location_id uuid not null references public.customer_locations(id),company_code text not null default 'SCN',document_type text not null,document_number text not null,issue_date date,due_date date,original_amount numeric(16,2) not null,current_erp_balance numeric(16,2) not null,status text,unique(company_code,location_id,document_type,document_number));
create table public.portfolio_snapshots(id bigint generated always as identity primary key,document_id uuid not null references public.documents(id),cutoff_date date not null,balance numeric(16,2) not null,import_batch_id uuid,created_at timestamptz default now(),unique(document_id,cutoff_date));
create table public.receipt_books(id uuid primary key default gen_random_uuid(),book_number text,range_from bigint not null,range_to bigint not null,assigned_seller_id uuid references public.profiles(id),delivered_at date,status text,notes text);
create table public.receipts(id uuid primary key default gen_random_uuid(),book_id uuid references public.receipt_books(id),receipt_number bigint unique not null,assigned_seller_id uuid references public.profiles(id),status receipt_status not null default 'DISPONIBLE',used_at timestamptz,updated_at timestamptz default now());
create table public.settlements(id uuid primary key default gen_random_uuid(),seller_id uuid not null references public.profiles(id),period_start date not null,period_end date not null,closing_type text not null check(closing_type in ('SEMANAL','MENSUAL')),status settlement_status not null default 'ABIERTA',closed_at timestamptz,closed_by uuid references public.profiles(id),version integer not null default 1,notes text,unique(seller_id,period_start,period_end));
create table public.collections(id uuid primary key default gen_random_uuid(),client_request_id uuid unique not null,settlement_id uuid not null references public.settlements(id),seller_id uuid not null references public.profiles(id),customer_id uuid not null references public.customers(id),location_id uuid not null references public.customer_locations(id),receipt_id uuid unique not null references public.receipts(id),collected_at timestamptz not null,total numeric(16,2) not null check(total>0),status text not null default 'REGISTRADA',notes text,created_at timestamptz default now(),voided_at timestamptz,void_reason text);
create table public.collection_allocations(id uuid primary key default gen_random_uuid(),collection_id uuid not null references public.collections(id) on delete restrict,document_id uuid not null references public.documents(id),amount numeric(16,2) not null check(amount>0),unique(collection_id,document_id));
create table public.collection_payments(id uuid primary key default gen_random_uuid(),collection_id uuid not null references public.collections(id) on delete restrict,payment_type payment_type not null,amount numeric(16,2) not null check(amount>0),reference text,metadata jsonb not null default '{}');
create table public.settlement_observations(id uuid primary key default gen_random_uuid(),settlement_id uuid not null references public.settlements(id),collection_id uuid references public.collections(id),created_by uuid not null references public.profiles(id),category text not null,description text not null,observed_amount numeric(16,2),correction_scope text check(correction_scope in ('ELEMENTO','RENDICION_COMPLETA')),status text not null default 'ABIERTA',created_at timestamptz default now(),resolved_at timestamptz);
create table public.audit_log(id bigint generated always as identity primary key,table_name text not null,record_id uuid,action text not null,actor_id uuid references public.profiles(id),old_data jsonb,new_data jsonb,reason text,created_at timestamptz default now());
alter table public.profiles enable row level security;alter table public.customer_locations enable row level security;alter table public.documents enable row level security;alter table public.receipts enable row level security;alter table public.settlements enable row level security;alter table public.collections enable row level security;
create policy "profile own or admin" on public.profiles for select using(id=auth.uid() or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role in ('ADMINISTRACION','ADMIN')));
create policy "seller locations" on public.customer_locations for select using(assigned_seller_id=auth.uid() or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role in ('ADMINISTRACION','SUPERVISOR','ADMIN')));
create policy "seller documents" on public.documents for select using(exists(select 1 from public.customer_locations l where l.id=location_id and (l.assigned_seller_id=auth.uid() or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role in ('ADMINISTRACION','SUPERVISOR','ADMIN')))));
create policy "seller receipts" on public.receipts for select using(assigned_seller_id=auth.uid() or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role in ('ADMINISTRACION','ADMIN')));
create policy "seller settlements" on public.settlements for select using(seller_id=auth.uid() or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role in ('ADMINISTRACION','SUPERVISOR','ADMIN')));
create policy "seller collections" on public.collections for select using(seller_id=auth.uid() or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role in ('ADMINISTRACION','SUPERVISOR','ADMIN')));
-- La creación transaccional de cobranzas debe implementarse mediante una función SECURITY DEFINER
-- que valide: vendedor/PDV, recibo disponible, total imputado = total cobrado = medios de pago.


-- V1.2: credenciales públicas WebAuthn/Passkeys. No almacena datos biométricos.
create table if not exists public.webauthn_credentials(
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 credential_id text unique not null,
 public_key text not null,
 sign_count bigint not null default 0,
 transports text[] default '{}',
 device_name text,
 active boolean not null default true,
 created_at timestamptz default now(),
 last_used_at timestamptz,
 revoked_at timestamptz
);
alter table public.webauthn_credentials enable row level security;
-- El registro y la autenticación deben validarse por Edge Functions con desafíos de un solo uso,
-- verificación estricta de origin/rpId y actualización del contador. No insertar desde el navegador.
