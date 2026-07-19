# Profile Avatar Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Thêm tính năng ảnh đại diện (Profile Avatar) cho người dùng trong màn hình `ProfileScreen`, lưu trữ Base64 trực tiếp vào bảng `profiles` trên cơ sở dữ liệu Supabase, hỗ trợ chọn ảnh từ gallery và nén chất lượng ở client.

**Architecture:**
- Tạo bảng `profiles` với RLS và trigger tự động tạo profile khi đăng ký.
- Cài đặt package `image_picker` để mở album ảnh.
- Nâng cấp `_ProfileScreenState` để load avatar hiện tại từ database, nén ảnh đã chọn xuống kích thước tối đa 512px, chất lượng 80%, mã hóa sang chuỗi Base64 và lưu trữ lên Supabase.
- Hiển thị CircleAvatar bo tròn với viền neon đẹp mắt ở trên đầu card thông tin cá nhân.

**Tech Stack:** Flutter, Supabase Flutter, image_picker.

## Global Constraints
- Biên dịch thành công sau mỗi task (`flutter analyze` không có lỗi).
- Không thêm các log debug/print dư thừa. Xử lý lỗi đầy đủ qua SnackBar.
- Đảm bảo giữ nguyên các logic đổi mật khẩu hiện tại trong `ProfileScreen`.

---

### Task 1: Thiết lập cơ sở dữ liệu Supabase (Database Migration)

**Files:**
- Create: `supabase/migrations/20260705212442_create_profiles_table.sql`

**Interfaces:**
- Consumes: Bảng `auth.users` của Supabase.
- Produces: Bảng `public.profiles` chứa cột `avatar_base64`, trigger `on_auth_user_created`, và các chính sách RLS.

- [ ] **Step 1: Tạo file migration `supabase/migrations/20260705212442_create_profiles_table.sql`**

```sql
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
```

- [ ] **Step 2: Áp dụng migration vào cơ sở dữ liệu**

Thực hiện đẩy migration lên cơ sở dữ liệu nếu có local Supabase đang chạy:
Run: `supabase db push` (nếu dùng local) hoặc copy/paste và chạy script SQL trên giao diện SQL Editor của Supabase Dashboard.

- [ ] **Step 3: Commit**

```bash
git add supabase/migrations/20260705212442_create_profiles_table.sql
git commit -m "db: create profiles table and user trigger"
```

---

### Task 2: Cài đặt thư viện image_picker và cấu hình native platform

