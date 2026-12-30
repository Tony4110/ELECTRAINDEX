-- ELECTRA INDEX — FIX_MCP_TOOLS_TIMEOUT (28 Dec 2026)
--  The daily robot "electra-mcp-tools" failed 7 days out of 7 ("canceling statement due to statement timeout"):
--  with 42,000 online MCP servers, saving every tool in one single statement became too long.
--  Fix: the same work in slices of 2,500 servers, every 10 minutes, with a cursor (a full round in about 3 hours,
--  so every tool list is still refreshed several times a day). Nothing else changes.
-- Paste everything in Supabase > SQL Editor > Run. Re-runnable.

create table if not exists mcp_tools_cursor (id int primary key default 1 check (id = 1), last_entity uuid, updated_at timestamptz default now());
alter table mcp_tools_cursor enable row level security;
insert into mcp_tools_cursor (id, last_entity) values (1, null) on conflict (id) do nothing;

create or replace function refresh_mcp_tools(p_servers int default 2500) returns int
language plpgsql security definer set search_path = public as $$
declare n int; v_from uuid; v_last uuid; v_count int;
begin
  select last_entity into v_from from mcp_tools_cursor where id = 1;

  create temp table if not exists _mcp_slice (entity_id uuid primary key) on commit drop;
  truncate _mcp_slice;
  insert into _mcp_slice
  select l.entity_id from mcp_live_status l
   where l.status = 'online' and jsonb_typeof(l.tools) = 'array'
     and (v_from is null or l.entity_id > v_from)
   order by l.entity_id limit p_servers;
  get diagnostics v_count = row_count;
  select entity_id into v_last from _mcp_slice order by entity_id desc limit 1;   -- max() does not exist for uuid

  insert into mcp_tools(entity_id, name, description)
  select distinct on (l.entity_id, left(t->>'name', 200))
         l.entity_id, left(t->>'name', 200), left(t->>'description', 1000)
    from mcp_live_status l
    join _mcp_slice s on s.entity_id = l.entity_id
    cross join lateral jsonb_array_elements(l.tools) t
   where coalesce(t->>'name', '') <> ''
   order by l.entity_id, left(t->>'name', 200)
  on conflict (entity_id, name) do update
     set description = coalesce(excluded.description, mcp_tools.description), last_seen_at = now()
   where mcp_tools.description is distinct from coalesce(excluded.description, mcp_tools.description)
      or mcp_tools.last_seen_at < now() - interval '6 hours';
  get diagnostics n = row_count;

  -- next slice starts after this one; at the end of the list, start again from the beginning
  update mcp_tools_cursor set last_entity = case when v_count < p_servers then null else v_last end, updated_at = now() where id = 1;
  return n;
end $$;
revoke execute on function refresh_mcp_tools(int) from public, anon, authenticated;
drop function if exists refresh_mcp_tools();

select cron.unschedule(jobid) from cron.job where jobname = 'electra-mcp-tools';
select cron.schedule('electra-mcp-tools', '3-59/10 * * * *', $job$ select refresh_mcp_tools(2500); $job$);

-- Result: one slice now (should take a few seconds), then the cursor position
select refresh_mcp_tools(2500) as tools_saved_or_refreshed, (select updated_at from mcp_tools_cursor) as cursor_moved_at;
