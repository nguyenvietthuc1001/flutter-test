# 📸 Hướng dẫn chi tiết: Logic tính năng "Chụp ảnh từ Camera làm Avatar"

Chào bạn! Với vai trò là một người đi trước, tôi rất vui được đồng hành cùng bạn trên con đường học lập trình. Việc tự mình tìm hiểu cách một thiết bị phần cứng (như Camera điện thoại) giao tiếp với code ứng dụng và cơ sở dữ liệu (Supabase) là một bước tiến lớn.

Chúng ta sẽ cùng mổ xẻ tính năng này theo phương pháp **"Top-Down" (Đi từ tổng quan đến chi tiết)** nhé!

---

## 1. Bức tranh Tổng quan (Tổng quan 10.000 feet)

Hãy tưởng tượng luồng hoạt động giống như việc bạn đi làm chứng minh nhân dân:
1. Bạn yêu cầu chụp ảnh chân dung (Người dùng chạm vào Avatar).
2. Cán bộ hỏi bạn muốn tự chụp hay lấy ảnh cũ trong ví (Bottom Sheet hỏi: Camera hay Thư viện).
3. Bạn chụp bức ảnh mới (Hệ điều hành kích hoạt camera phần cứng để chụp).
4. Cán bộ scan bức ảnh đó thành một chuỗi văn bản gồm các ký tự (Mã hóa bức ảnh thành chuỗi **Base64**).
5. Gửi tờ khai và chuỗi văn bản đó lên trung tâm lưu trữ (Gửi dữ liệu lên database **Supabase**).
6. Dán bức ảnh mới lên bảng tin (Cập nhật giao diện màn hình tức thì).

---

## 2. Quy trình hoạt động (Flowchart & ASCII Art)

### 📊 Sơ đồ luồng (Flowchart)

```mermaid
flowchart TD
    A[Người dùng chạm vào Avatar] --> B{Hiển thị Bottom Sheet <br>Chọn Nguồn Ảnh}
    B -->|Chụp ảnh mới| C[Kích hoạt Camera điện thoại]
    B -->|Chọn ảnh cũ| D[Mở Thư viện ảnh gallery]
    
    C --> E[Người dùng chụp và đồng ý chọn ảnh]
    D --> E
    
    E --> F[Đọc dữ liệu ảnh dạng Byte]
    F --> G[Mã hóa Bytes sang chuỗi Base64]
    G --> H[Gửi dữ liệu Upsert lên Supabase]
    H --> I{Thành công?}
    
    I -->|Có| J[Cập nhật UI hiển thị Avatar mới]
    I -->|Không| K[Hiển thị thông báo lỗi SnackBar]
```

---

### 🎨 Minh họa Giao diện (ASCII Art)

Khi chạm vào Avatar, một tấm bảng trượt lên từ phía dưới màn hình:

```text
+------------------------------------------+
|                                          |
|            [ HỒ SƠ CÁ NHÂN ]             |
|                                          |
|                 (  Avatar  )             |
|                                          |
|   ====================================   |
|   |         Chọn ảnh đại diện        |   |
|   |  ------------------------------  |   |
|   |  [📷 Chụp ảnh]                   |   |
|   |     Sử dụng camera điện thoại    |   |
|   |  ------------------------------  |   |
|   |  [🖼️ Thư viện ảnh]                |   |
|   |     Chọn từ thư viện điện thoại  |   |
|   |  ------------------------------  |   |
|   |            [ Hủy ]               |   |
|   ====================================   |
+------------------------------------------+
```

---

## 3. Ba Công nghệ Chủ chốt (Core Technologies)

Để tính năng này hoạt động trơn tru, chúng ta dựa vào 3 trụ cột công nghệ sau:

