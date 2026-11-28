-- Limit student updates to contact/display fields, keeping ownership and identity immutable.
revoke update on public.arena_students from authenticated;
grant update(name,guardian_name,contact_phone) on public.arena_students to authenticated;
