-- A shareable invitation code has no named app recipient. Never broadcast
-- its creation or secret. Notify its creator after a confirmed acceptance,
-- only if that person is still in the household.
create function public.notify_invitation_acceptance() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  if old.accepted_at is null and new.accepted_at is not null and new.accepted_by is not null then
    perform public.notify_confirmed_event(new.household_id,new.accepted_by,'invitation_accepted',
      new.id::text,array[new.created_by]);
  end if;
  return new;
end;
$$;
create trigger notify_confirmed_invitation_acceptance after update of accepted_at on public.household_invitations
  for each row execute function public.notify_invitation_acceptance();
revoke all on function public.notify_invitation_acceptance() from public,anon,authenticated,service_role;