### Trụ cột 1: Thư viện `image_picker`
*   **Nhiệm vụ:** Đây là chiếc "cầu nối" giúp code Dart của Flutter giao tiếp được với camera phần cứng của Android và iOS.
*   **Tại sao lại cần?** Lập trình Camera gốc trên Android và iOS cực kỳ phức tạp (cần cấu hình Thread, quản lý bộ nhớ, vòng đời camera...). `image_picker` gom tất cả sự phức tạp đó lại thành một câu lệnh duy nhất: `picker.pickImage(source: ImageSource.camera)`.

### Trụ cột 2: Mã hóa Base64 (Base64 Encoding)
*   **Nhiệm vụ:** Biến đổi tệp ảnh vật lý (dạng nhị phân/bytes) thành một chuỗi ký tự chữ và số (String) dạng như: `iVBORw0KGgoAAAANSUhEUgAA...`
*   **Tại sao lại dùng?** Đối với các dự án nhỏ hoặc thử nghiệm, việc lưu trực tiếp chuỗi String Base64 này vào bảng cơ sở dữ liệu sẽ nhanh và đơn giản hơn rất nhiều so với việc upload file lên một dịch vụ lưu trữ đám mây (Storage) rồi quản lý đường dẫn (URL).

### Trụ cột 3: Supabase Client (Database)
*   **Nhiệm vụ:** Lưu trữ chuỗi Base64 vào cột `avatar_base64` của bảng `profiles`.
*   **Phương thức mấu chốt:** `upsert()`. Lệnh này rất thông minh: Nếu dòng dữ liệu của User đó chưa tồn tại trong bảng, nó sẽ tạo mới (Insert); nếu đã tồn tại rồi, nó sẽ ghi đè cập nhật ảnh mới (Update).

---

## 4. Giải thích chi tiết mã nguồn (Code Walkthrough)

Hãy cùng đi qua các hàm quan trọng trong file `lib/main.dart` đã được triển khai:

### Bước 1: Hiển thị giao diện chọn lựa (Bottom Sheet)
Hàm này chịu trách nhiệm hiển thị lựa chọn cho người dùng:

```dart
Future<void> _showAvatarSourceSheet() async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent, // Nền trong suốt để bo góc container phía trong
    builder: (ctx) {
      return Container(
        // Thiết kế khung chứa (Container) bo góc phía trên và có viền sáng nhẹ
        decoration: BoxDecoration(
          color: const Color(0xFF17132E),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min, // Container tự co giãn theo chiều cao nội dung bên trong
          children: [
            // ... (Tiêu đề và thanh kéo để đóng Sheet) ...
            
            // Lựa chọn 1: Chụp ảnh bằng Camera
            _sourceOptionTile(
              context: ctx,
              icon: Icons.camera_alt_outlined,
              label: 'Chụp ảnh',
              onTap: () {
                Navigator.pop(ctx); // Đóng Bottom Sheet lại trước
                _uploadAvatarFromSource(ImageSource.camera); // Gọi hàm xử lý lấy ảnh từ Camera
              },
            ),
            
            // Lựa chọn 2: Chọn từ thư viện ảnh
            _sourceOptionTile(
              context: ctx,
              icon: Icons.photo_library_outlined,
              label: 'Thư viện ảnh',
              onTap: () {
                Navigator.pop(ctx); // Đóng Bottom Sheet lại trước
                _uploadAvatarFromSource(ImageSource.gallery); // Gọi hàm xử lý lấy ảnh từ Thư viện
              },
            ),
          ],
        ),
      );
    },
  );
}
```

---

### Bước 2: Chụp ảnh và chuyển đổi dữ liệu
Sau khi người dùng chọn nguồn (ở đây là `ImageSource.camera`), hàm xử lý cốt lõi `_uploadAvatarFromSource` sẽ được thực thi:

