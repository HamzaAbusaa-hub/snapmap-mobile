-- Snapmap migration 0002: let a signed-in user delete their own account
-- (SRS 3.2.2, Delete account).
--
-- The function runs with the owner's rights (security definer) because the
-- app's users may not touch auth.users themselves. It can only delete the
-- account of the user who calls it (auth.uid()).
--
-- What happens to the data:
--   profiles, posts, post_photos, reports -> deleted (on delete cascade)
--   pois the user created                 -> kept, created_by set to null
-- The app removes the user's photo files from Storage before calling this.

create function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;
  delete from auth.users where id = auth.uid();
end;
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
