# Thiết kế tính năng Ảnh đại diện (Profile Avatar Feature)

Tài liệu thiết kế chi tiết cho tính năng ảnh đại diện của người dùng trong màn hình profile sử dụng Base64 lưu trực tiếp vào cơ sở dữ liệu.

## 1. Yêu cầu & Mục tiêu
- Cho phép người dùng tải lên và thay đổi ảnh đại diện trực tiếp trong màn hình `ProfileScreen`.
- Người dùng bấm vào hình đại diện để mở thư viện ảnh chọn ảnh mới.
- Lưu trữ dữ liệu ảnh dưới dạng chuỗi Base64 trực tiếp vào bảng `profiles` trong cơ sở dữ liệu Supabase (không giới hạn dung lượng file từ phía người dùng, nhưng tối ưu kích thước/chất lượng ở client để tăng hiệu năng).
- Giao diện đẹp mắt, bo tròn, đồng bộ với phong cách Dark Mode và Glassmorphism của ứng dụng.

## 2. Thiết kế Cơ sở dữ liệu (Supabase)
Chúng ta sẽ tạo bảng `public.profiles` để lưu trữ thông tin ảnh đại diện và nickname của người dùng.

### Bảng `public.profiles`
```sql
create table if not exists public.profiles (
  id uuid references auth.users on delete cascade primary key,
  updated_at timestamp with time zone default timezone('utc'::text, now()),
  username text,
  avatar_base64 text
);
```

### Chính sách bảo mật (RLS)
```sql
alter table public.profiles enable row level security;

-- Cho phép mọi người xem thông tin profile (để hiển thị avatar trong trận đấu)
create policy "Profiles are viewable by everyone" on public.profiles
  for select using (true);

-- Cho phép người dùng tự tạo/cập nhật thông tin profile của chính mình
create policy "Users can insert their own profile" on public.profiles
  for insert with check (auth.uid() = id);

create policy "Users can update their own profile" on public.profiles
  for update using (auth.uid() = id);
```

### Trigger tạo Profile tự động
Khi một người dùng mới đăng ký qua Supabase Auth, một bản ghi tương ứng sẽ tự động được tạo trong bảng `profiles`.

```sql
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
```

---

## 3. Thiết kế Giao diện (UI) & Trải nghiệm (UX)
- **Vị trí hiển thị:**
  - Ảnh đại diện được đặt ở vị trí trung tâm, phía trên cùng của Card thông tin trong màn hình `ProfileScreen`.
- **Thiết kế Avatar:**
  - Hình đại diện dạng tròn (`CircleAvatar`) có viền neon màu tím/xanh nhạt đồng bộ với game.
  - Phía dưới góc phải của Avatar có một biểu tượng máy ảnh nhỏ (`Icons.camera_alt`) để biểu thị chức năng chỉnh sửa.
  - Nếu chưa có ảnh đại diện, hiển thị icon người dùng mặc định (`Icons.person`) hoặc ký tự đầu tiên của email/username.
  - Khi đang tải ảnh lên, hiển thị hiệu ứng xoay tròn tải dữ liệu (`CircularProgressIndicator`) đè lên avatar.
- **Tương tác:**
  - Khi người dùng click vào Avatar, ứng dụng mở thư viện ảnh (`ImageSource.gallery`).

---

## 4. Luồng Nghiệp vụ (Business Logic)
1. **Khởi tạo dữ liệu:**
   - Khi mở màn hình `ProfileScreen`, ứng dụng truy vấn bảng `profiles` với `id` của người dùng hiện tại để lấy `avatar_base64` và cập nhật vào giao diện.
2. **Chọn ảnh từ Gallery:**
   - Sử dụng thư viện `image_picker` để mở album ảnh.
   - Để tránh việc lưu file quá lớn gây chậm cơ sở dữ liệu, ảnh chọn sẽ được tự động giới hạn chiều rộng/chiều cao tối đa là 512px và nén chất lượng còn 80% trước khi đọc dữ liệu byte.
3. **Mã hóa và Lưu trữ:**
   - Đọc bytes từ ảnh đã chọn (`readAsBytes`).
   - Mã hóa bytes thành chuỗi Base64 (`base64Encode`).
   - Thực hiện lệnh `upsert` vào bảng `profiles` trên Supabase.
   - Cập nhật lại giao diện người dùng.

---

## 5. Thay đổi mã nguồn dự kiến
- **[MODIFY] [pubspec.yaml](file:///d:/flutter-test/pubspec.yaml):**
  - Thêm package `image_picker` vào mục `dependencies`.
- **[MODIFY] [lib/main.dart](file:///d:/flutter-test/lib/main.dart):**
  - Khai báo thêm trạng thái ảnh đại diện và logic chọn/tải ảnh trong lớp `_ProfileScreenState`.
  - Hiển thị Widget Avatar ở đầu cột trong hàm `build` của `ProfileScreen`.
  - Gọi hàm tải thông tin profile trong `initState`.

---

## 6. Kế hoạch xác minh (Verification Plan)
- **Kiểm tra tự động:**
  - Chạy `flutter analyze` để đảm bảo không lỗi cú pháp hoặc thư viện.
  - Chạy `flutter test` để xác minh các widget test không bị ảnh hưởng.
- **Kiểm tra thủ công:**
  - Đăng nhập vào game, mở màn hình Profile.
  - Xác nhận avatar mặc định hiển thị đúng.
  - Bấm vào avatar, chọn một ảnh bất kỳ từ thư viện.
  - Xác nhận ảnh thay đổi ngay lập tức và có thông báo thành công.
  - Tải lại trang/đăng nhập lại để kiểm chứng ảnh đại diện vẫn được giữ nguyên (đã lưu vào database thành công).
