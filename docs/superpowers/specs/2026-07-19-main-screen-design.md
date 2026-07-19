# Thiết kế màn hình chính và thiết lập trận đấu

## 1. Mục tiêu và phạm vi

Thay màn hình cấu hình trận đấu hiện tại bằng một màn hình chính gọn hơn, đồng thời giữ toàn bộ tính năng cấu hình trước trận:

- Chọn PvP, PvE hoặc Online.
- Chọn quân X/O khi áp dụng, độ khó AI khi chơi PvE, và tạo/tham gia phòng Online.
- Chọn kích thước bàn cờ theo hai chiều độc lập: rộng và cao, mỗi chiều từ 20 đến 50 ô; mặc định 20 × 20.
- Mở thẳng `ProfileScreen` từ màn hình chính.

Ngoài điểm vào và cấu hình trận đấu, màn trong trận cùng `ProfileScreen` không thay đổi về giao diện hay hành vi. Luật thắng vẫn là 5 quân liên tiếp.

## 2. Điều hướng và cấu trúc UI

Sau khi đăng nhập, `AuthGate` đưa người dùng tới màn hình chính mới thay cho màn hình cấu hình cũ. Màn hình chính có nền và nhận diện CARO KING theo phong cách Dark/Neon hiện hữu, gồm:

- Nút chính **Chơi mới**.
- Lối tắt **Profile** mở `ProfileScreen(userEmail: ...)` bằng route hiện có.
- Đăng xuất.

Nhấn **Chơi mới** mở một `showModalBottomSheet` cuộn được trên màn hình chính. Panel có tiêu đề **Thiết lập trận đấu**, nút đóng và có thể đóng bằng thao tác kéo xuống. Khi bắt đầu trận hoặc tạo/tham gia phòng Online thành công, panel đóng và màn trong trận hiện ra như hiện tại.

## 3. Nội dung panel thiết lập

Các nhóm trong panel xuất hiện theo thứ tự sau:

1. **Chế độ chơi:** PvP, PvE, Online.
2. **Kích thước bàn:** hai slider độc lập:
   - Chiều rộng: 20–50.
   - Chiều cao: 20–50.
   - Dòng tóm tắt hiển thị `Rộng <columns> × Cao <rows> · <tổng số ô> ô`.
3. **Tùy chọn theo chế độ:**
   - PvP: không có tùy chọn phụ.
   - PvE: chọn quân X/O và độ khó Easy/Medium/Hard/Asian.
   - Online: chọn quân X/O, nickname, tạo phòng hoặc nhập mã để tham gia.
4. **Hành động:** PvP/PvE có nút **Bắt đầu trận đấu**; Online giữ các nút tạo và tham gia phòng hiện có.

Giá trị cấu hình được giữ khi người chơi đóng/mở lại panel trong cùng một phiên màn hình chính. Các kiểm tra nickname/mã phòng, hiển thị lỗi và trạng thái đang kết nối Online được giữ nguyên.

## 4. Mô hình dữ liệu và tương thích

Thay biến kích thước vuông duy nhất bằng số hàng và số cột. Tất cả logic phụ thuộc vào kích thước bàn dùng đúng chiều tương ứng:

- Khởi tạo mảng bàn cờ là `rows × columns`.
- Vẽ bàn, giới hạn tọa độ, tính kích thước pixel, căn giữa, pan và zoom dùng chiều rộng/cao riêng.
- AI duyệt hàng theo `rows`, cột theo `columns`; kiểm tra thắng và các hàm lân cận tuân theo giới hạn mới.
- Khi tạo phòng Online, lưu bàn rỗng theo kích thước chủ phòng đã chọn. Người tham gia đọc dữ liệu phòng để dùng đúng kích thước đó.

Việc này không thay đổi hiệu ứng, thao tác hoặc bố cục của màn trong trận ngoài khả năng hiển thị bàn không vuông theo cấu hình.

## 5. Thay đổi mã nguồn dự kiến

- **[MODIFY] `lib/main.dart`**
  - Tách phần setup hiện có thành bottom sheet mở từ màn hình chính.
  - Thêm màn hình chính và lối tắt Profile.
  - Thay state/lô-gic `boardSize` bằng `boardRows` và `boardColumns` trên mọi đường đi có liên quan.
  - Giữ nguyên `ProfileScreen` và cấu trúc màn trong trận.
- **[MODIFY] `test/widget_test.dart`**
  - Bổ sung kiểm thử widget phù hợp cho màn hình chính, mở/đóng panel và hai điều khiển kích thước.

Không thay đổi schema Supabase cho tính năng này: board Online hiện đã được lưu dưới dạng mảng hai chiều, do đó kích thước có thể suy ra từ dữ liệu board.

## 6. Xử lý lỗi

- Các giá trị kích thước bị giới hạn từ 20 đến 50 ở UI; không có trạng thái bàn rỗng hoặc chiều không hợp lệ.
- Lỗi tạo/tham gia phòng, nickname trống, mã phòng sai và trạng thái kết nối tiếp tục hiển thị ngay trong panel.
- Khi panel đóng hoặc widget bị dispose trong khi một thao tác bất đồng bộ hoàn tất, chỉ cập nhật state nếu widget còn mounted.

## 7. Kế hoạch xác minh

- Chạy `flutter analyze` và `flutter test`.
- Kiểm tra widget: truy cập Profile từ màn hình chính, mở/đóng panel và thay đổi độc lập chiều rộng/cao.
- Kiểm tra thủ công: PvP và PvE với bàn 20 × 20 và bàn không vuông; tạo phòng Online với bàn không vuông và tham gia từ thiết bị/phiên khác.
- Xác nhận màn trong trận và `ProfileScreen` vẫn giữ UI/hành vi hiện tại.