**Files:**
- Modify: [pubspec.yaml](file:///d:/flutter-test/pubspec.yaml)
- Modify: [ios/Runner/Info.plist](file:///d:/flutter-test/ios/Runner/Info.plist)
- Modify: [macos/Runner/DebugProfile.entitlements](file:///d:/flutter-test/macos/Runner/DebugProfile.entitlements)
- Modify: [macos/Runner/Release.entitlements](file:///d:/flutter-test/macos/Runner/Release.entitlements)

**Interfaces:**
- Consumes: Thư viện `image_picker`.
- Produces: Môi trường build và các quyền truy cập ảnh trên iOS/macOS sẵn sàng.

- [ ] **Step 1: Thêm `image_picker` vào `pubspec.yaml`**

Thêm dòng `image_picker: ^1.1.2` vào mục `dependencies` trong file [pubspec.yaml](file:///d:/flutter-test/pubspec.yaml):

```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  supabase_flutter: ^2.6.0
  audioplayers: ^6.7.1
  image_picker: ^1.1.2
```

- [ ] **Step 2: Cập nhật quyền truy cập thư viện ảnh trên iOS**

Mở file [Info.plist](file:///d:/flutter-test/ios/Runner/Info.plist) và thêm hai khóa cấu hình sau vào trong cặp thẻ `<dict>`:

```xml
	<key>NSPhotoLibraryUsageDescription</key>
	<string>Ứng dụng cần quyền truy cập thư viện ảnh để chọn ảnh đại diện.</string>
	<key>NSCameraUsageDescription</key>
	<string>Ứng dụng cần quyền truy cập máy ảnh để chụp ảnh đại diện.</string>
```

- [ ] **Step 3: Cập nhật quyền truy cập tệp do người dùng chọn trên macOS**

Mở file [DebugProfile.entitlements](file:///d:/flutter-test/macos/Runner/DebugProfile.entitlements) và thêm cấu hình sau vào trong cặp thẻ `<dict>`:

```xml
	<key>com.apple.security.files.user-selected.read-write</key>
	<true/>
```

Mở file [Release.entitlements](file:///d:/flutter-test/macos/Runner/Release.entitlements) và thêm cấu hình tương tự vào trong cặp thẻ `<dict>`:

```xml
	<key>com.apple.security.files.user-selected.read-write</key>
	<true/>
```

- [ ] **Step 4: Chạy `flutter pub get` để tải thư viện**

Run: `flutter pub get`
Expected: Process finished with exit code 0

- [ ] **Step 5: Chạy `flutter analyze` để đảm bảo dự án không lỗi**

Run: `flutter analyze`
Expected: No issues found!

- [ ] **Step 6: Commit**

```bash
git add pubspec.yaml ios/Runner/Info.plist macos/Runner/DebugProfile.entitlements macos/Runner/Release.entitlements
git commit -m "feat: add image_picker dependency and configuration for iOS/macOS"
```

---

### Task 3: Thêm logic tải ảnh và giao diện Avatar vào ProfileScreen

**Files:**
- Modify: [lib/main.dart](file:///d:/flutter-test/lib/main.dart)

**Interfaces:**
- Consumes: CSDL `profiles` (Supabase).
- Produces: Trạng thái hiển thị avatar (base64) và hiệu ứng neon trên màn hình ProfileScreen.

- [ ] **Step 1: Import thư viện `dart:convert` và `package:image_picker/image_picker.dart`**

Tìm đến phần import ở đầu file `lib/main.dart` và thêm các dòng sau:

```dart
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
```

- [ ] **Step 2: Thêm các biến trạng thái vào `_ProfileScreenState`**

Thêm `_avatarBase64` và `_isAvatarLoading` vào phần đầu lớp `_ProfileScreenState` (dưới các controller mật khẩu):

```dart
  bool _isAvatarLoading = false;
  String? _avatarBase64;
```

- [ ] **Step 3: Viết hàm `_loadProfile` để tải avatar từ database**

Thêm hàm `_loadProfile` vào lớp `_ProfileScreenState`:

```dart
  Future<void> _loadProfile() async {
    setState(() => _isAvatarLoading = true);
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        final data = await supabase
            .from('profiles')
            .select('avatar_base64')
            .eq('id', userId)
            .maybeSingle();
        if (data != null && data['avatar_base64'] != null) {
          setState(() {
            _avatarBase64 = data['avatar_base64'] as String?;
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
    } finally {
      if (mounted) {
        setState(() => _isAvatarLoading = false);
      }
    }
  }
```

- [ ] **Step 4: Gọi hàm `_loadProfile` trong `initState`**

Thêm hàm `initState` vào lớp `_ProfileScreenState`:

```dart
  @override
  void initState() {
    super.initState();
    _loadProfile();
  }
```

- [ ] **Step 5: Thêm Widget Avatar hiển thị phía trên Card thông tin cá nhân**

Tìm hàm `build` của `ProfileScreen`. Thêm Widget Avatar vào danh sách `children` của `Column` ngay phía trước Email Info (dòng 3177):

```dart
                    // Profile Avatar with Neon Borders
                    Center(
                      child: GestureDetector(
                        onTap: _isAvatarLoading ? null : _pickAndUploadAvatar,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 104,
                              height: 104,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF6C63FF), Color(0xFF00E5FF)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF6C63FF).withValues(alpha: 0.4),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Container(
                                  width: 98,
                                  height: 98,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black,
                                  ),
                                  child: ClipOval(
                                    child: _avatarBase64 != null
                                        ? Image.memory(
                                            base64Decode(_avatarBase64!),
                                            fit: BoxFit.cover,
                                            width: 98,
                                            height: 98,
                                            errorBuilder: (context, error, stackTrace) => const Center(
                                              child: Icon(Icons.person, color: Color(0xFF00E5FF), size: 48),
                                            ),
                                          )
                                        : Center(
                                            child: Text(
                                              widget.userEmail.isNotEmpty
                                                  ? widget.userEmail[0].toUpperCase()
                                                  : '?',
                                              style: const TextStyle(
                                                color: Color(0xFF00E5FF),
                                                fontSize: 36,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                            if (_isAvatarLoading)
                              Container(
                                width: 104,
                                height: 104,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.black.withValues(alpha: 0.5),
                                ),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFF00E5FF),
                                    strokeWidth: 3,
                                  ),
                                ),
                              ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFF6C63FF),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
```

- [ ] **Step 6: Tạo stub hàm `_pickAndUploadAvatar`**

Khai báo hàm `_pickAndUploadAvatar` trống trong lớp `_ProfileScreenState` để không bị lỗi build:

```dart
  Future<void> _pickAndUploadAvatar() async {
    // Sẽ được hiện thực ở Task 4
  }
```

- [ ] **Step 7: Chạy phân tích mã nguồn**

Run: `flutter analyze`
Expected: No issues found!

- [ ] **Step 8: Commit**

```bash
git add lib/main.dart
git commit -m "feat: add avatar UI and load profile avatar state in ProfileScreen"
```

---

### Task 4: Hiện thực hóa logic chọn ảnh, nén và upload lên Supabase

**Files:**
- Modify: [lib/main.dart](file:///d:/flutter-test/lib/main.dart)

**Interfaces:**
- Consumes: Hàm `_pickAndUploadAvatar` stub từ Task 3.
- Produces: Logic xử lý ảnh chọn từ Gallery, mã hóa Base64 và cập nhật lên bảng `profiles` của Supabase.

- [ ] **Step 1: Hoàn thiện hàm `_pickAndUploadAvatar` trong `_ProfileScreenState`**

```dart
  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (image == null) return;

      setState(() => _isAvatarLoading = true);

      final bytes = await image.readAsBytes();
      final base64String = base64Encode(bytes);

      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        await supabase.from('profiles').upsert({
          'id': userId,
          'avatar_base64': base64String,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });

        setState(() {
          _avatarBase64 = base64String;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cập nhật ảnh đại diện thành công!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi cập nhật ảnh đại diện: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAvatarLoading = false);
      }
    }
  }
```

- [ ] **Step 2: Chạy phân tích mã nguồn lần cuối**

Run: `flutter analyze`
Expected: No issues found!

- [ ] **Step 3: Chạy test tự động để đảm bảo không phá vỡ logic cũ**

Run: `flutter test`
Expected: All tests passed!

- [ ] **Step 4: Commit**

```bash
git add lib/main.dart
git commit -m "feat: implement pick image and upload avatar logic using Supabase"
```

---

## Verification Plan

### Automated Tests
- Chạy `flutter analyze` để xác thực không có cảnh báo hay lỗi biên dịch.
- Chạy `flutter test` để xác minh widget test của LoginScreen không bị ảnh hưởng.

### Manual Verification
1. Đăng nhập vào trò chơi, click vào biểu tượng Profile ở góc Header để mở màn hình Profile.
2. Kiểm tra xem Avatar mặc định có hiển thị ký tự đầu tiên của email hay không.
3. Click vào Avatar hoặc Icon camera, chọn một ảnh bất kỳ từ thư viện ảnh.
4. Đảm bảo hiệu ứng loading (`CircularProgressIndicator`) hiển thị đè lên avatar khi đang chọn/lưu.
5. Kiểm tra thông báo SnackBar "Cập nhật ảnh đại diện thành công!" hiển thị sau khi hoàn tất.
6. Xác nhận ảnh đại diện đổi ngay lập tức sang ảnh mới chọn.
7. Quay lại màn hình chính và truy cập lại Profile Screen (hoặc reload ứng dụng) để xác nhận ảnh đại diện vẫn hiển thị (được tải thành công từ Supabase database).