```dart
Future<void> _uploadAvatarFromSource(ImageSource source) async {
  final picker = ImagePicker(); // 1. Khởi tạo đối tượng ImagePicker
  try {
    // 2. Kích hoạt camera của điện thoại và đợi người dùng chụp ảnh
    final XFile? image = await picker.pickImage(
      source: source,      // Nguồn lấy ảnh (Camera hoặc Gallery)
      maxWidth: 512,       // Giới hạn chiều rộng tối đa là 512px để giảm dung lượng file
      maxHeight: 512,      // Giới hạn chiều cao tối đa là 512px
      imageQuality: 80,    // Nén chất lượng ảnh xuống 80% để tối ưu hóa truyền tải dữ liệu
    );
    
    // Nếu người dùng mở camera lên rồi bấm nút thoát mà không chụp, biến image sẽ mang giá trị null
    if (image == null) return; 

    // 3. Hiển thị vòng tròn xoay loading trên giao diện
    setState(() => _isAvatarLoading = true);

    // 4. Đọc file ảnh vừa chụp dưới dạng các byte nhị phân
    final bytes = await image.readAsBytes();
    
    // 5. Mã hóa mảng bytes đó thành chuỗi ký tự Base64 đại diện cho ảnh
    final base64String = base64Encode(bytes);

    // 6. Lấy ID của người dùng đang đăng nhập hiện tại
    final userId = supabase.auth.currentUser?.id;
    if (userId != null) {
      // 7. Thực hiện cập nhật lên bảng cơ sở dữ liệu trên Supabase
      await supabase.from('profiles').upsert({
        'id': userId,
        'avatar_base64': base64String, // Lưu chuỗi Base64 vừa tạo
        'updated_at': DateTime.now().toUtc().toIso8601String(), // Lưu mốc thời gian cập nhật
      });

      // 8. Cập nhật biến trạng thái avatar_base64 cục bộ của Widget để UI vẽ lại ảnh mới
      setState(() {
        _avatarBase64 = base64String;
      });

      // 9. Hiển thị thông báo nhỏ (SnackBar) báo thành công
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
    // Xử lý lỗi nếu thiết bị không hỗ trợ camera hoặc không cấp quyền truy cập camera
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi cập nhật ảnh đại diện: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  } finally {
    // 10. Tắt trạng thái loading sau khi hoàn tất (bất kể thành công hay thất bại)
    if (mounted) {
      setState(() => _isAvatarLoading = false);
    }
  }
}
```

---

## 5. Tổng kết bài học quan trọng cho người mới bắt đầu

Khi xây dựng tính năng này, có 3 bài học thiết kế lập trình rất hay mà bạn nên ghi nhớ:

1.  **Tách biệt logic (Abstraction / Reusability):** Thay vì viết 2 hàm riêng biệt cho chụp ảnh và chọn ảnh từ thư viện, chúng ta viết duy nhất một hàm chung `_uploadAvatarFromSource` nhận tham số truyền vào là `ImageSource`. Điều này giúp code gọn gàng, tránh lặp lại logic mã hóa và lưu trữ (nguyên lý DRY - Don't Repeat Yourself).
2.  **Quản lý trải nghiệm người dùng (UX):** Luôn ghi nhớ đặt trạng thái `setState(() => _isAvatarLoading = true)` trước khi thực hiện tác vụ nặng và đưa về `false` trong khối lệnh `finally {}` để người dùng không cảm thấy ứng dụng bị đơ (freeze).
3.  **Tối ưu hóa tài nguyên:** Việc thiết lập `maxWidth: 512` và `imageQuality: 80` là cực kỳ cần thiết khi làm việc với chuỗi Base64. Một bức ảnh nguyên bản từ camera điện thoại hiện đại có thể nặng tới 5-10MB (quá nặng để chuyển thành chuỗi và lưu vào DB). Nén ảnh xuống kích thước vừa phải giúp tốc độ lưu và tải ảnh nhanh gấp hàng chục lần!

Hy vọng phần giải thích này giúp bạn hiểu rõ bản chất hoạt động của tính năng. Chúc bạn học tốt và có nhiều niềm vui với Flutter! 🚀
