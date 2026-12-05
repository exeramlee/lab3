-- Supabase Storage для ЛР № 6: публічний bucket для фото чеків і політики.
-- Виконати в Dashboard → SQL Editor.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('receipts', 'receipts', true, 5242880, array['image/jpeg', 'image/png'])
on conflict (id) do update
  set public = true,
      file_size_limit = 5242880,
      allowed_mime_types = array['image/jpeg', 'image/png'];

-- Читання публічне (bucket public), тому політика SELECT потрібна лише для списків.
-- Для навчальних цілей завантаження й видалення дозволено без автентифікації
-- Supabase (користувачів автентифікує Firebase), але лише в межах bucket receipts.
-- + Політики для ролі anon, обмежені bucket receipts. Для навчання допустимо; у продакшні — прив'язати до токена Firebase.
drop policy if exists "receipts upload" on storage.objects;
create policy "receipts upload" on storage.objects
  for insert to anon
  with check (bucket_id = 'receipts');

-- + delete-політика.
drop policy if exists "receipts delete" on storage.objects;
create policy "receipts delete" on storage.objects
  for delete to anon
  using (bucket_id = 'receipts');

-- remove() у Supabase спершу знаходить об'єкт, тому для видалення потрібна й SELECT.
-- + select потрібен, бо remove() спершу шукає об'єкт.
drop policy if exists "receipts select" on storage.objects;
create policy "receipts select" on storage.objects
  for select to anon
  using (bucket_id = 'receipts');
