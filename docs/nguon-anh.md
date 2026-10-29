# Nguồn ảnh sản phẩm và giấy phép

Ảnh sản phẩm trong `products.image_data` lưu **URL ảnh công khai** (không nhúng
base64) để tài liệu Firestore nhẹ và trang tải nhanh.

## Các nguồn được dùng

| Nguồn | API | Giấy phép | Ghi chú |
|---|---|---|---|
| Wikimedia Commons | `commons.wikimedia.org/w/api.php` | CC BY / CC BY-SA / PD | Ảnh *đúng model thiết bị*, ưu tiên cao nhất |
| Wikipedia | `en.wikipedia.org/w/api.php` (pageimages) | như ảnh gốc trong Commons | Ảnh infobox của bài viết sản phẩm |
| Openverse | `api.openverse.org/v1/images/` | CC BY / CC BY-SA / CC0 | Lọc nguồn `flickr,stocksnap,rawpixel` |
| Unsplash | `images.unsplash.com` | Unsplash License | Chỉ dùng làm **ảnh dự phòng theo danh mục** |

## Quy tắc gán ảnh (do `scripts/assign_verified_images.mjs` thực thi)

1. Tách **mã model** từ tên sản phẩm (ví dụ `Google Pixel 8 128GB` → `google pixel 8`).
2. Ứng viên chỉ được chấp nhận khi:
   - có đủ **mã model** (token chứa số/ký hiệu) trong tên file;
   - độ phủ token ≥ 60%;
   - tên file không chứa từ loại trừ (hộp, logo, cửa hàng, người, phong cảnh…).
3. Mỗi URL chỉ dùng cho **một** sản phẩm → không trùng ảnh.
4. Kiểm tra `HTTP 200` + `content-type: image/*` trước khi ghi Firestore.
5. Sản phẩm không có ảnh model dùng ảnh dự phòng theo danh mục — danh sách này
   được in ra khi chạy để kiểm tra bằng mắt.

## Kiểm chứng bằng mắt

```bash
python scripts/make_contact_sheets.py
```

Sinh ảnh ghép từng danh mục (`sheet_<category>.png`) kèm `index.csv` để đối
chiếu số thứ tự với tên sản phẩm. Ảnh sai được ghi đè trong
`scripts/image_overrides.json` rồi chạy lại script.

## Trích dẫn khi báo cáo

- Wikimedia Commons: ghi tên file + trang `https://commons.wikimedia.org/wiki/File:<tên file>`.
- Openverse/Flickr: ghi tên nhiếp ảnh + nguồn liên kết từ `creator`/`foreign_landing_url`.
- Unsplash: ghi tên nhiếp ảnh + `https://unsplash.com/photos/<id>`.

> Lưu ý: Wikimedia Commons có thể giới hạn tần suất theo IP. Nếu ảnh không hiện
> khi mở nhiều thẻ cùng lúc, dùng `scripts/replace_wikimedia_images.mjs` để đổi
> sang ảnh Flickr tương đương.
