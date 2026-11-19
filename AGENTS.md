# Project Guidelines

## Ngôn ngữ & cấu trúc commit/PR
- Tiêu đề commit và PR: **tiếng Việt có dấu**, dạng `phạm vi: mô tả ngắn`.
- Tiêu đề **ngắn, chỉ nêu cái làm** — không ghi mã UC, không tham chiếu
  prototype, không ghi checklist.
  - Đúng: `feat(catalog): màn chi tiết sản phẩm`
  - Sai: `feat(catalog): màn chi tiết sản phẩm UC-03 theo prototype 5.4 / CW.pd`
- Chi tiết (mã UC, tham chiếu prototype, phạm vi) để ở **commit body và PR body**.
- **Body cũng viết ngắn gọn** — vài dòng, không liệt kê từng chi tiết.
- Tên branch giữ ASCII không dấu (platform + URL routing của go_router/Firestore không chịu ký tự Unicode).
- Lịch sử cũ đã có hậu tố kiểu `(checklist 2.2)` — không viết lại lịch sử đã merge.
- Nhắc lại luật này nếu thấy commit/PR mới viết sai.
- ⚠️ Windows PowerShell 5.1: `Out-File -Encoding utf8` **có ghi BOM**, dính vào
  commit message và file Dart. Ghi file bằng
  `[System.IO.File]::WriteAllText($path, $text, (New-Object System.Text.UTF8Encoding($false)))`.

## GitHub Actions & CI/CD
- Tất cả secrets và variables trong GitHub Actions đều được quản lý trong GitHub Environment: `env`.
- Bất kỳ job nào trong `.github/workflows/` cần truy cập secrets/variables phải khai báo:
  ```yaml
  environment: env
  ```

## Kiểm thử & chạy Flutter
- Được phép chạy các lệnh `flutter analyze`, `flutter test`, và `flutter build` khi cần thiết để kiểm tra cú pháp, xác thực logic và đảm bảo chất lượng mã nguồn trước khi bàn giao.
