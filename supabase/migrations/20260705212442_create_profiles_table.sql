-- Tạo bảng public.profiles
create table if not exists public.profiles (
  id uuid references auth.users on delete cascade primary key,
  updated_at timestamp with time zone default timezone('utc'::text, now()),
  username text,
  avatar_base64 text
);

-- Bật Row Level Security (RLS)
alter table public.profiles enable row level security;

-- Thêm các chính sách bảo mật (RLS Policies)
create policy "Profiles are viewable by everyone" on public.profiles
  for select using (true);

create policy "Users can insert their own profile" on public.profiles
  for insert with check (auth.uid() = id);

create policy "Users can update their own profile" on public.profiles
  for update using (auth.uid() = id);

-- Hàm và trigger tự động tạo Profile khi có User mới đăng ký
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, username, avatar_base64)
  values (new.id, split_part(new.email, '@', 1), null)
  on conflict (id) do nothing;
  return new;
end;
$$ language plpgsql security definer;

create or replace trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- Backfill dữ liệu cho các user đã tồn tại (nếu có)
insert into public.profiles (id, username, avatar_base64)
select id, split_part(email, '@', 1), null
from auth.users
on conflict (id) do nothing;
