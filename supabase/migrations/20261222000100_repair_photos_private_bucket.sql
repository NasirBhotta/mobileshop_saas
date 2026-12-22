-- ═══════════════════════════════════════════════════════════════════════════
-- HARDEN REPAIR-PHOTOS STORAGE BUCKET TO PRIVATE + TENANT-SCOPED RLS
-- ═══════════════════════════════════════════════════════════════════════════

insert into storage.buckets (id, name, public)
values ('repair-photos', 'repair-photos', false)
on conflict (id) do update set public = false;

drop policy if exists "repair_photos_tenant_read" on storage.objects;
drop policy if exists "repair_photos_tenant_insert" on storage.objects;
drop policy if exists "repair_photos_tenant_update" on storage.objects;
drop policy if exists "repair_photos_tenant_delete" on storage.objects;

create policy "repair_photos_tenant_read"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'repair-photos'
    and (
      (storage.foldername(name))[1] in (
        select tenant_id::text
        from public.users
        where id = auth.uid()
          and is_active = true
          and deleted_at is null
      )
      or (storage.foldername(name))[1] = ((auth.jwt() -> 'app_metadata'::text) ->> 'tenant_id'::text)
    )
  );

create policy "repair_photos_tenant_insert"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'repair-photos'
    and (
      (storage.foldername(name))[1] in (
        select tenant_id::text
        from public.users
        where id = auth.uid()
          and is_active = true
          and deleted_at is null
      )
      or (storage.foldername(name))[1] = ((auth.jwt() -> 'app_metadata'::text) ->> 'tenant_id'::text)
    )
  );

create policy "repair_photos_tenant_update"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'repair-photos'
    and (
      (storage.foldername(name))[1] in (
        select tenant_id::text
        from public.users
        where id = auth.uid()
          and is_active = true
          and deleted_at is null
      )
      or (storage.foldername(name))[1] = ((auth.jwt() -> 'app_metadata'::text) ->> 'tenant_id'::text)
    )
  )
  with check (
    bucket_id = 'repair-photos'
    and (
      (storage.foldername(name))[1] in (
        select tenant_id::text
        from public.users
        where id = auth.uid()
          and is_active = true
          and deleted_at is null
      )
      or (storage.foldername(name))[1] = ((auth.jwt() -> 'app_metadata'::text) ->> 'tenant_id'::text)
    )
  );

create policy "repair_photos_tenant_delete"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'repair-photos'
    and (
      (storage.foldername(name))[1] in (
        select tenant_id::text
        from public.users
        where id = auth.uid()
          and is_active = true
          and deleted_at is null
      )
      or (storage.foldername(name))[1] = ((auth.jwt() -> 'app_metadata'::text) ->> 'tenant_id'::text)
    )
  );

