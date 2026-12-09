-- Siết quyền gọi các hàm SECURITY DEFINER:
--  * Khách chưa đăng nhập (anon) không gọi được hàm nào.
--  * Hàm trigger chỉ chạy qua trigger, không ai gọi trực tiếp qua /rpc.
--  * Hàm dùng trong RLS (is_friend, can_view_strip, is_strip_owner) và add_friend
--    cần quyền EXECUTE cho người đã đăng nhập (cố ý).
revoke execute on function public.is_friend(uuid, uuid)       from public, anon;
revoke execute on function public.can_view_strip(uuid)         from public, anon;
revoke execute on function public.is_strip_owner(uuid)         from public, anon;
revoke execute on function public.add_friend(text)             from public, anon;
revoke execute on function public.handle_new_user()            from public, anon, authenticated;
revoke execute on function public.enforce_vip_strip()          from public, anon, authenticated;
revoke execute on function public.enforce_vip_tag()            from public, anon, authenticated;
revoke execute on function public.enforce_vip_wall_theme()     from public, anon, authenticated;
grant execute on function public.is_friend(uuid, uuid) to authenticated;
grant execute on function public.can_view_strip(uuid)  to authenticated;
grant execute on function public.is_strip_owner(uuid)  to authenticated;
grant execute on function public.add_friend(text)      to authenticated;
