### Task 1: Thêm Entry Point điều hướng và lớp ProfileScreen khung xương (Stub)

**Files:**
- Modify: [lib/main.dart](file:///d:/flutter-test/lib/main.dart)

**Interfaces:**
- Consumes: `widget.userEmail` từ `CaroGameScreen`.
- Produces: Màn hình `ProfileScreen` cơ bản để điều hướng tới.

- [ ] **Step 1: Khai báo lớp `ProfileScreen` khung xương ở cuối file `lib/main.dart`**

```dart
class ProfileScreen extends StatefulWidget {
  final String userEmail;
  const ProfileScreen({super.key, required this.userEmail});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hồ sơ cá nhân')),
      body: Center(child: Text('Hồ sơ của: ${widget.userEmail}')),
    );
  }
}
```

- [ ] **Step 2: Thêm nút Profile vào Header trong `_CaroGameScreenState`**

Tìm đến hàm `_buildHeader` hoặc đoạn code vẽ thông tin email (khoảng dòng 2375-2397) và thêm nút `IconButton` điều hướng sang `ProfileScreen` trước nút Đăng xuất:

```dart
IconButton(
  visualDensity: VisualDensity.compact,
  iconSize: 18,
  padding: EdgeInsets.zero,
  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
  tooltip: 'Hồ sơ cá nhân',
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProfileScreen(userEmail: widget.userEmail),
      ),
    );
  },
  icon: const Icon(Icons.manage_accounts, color: Color(0xFF00E5FF)),
),
```

- [ ] **Step 3: Chạy phân tích mã nguồn để đảm bảo không có lỗi biên dịch**

Run: `flutter analyze`
Expected: No issues found!

- [ ] **Step 4: Commit**

```bash
git add lib/main.dart
git commit -m "feat: add profile entry point and stub ProfileScreen"
```
