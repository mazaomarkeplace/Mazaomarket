create table if not exists public.staff_task_completions (
  id bigint generated always as identity primary key,
  staff_member_id bigint not null,
  staff_name text not null,
  employee_code text not null,
  task_type text not null check (task_type in (
    'listing_review', 'buyer_request_review', 'certificate_review',
    'marketplace_order', 'marketplace_delivery', 'marketplace_payout',
    'marketplace_dispute', 'buyer_refund', 'support_thread',
    'website_account', 'translation_pair', 'homepage_setting',
    'account_setting', 'subscription_payment'
  )),
  task_id text not null,
  action text not null,
  completed_at timestamptz not null default now()
);

create index if not exists staff_task_completions_staff_completed_idx
  on public.staff_task_completions (staff_member_id, completed_at desc);

alter table public.staff_task_completions enable row level security;
revoke all on public.staff_task_completions from anon, authenticated;
grant all on public.staff_task_completions to service_role;
grant usage, select on sequence public.staff_task_completions_id_seq to service_role;
