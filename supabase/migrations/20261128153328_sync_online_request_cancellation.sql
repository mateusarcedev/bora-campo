-- Keep the customer-facing request status consistent with the existing calendar cancellation.
create function bc_public_private.sync_request_cancellation() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if old.status<>'cancelled' and new.status='cancelled' then
 update public.arena_requests set status='cancelled',calendar_id=null,resolved_at=now() where calendar_id=new.id and status='confirmed';
 end if;
 return new;
end $$;
revoke all on function bc_public_private.sync_request_cancellation() from public,anon,authenticated;
create trigger sync_online_request_cancellation after update of status on public.calendar_entries for each row execute function bc_public_private.sync_request_cancellation();
