-- =====================================================================
-- Xoá tài khoản (yêu cầu của Google Play) & ảnh đại diện
-- =====================================================================

-- Người dùng tự xoá tài khoản của chính mình.
-- Xoá dòng trong auth.users → profiles và toàn bộ dữ liệu liên quan tự xoá theo (on delete cascade).
-- File ảnh trong Storage KHÔNG tự xoá: app phải xoá thư mục <uid>/ của 2 bucket trước khi gọi hàm này.
create or replace function public.delete_my_account()
returns void language plpgsql security definer set search_path = '' as $$
declare
  me uuid := auth.uid();
begin
  if me is null then raise exception 'Chưa đăng nhập'; end if;
  delete from auth.users where id = me;
end;
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- Đọc (liệt kê) file trong thư mục ảnh đại diện của chính mình — cần để dọn ảnh cũ / xoá tài khoản.
-- (Ảnh đại diện vẫn công khai qua URL public của bucket.)
create policy "avatars_read_own_folder" on storage.objects for select to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
