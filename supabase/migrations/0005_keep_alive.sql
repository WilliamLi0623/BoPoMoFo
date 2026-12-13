-- Free-plan Supabase projects are paused after a week of low database
-- activity. The scheduled keep-alive workflow calls this function with the
-- publishable key so the project keeps receiving real database requests.
-- It reads no table and returns only the server time.
create or replace function public.keep_alive()
returns timestamptz
language sql
stable
set search_path = ''
as $$
  select now();
$$;

revoke all on function public.keep_alive() from public;
grant execute on function public.keep_alive() to anon, authenticated;
