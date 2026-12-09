-- =====================================================================
-- PINCUT — schema lõi
-- Hồ sơ, bạn bè, dải ảnh, người nhận, gắn thẻ, vị trí trên tường,
-- cảm xúc, lời nhắn, kho ảnh. Toàn bộ bảng bật Row Level Security.
-- =====================================================================

-- ---------- Hồ sơ người dùng ----------
create table public.profiles (
  id            uuid primary key references auth.users (id) on delete cascade,
  username      text not null unique check (username ~ '^[a-z0-9._-]{3,30}$'),
  name          text not null default '',
  avatar_url    text,
  bio           text not null default '',
  wall_theme    text not null default 'plaster'
                check (wall_theme in ('plaster','grid','midnight','vip-cork','vip-locker','vip-wood')),
  is_vip        boolean not null default false,
  qr_code_seed  text not null default substr(md5(random()::text || clock_timestamp()::text), 1, 16),
  created_at    timestamptz not null default now()
);

-- ---------- Bạn bè (lưu 2 chiều) ----------
create table public.friendships (
  user_id    uuid not null references public.profiles (id) on delete cascade,
  friend_id  uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, friend_id),
  check (user_id <> friend_id)
);
create index friendships_friend_idx on public.friendships (friend_id);

-- ---------- Dải ảnh ----------
create table public.strips (
  id                  uuid primary key default gen_random_uuid(),
  owner_id            uuid not null references public.profiles (id) on delete cascade,
  visibility          text not null default 'all' check (visibility in ('all','selected')),
  layout              text not null check (layout in ('1x4','2x2','1x2','2x3','polaroid-duo')),
  orientation         text not null default 'portrait' check (orientation in ('portrait','landscape')),
  frame               text not null,
  filter              text not null,
  pin                 text not null,
  photos              text[] not null default '{}',   -- đường dẫn trong bucket "strips"
  bts_frames          text[] not null default '{}',
  is_video_clip       boolean not null default false,
  caption             text not null default '' check (char_length(caption) <= 46),
  caption_font        text not null default 'hand' check (caption_font in ('hand','mono','sans')),
  date_stamp          text not null,                   -- dạng 'YYYY.MM.DD'
  location_stamp      text not null default 'SAIGON' check (char_length(location_stamp) <= 16),
  show_date_stamp     boolean not null default true,
  tilt_deg            real not null default 0,
  is_collab           boolean not null default false,
  collab_partner_name text,
  is_vip_export       boolean not null default false,
  created_at          timestamptz not null default now()
);
create index strips_owner_idx on public.strips (owner_id, created_at desc);

create table public.strip_recipients (
  strip_id uuid not null references public.strips (id) on delete cascade,
  user_id  uuid not null references public.profiles (id) on delete cascade,
  primary key (strip_id, user_id)
);
create index strip_recipients_user_idx on public.strip_recipients (user_id);

create table public.strip_tags (
  strip_id uuid not null references public.strips (id) on delete cascade,
  user_id  uuid not null references public.profiles (id) on delete cascade,
  x        real not null default 50 check (x between 0 and 100),
  y        real not null default 50 check (y between 0 and 100),
  primary key (strip_id, user_id)
);
create index strip_tags_user_idx on public.strip_tags (user_id);

-- Vị trí kéo thả của dải ảnh trên tường cá nhân (mỗi người một bố cục riêng)
create table public.wall_positions (
  user_id  uuid not null references public.profiles (id) on delete cascade,
  strip_id uuid not null references public.strips (id) on delete cascade,
  x        real not null,
  y        real not null,
  z        integer not null default 1,
  primary key (user_id, strip_id)
);

create table public.reactions (
  strip_id   uuid not null references public.strips (id) on delete cascade,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  type       text not null check (type in ('heart','sparkle','flame','star','camera')),
  created_at timestamptz not null default now(),
  primary key (strip_id, user_id, type)
);

create table public.notes (
  id         uuid primary key default gen_random_uuid(),
  strip_id   uuid not null references public.strips (id) on delete cascade,
  author_id  uuid not null references public.profiles (id) on delete cascade,
  text       text not null check (char_length(text) between 1 and 280),
  created_at timestamptz not null default now()
);
create index notes_strip_idx on public.notes (strip_id, created_at desc);

