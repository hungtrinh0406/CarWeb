# CarWeb v1.3 — Sửa lỗi nút trắng, lệch thanh dock và lỗi không nhận phím trên CarPlay

## Sửa lỗi ở bản v1.3
- Thay toàn bộ `UIButton(type: .system)` trên màn hình CarPlay bằng `CarPlayTouchButton` (`UIView` + `UILabel` + `touchesEnded`) để iOS CarPlay không ép nền trắng che mất chữ trắng và nhận chạm tức thì.
- Căn chỉnh toàn bộ giao diện theo `safeAreaLayoutGuide.leadingAnchor` để không còn bị thanh Dock bên trái của CarPlay che mất nút `◀` và mép trái bàn phím.
- Đồng bộ chữ đang gõ hiển thị trực tiếp lên cả **dòng link trên cùng** lẫn **ô xem trước trên bàn phím**.
