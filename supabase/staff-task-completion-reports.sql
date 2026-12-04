create or replace function public.admin_staff_completion_counts()
returns table (
  staff_member_id bigint,
  task_type text,
  today_count bigint,
  month_count bigint,
  year_count bigint
)
language sql
stable
security definer
set search_path = ''
as $admin_staff_completion_counts$
  with boundaries as (
    select
      date_trunc('day', now() at time zone 'Africa/Dar_es_Salaam')
        at time zone 'Africa/Dar_es_Salaam' as today_start,
      date_trunc('month', now() at time zone 'Africa/Dar_es_Salaam')
        at time zone 'Africa/Dar_es_Salaam' as month_start,
      date_trunc('year', now() at time zone 'Africa/Dar_es_Salaam')
        at time zone 'Africa/Dar_es_Salaam' as year_start
  )
  select
    completions.staff_member_id,
    completions.task_type,
    count(*) filter (where completions.completed_at >= boundaries.today_start),
    count(*) filter (where completions.completed_at >= boundaries.month_start),
    count(*) filter (where completions.completed_at >= boundaries.year_start)
  from public.staff_task_completions as completions
  cross join boundaries
  where completions.completed_at >= boundaries.year_start
  group by completions.staff_member_id, completions.task_type;
$admin_staff_completion_counts$;

create or replace function public.admin_staff_completion_history(
  p_staff_member_id bigint,
  p_period text,
  p_before_id bigint default null
)
returns table (
  id bigint,
  task_type text,
  task_id text,
  action text,
  completed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $admin_staff_completion_history$
declare
  period_start timestamptz;
begin
  if p_staff_member_id is null or p_staff_member_id < 1 then
    raise exception 'Choose a valid staff member.' using errcode = '22023';
  end if;

  case p_period
    when 'today' then
      period_start := date_trunc('day', now() at time zone 'Africa/Dar_es_Salaam')
        at time zone 'Africa/Dar_es_Salaam';
    when 'month' then
      period_start := date_trunc('month', now() at time zone 'Africa/Dar_es_Salaam')
        at time zone 'Africa/Dar_es_Salaam';
    when 'year' then
      period_start := date_trunc('year', now() at time zone 'Africa/Dar_es_Salaam')
        at time zone 'Africa/Dar_es_Salaam';
    else
      raise exception 'Choose a valid completion history period.' using errcode = '22023';
  end case;

  return query
  select
    completions.id,
    completions.task_type,
    completions.task_id,
    completions.action,
    completions.completed_at
  from public.staff_task_completions as completions
  where completions.staff_member_id = p_staff_member_id
    and completions.completed_at >= period_start
    and (p_before_id is null or completions.id < p_before_id)
  order by completions.id desc
  limit 51;
end;
$admin_staff_completion_history$;

revoke all on function public.admin_staff_completion_counts()
  from public, anon, authenticated;
revoke all on function public.admin_staff_completion_history(bigint, text, bigint)
  from public, anon, authenticated;
grant execute on function public.admin_staff_completion_counts(),
  public.admin_staff_completion_history(bigint, text, bigint)
  to service_role;

notify pgrst, 'reload schema';