-- =====================================================================
-- Hàm hỗ trợ phân quyền
-- =====================================================================
create or replace function public.is_friend(a uuid, b uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.friendships f where f.user_id = a and f.friend_id = b);
$$;

-- Ai được xem dải ảnh: chủ ảnh; người nhận / người được gắn thẻ; bạn bè (nếu đăng cho mọi bạn bè)
create or replace function public.can_view_strip(sid uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.strips s
    where s.id = sid and (
      s.owner_id = auth.uid()
      or exists (select 1 from public.strip_recipients r where r.strip_id = s.id and r.user_id = auth.uid())
      or exists (select 1 from public.strip_tags t where t.strip_id = s.id and t.user_id = auth.uid())
      or (s.visibility = 'all' and public.is_friend(auth.uid(), s.owner_id))
    )
  );
$$;

create or replace function public.is_strip_owner(sid uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.strips s where s.id = sid and s.owner_id = auth.uid());
$$;

-- Tạo hồ sơ tự động khi đăng ký tài khoản
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  base text;
  candidate text;
begin
  base := lower(regexp_replace(coalesce(new.raw_user_meta_data->>'username', split_part(new.email, '@', 1), 'ban'), '[^a-zA-Z0-9._-]', '', 'g'));
  if char_length(base) < 3 then base := base || 'cut'; end if;
  base := left(base, 24);
  candidate := base;
  while exists (select 1 from public.profiles p where p.username = candidate) loop
    candidate := base || '.' || substr(md5(random()::text), 1, 4);
  end loop;
  insert into public.profiles (id, username, name)
  values (new.id, candidate, coalesce(new.raw_user_meta_data->>'name', candidate));
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Kết bạn theo username (tạo quan hệ 2 chiều)
create or replace function public.add_friend(target_username text)
returns public.profiles language plpgsql security definer set search_path = '' as $$
declare
  target public.profiles;
begin
  if auth.uid() is null then raise exception 'Chưa đăng nhập'; end if;
  select * into target from public.profiles p where p.username = lower(trim(leading '@' from target_username));
  if target.id is null then raise exception 'Không tìm thấy @%', target_username; end if;
  if target.id = auth.uid() then raise exception 'Không thể tự kết bạn với chính mình'; end if;
  insert into public.friendships (user_id, friend_id) values (auth.uid(), target.id), (target.id, auth.uid())
  on conflict do nothing;
  return target;
end;
$$;

-- Chặn dùng tính năng VIP khi tài khoản chưa phải VIP (kiểm tra phía server)
create or replace function public.enforce_vip_strip()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  vip boolean;
begin
  select p.is_vip into vip from public.profiles p where p.id = new.owner_id;
  if coalesce(vip, false) then return new; end if;
  if new.layout in ('2x3','polaroid-duo')
     or new.frame like 'vip-%' or new.filter like 'vip-%' or new.pin like 'vip-%' then
    raise exception 'Tính năng này dành cho PINCUT+ VIP';
  end if;
  new.is_vip_export := false;
  return new;
end;
$$;

create trigger strips_enforce_vip
  before insert or update on public.strips
  for each row execute function public.enforce_vip_strip();

create or replace function public.enforce_vip_tag()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if not exists (
    select 1 from public.strips s join public.profiles p on p.id = s.owner_id
    where s.id = new.strip_id and p.is_vip
  ) then
    raise exception 'Gắn thẻ bạn bè dành cho PINCUT+ VIP';
  end if;
  return new;
end;
$$;

create trigger strip_tags_enforce_vip
  before insert on public.strip_tags
  for each row execute function public.enforce_vip_tag();

create or replace function public.enforce_vip_wall_theme()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.wall_theme like 'vip-%' and not new.is_vip then
    raise exception 'Nền tường này dành cho PINCUT+ VIP';
  end if;
  return new;
end;
$$;

create trigger profiles_enforce_vip_wall
  before update on public.profiles
  for each row execute function public.enforce_vip_wall_theme();

-- =====================================================================
-- Row Level Security
-- =====================================================================
alter table public.profiles         enable row level security;
alter table public.friendships      enable row level security;
alter table public.strips           enable row level security;
alter table public.strip_recipients enable row level security;
alter table public.strip_tags       enable row level security;
alter table public.wall_positions   enable row level security;
alter table public.reactions        enable row level security;
alter table public.notes            enable row level security;

