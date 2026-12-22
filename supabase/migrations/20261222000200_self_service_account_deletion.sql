-- ═══════════════════════════════════════════════════════════════════════════
-- SELF-SERVICE ACCOUNT DELETION (Play Store Compliance)
-- ═══════════════════════════════════════════════════════════════════════════
-- Scrubs PII and soft-deletes public.users while preserving financial/audit
-- foreign keys (ON DELETE RESTRICT). Revokes all role assignments and
-- suspends solo orphaned tenants.

create table if not exists public.account_deletion_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  tenant_id uuid,
  user_role text,
  reason text,
  status text not null default 'completed'
    check (status in ('completed', 'failed')),
  requested_at timestamptz not null default now(),
  completed_at timestamptz not null default now()
);

alter table public.account_deletion_requests enable row level security;

create or replace function public.delete_my_account(
  p_reason text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
declare
  v_user_id uuid := auth.uid();
  v_user public.users%rowtype;
  v_now timestamptz := now();
  v_is_owner boolean := false;
  v_other_active_users integer := 0;
  v_tenant_suspended boolean := false;
  v_reason text := nullif(left(btrim(coalesce(p_reason, '')), 500), '');
begin
  if v_user_id is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;

  select *
  into v_user
  from public.users
  where id = v_user_id
  for update;

  if not found or v_user.deleted_at is not null then
    return jsonb_build_object(
      'deleted', true,
      'already_deleted', true,
      'user_id', v_user_id
    );
  end if;

  v_is_owner := lower(coalesce(v_user.role, '')) = 'owner'
    or exists (
      select 1
      from public.user_role_assignments ura
      join public.roles r on r.id = ura.role_id
      where ura.user_id = v_user_id
        and ura.revoked_at is null
        and lower(r.code) = 'owner'
    );

  if v_user.tenant_id is not null then
    select count(*)
    into v_other_active_users
    from public.users
    where tenant_id = v_user.tenant_id
      and id <> v_user_id
      and is_active = true
      and deleted_at is null;
  end if;

  if v_is_owner and v_user.tenant_id is not null and v_other_active_users > 0 then
    raise exception using
      errcode = '42501',
      message = 'Shop owner account delete karne se pehle doosre active staff accounts deactivate karein ya ownership transfer karein.';
  end if;

  -- Revoke tenant and branch role assignments plus permission overrides.
  update public.user_role_assignments
  set revoked_at = v_now
  where user_id = v_user_id
    and revoked_at is null;

  update public.user_branch_role_assignments
  set revoked_at = v_now
  where user_id = v_user_id
    and revoked_at is null;

  delete from public.user_branch_permission_overrides
  where user_id = v_user_id;

  -- Scrub personal identifiable information and mark account deleted.
  update public.users
  set is_active = false,
      deleted_at = v_now,
      full_name = 'Deleted User',
      email = 'deleted+' || v_user_id::text || '@deleted.local',
      phone = null,
      approval_pin = null,
      branch_id = null
  where id = v_user_id;

  -- Suspend solo tenant when no other active users remain.
  if v_user.tenant_id is not null and v_other_active_users = 0 then
    update public.tenants
    set status = 'suspended'
    where id = v_user.tenant_id
      and lower(coalesce(status, 'active')) <> 'suspended';
    v_tenant_suspended := true;
  end if;

  insert into public.account_deletion_requests (
    user_id,
    tenant_id,
    user_role,
    reason,
    status,
    requested_at,
    completed_at
  )
  values (
    v_user_id,
    v_user.tenant_id,
    v_user.role,
    v_reason,
    'completed',
    v_now,
    v_now
  );

  return jsonb_build_object(
    'deleted', true,
    'already_deleted', false,
    'user_id', v_user_id,
    'tenant_id', v_user.tenant_id,
    'tenant_suspended', v_tenant_suspended,
    'deleted_at', v_now
  );
end
$function$;

revoke all on function public.delete_my_account(text) from public, anon;
grant execute on function public.delete_my_account(text)
  to authenticated, service_role;

notify pgrst, 'reload schema';