-- Hồ sơ: ai đăng nhập cũng xem được (để tìm bạn); chỉ sửa hồ sơ của mình, không tự bật VIP
create policy "profiles_read" on public.profiles for select to authenticated using (true);
create policy "profiles_update_own" on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));
revoke update on public.profiles from authenticated, anon;
grant update (name, avatar_url, bio, wall_theme) on public.profiles to authenticated;

-- Bạn bè: xem quan hệ của mình; kết bạn qua hàm add_friend; huỷ kết bạn của mình
create policy "friendships_read_own" on public.friendships for select to authenticated
  using (user_id = (select auth.uid()) or friend_id = (select auth.uid()));
create policy "friendships_delete_own" on public.friendships for delete to authenticated
  using (user_id = (select auth.uid()) or friend_id = (select auth.uid()));

-- Dải ảnh
create policy "strips_read" on public.strips for select to authenticated using (public.can_view_strip(id));
create policy "strips_insert_own" on public.strips for insert to authenticated with check (owner_id = (select auth.uid()));
create policy "strips_update_own" on public.strips for update to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
create policy "strips_delete_own" on public.strips for delete to authenticated using (owner_id = (select auth.uid()));

-- Người nhận & gắn thẻ: ai xem được dải thì xem được; chỉ chủ dải thêm/xoá
create policy "recipients_read" on public.strip_recipients for select to authenticated using (public.can_view_strip(strip_id));
create policy "recipients_write" on public.strip_recipients for insert to authenticated with check (public.is_strip_owner(strip_id));
create policy "recipients_delete" on public.strip_recipients for delete to authenticated using (public.is_strip_owner(strip_id));

create policy "tags_read" on public.strip_tags for select to authenticated using (public.can_view_strip(strip_id));
create policy "tags_insert" on public.strip_tags for insert to authenticated with check (public.is_strip_owner(strip_id));
-- Chủ dải hoặc người được gắn thẻ được kéo avatar của mình
create policy "tags_update" on public.strip_tags for update to authenticated
  using (public.is_strip_owner(strip_id) or user_id = (select auth.uid()));
create policy "tags_delete" on public.strip_tags for delete to authenticated
  using (public.is_strip_owner(strip_id) or user_id = (select auth.uid()));

-- Vị trí trên tường: của ai người đó quản lý
create policy "wall_positions_own" on public.wall_positions for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()) and public.can_view_strip(strip_id));

-- Cảm xúc
create policy "reactions_read" on public.reactions for select to authenticated using (public.can_view_strip(strip_id));
create policy "reactions_insert" on public.reactions for insert to authenticated
  with check (user_id = (select auth.uid()) and public.can_view_strip(strip_id));
create policy "reactions_delete" on public.reactions for delete to authenticated using (user_id = (select auth.uid()));

-- Lời nhắn mặt sau ảnh
create policy "notes_read" on public.notes for select to authenticated using (public.can_view_strip(strip_id));
create policy "notes_insert" on public.notes for insert to authenticated
  with check (author_id = (select auth.uid()) and public.can_view_strip(strip_id));
create policy "notes_delete" on public.notes for delete to authenticated
  using (author_id = (select auth.uid()) or public.is_strip_owner(strip_id));

-- =====================================================================
-- Kho ảnh (Storage)
--   strips  : riêng tư, đường dẫn "<user_id>/<tên file>"
--   avatars : công khai đọc, đường dẫn "<user_id>/<tên file>"
-- =====================================================================
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('strips',  'strips',  false, 10485760, array['image/jpeg','image/png','image/webp','image/gif']),
  ('avatars', 'avatars', true,   5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

create policy "strips_upload_own_folder" on storage.objects for insert to authenticated
  with check (bucket_id = 'strips' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "strips_delete_own_folder" on storage.objects for delete to authenticated
  using (bucket_id = 'strips' and (storage.foldername(name))[1] = (select auth.uid())::text);
-- Chỉ đọc được ảnh của mình hoặc ảnh thuộc dải mình có quyền xem
create policy "strips_read_visible" on storage.objects for select to authenticated
  using (
    bucket_id = 'strips' and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or exists (
        select 1 from public.strips s
        where (name = any (s.photos) or name = any (s.bts_frames)) and public.can_view_strip(s.id)
      )
    )
  );

create policy "avatars_upload_own_folder" on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "avatars_update_own_folder" on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "avatars_delete_own_folder" on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
