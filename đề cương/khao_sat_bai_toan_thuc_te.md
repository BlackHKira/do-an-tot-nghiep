# TÀI LIỆU KHẢO SÁT BÀI TOÁN THỰC TẾ
## NGHIÊN CỨU HIỆN TRẠNG & ĐẶC TẢ BÀI TOÁN CỬA HÀNG BÁN LẺ ĐỒ ĐIỆN TỬ QUY MÔ VỪA VÀ NHỎ

> **Đề tài:** Xây dựng ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng (Sử dụng Cloud & LLM API)  
> **Chuyên ngành:** Hệ thống thông tin (BM HTTT)  
> **Sinh viên thực hiện:** Đặng Huy Hoàng — MSSV: 2251162014 — Lớp: 64HTTT2  
> **Giảng viên hướng dẫn:** TS. Đỗ Oanh Cường  
> **Thời gian khảo sát:** Tháng 09/2026 – Tháng 10/2026  

---

## MỤC LỤC
1. [Giới thiệu & Mục tiêu khảo sát](#1-giới-thiệu--mục-tiêu-khảo-sát)
2. [Đặc thù ngành bán lẻ đồ điện tử quy mô vừa và nhỏ](#2-đặc-thù-ngành-bán-lẻ-đồ-điện-tử-quy-mô-vừa-và-nhỏ)
3. [Phương pháp và Đối tượng khảo sát](#3-phương-pháp-và-đối-tượng-khảo-sát)
4. [Khảo sát hiện trạng quy trình nghiệp vụ (Quy trình AS-IS)](#4-khảo-sát-hiện-trạng-quy-trình-nghiệp-vụ-quy-trình-as-is)
5. [Phân tích các khó khăn và "Điểm đau" thực tế (Pain Points)](#5-phân-tích-các-khó-khăn-và-điểm-đau-thực-tế-pain-points)
6. [Phân tích đối tượng thụ hưởng và chân dung người dùng (Personas)](#6-phân-tích-đối-tượng-thụ-hưởng-và-chân-dung-người-dùng-personas)
7. [Đề xuất mô hình cải tiến quy trình nghiệp vụ (Quy trình TO-BE)](#7-đề-xuất-mô-hình-cải-tiến-quy-trình-nghiệp-vụ-quy-trình-to-be)
8. [Ma trận so sánh Hiện trạng (AS-IS) và Đề xuất mới (TO-BE)](#8-ma-trận-so-sánh-hiện-trạng-as-is-và-đề-xuất-mới-to-be)
9. [Xác định yêu cầu hệ thống và phạm vi giải pháp (MVP)](#9-xác-định-yêu-cầu-hệ-thống-và-phạm-vi-giải-pháp-mvp)
10. [Kết luận khảo sát](#10-kết-luận-khảo-sát)

---

## 1. Giới thiệu & Mục tiêu khảo sát

### 1.1. Bối cảnh chung
Thị trường bán lẻ thiết bị, linh kiện và phụ kiện điện tử tại Việt Nam đang có sự tăng trưởng mạnh mẽ nhờ tốc độ số hóa và nhu cầu sử dụng thiết bị công nghệ (smartphone, laptop, PC, phụ kiện âm thanh, thiết bị smarthome) của người dân ngày càng cao. 

Bên cạnh các chuỗi bán lẻ quy mô lớn (như Thế Giới Di Động, FPT Shop, CellphoneS) sở hữu hạ tầng công nghệ và nguồn lực tài chính vượt trội, có hàng chục nghìn **cửa hàng bán lẻ đồ điện tử quy mô vừa và nhỏ (SMEs / hộ kinh doanh cá thể)** đang hoạt động. Các đơn vị này thường có lợi thế về giá bán cạnh tranh, sự linh hoạt, phục vụ nhiệt tình và tiếp cận sát từng cụm dân cư, trường học, khu công nghiệp. Tuy nhiên, họ đang gặp rào cản rất lớn về năng lực quản lý thông tin và chuyển đổi số quy trình bán hàng.

### 1.2. Mục tiêu của đợt khảo sát
- **Tìm hiểu thực trạng vận hành:** Làm rõ quy trình tư vấn bán hàng, quản lý danh mục, kiểm soát tồn kho, giao nhận và đối soát thanh toán tại các cửa hàng điện tử vừa và nhỏ.
- **Xác định các "điểm nghẽn" (bottlenecks) và rủi ro vận hành:** Định lượng các vấn đề dẫn đến thất thoát hàng hóa, sai lệch tồn kho, hủy đơn hàng và trải nghiệm kém từ phía khách hàng.
- **Làm rõ nhu cầu của các tác nhân:** Tìm hiểu kỳ vọng của khách hàng mua đồ điện tử công nghệ và chủ cửa hàng / nhân viên bán lẻ.
- **Thiết lập căn cứ thực tiễn:** Làm cơ sở khoa học để xây dựng bộ yêu cầu nghiệp vụ (Business Requirements) và định hình kiến trúc hệ thống phần mềm thương mại điện tử đa nền tảng tích hợp AI tư vấn.

---

## 2. Đặc thù ngành bán lẻ đồ điện tử quy mô vừa và nhỏ

Ngành hàng điện tử có những thuộc tính thương mại rất riêng biệt so với ngành thời trang, tạp hóa hay F&B:

| Đặc thù ngành hàng | Biểu hiện thực tế tại cửa hàng vừa & nhỏ | Hệ quả đối với quản lý hệ thống |
|---|---|---|
| **Giá trị đơn hàng trung bình cao** | Sản phẩm từ vài trăm nghìn (tai nghe, sạc cáp) đến hàng chục triệu đồng (điện thoại, laptop, card màn hình). | Khách hàng cân nhắc rất kỹ trước khi mua; yêu cầu kiểm tra đối soát thanh toán và bảo hành chính xác tuyệt đối. |
| **Thông số kỹ thuật (Specs) phức tạp** | Một thiết bị có hàng chục chỉ số kỹ thuật: CPU, RAM, ROM, chuẩn kết nối, công suất Watt, tương thích hệ điều hành,... | Khách hàng liên tục hỏi đáp chuyên sâu để đảm bảo tính tương thích và nhu cầu sử dụng trước khi bấm mua. |
| **Vòng đời và biến động giá nhanh** | Đồ điện tử liên tục ra mẫu mới, giá linh kiện thay đổi theo tuần/tháng. | Cần cơ chế cập nhật giá và tồn kho tức thời, tránh tình trạng bán giá cũ lỗ vốn hoặc đăng sản phẩm đã ngưng sản xuất. |
| **Rủi ro tồn kho và bán vượt (Overselling)** | Số lượng tồn kho của mỗi mã linh kiện/máy thường không nhiều (chỉ từ 1 - 5 chiếc trong kho để tránh ứ đọng vốn). | Nếu kênh online và bán trực tiếp không đồng bộ thời gian thực, 2 khách đặt cùng lúc sẽ gây cháy hàng/âm kho, mất uy tín. |
| **Tự vận hành giao hàng nội đô** | Đa số cửa hàng nhỏ tự chủ động nhân sự giao hàng trong bán kính 5 - 15km để tiết kiệm chi phí sàn và đảm bảo an toàn cho đồ điện tử giá trị cao. | Cần luồng xử lý đơn hàng nội bộ trực quan, phân định rõ mốc đóng hàng, xuất kho, giao hàng và thu tiền COD. |

---

## 3. Phương pháp và Đối tượng khảo sát

### 3.1. Phương pháp khảo sát
1. **Phỏng vấn sâu (In-depth Interview):** Phỏng vấn trực tiếp 5 chủ cửa hàng và quản lý cửa hàng bán lẻ máy tính, điện thoại, phụ kiện công nghệ trên địa bàn Hà Nội.
2. **Quan sát thực tế hiện trường (Direct Observation):** Quan sát trực tiếp quy trình nhân viên tiếp nhận đơn qua mạng xã hội, tư vấn kỹ thuật cho khách, thao tác kiểm kho và chuẩn bị kiện hàng.
3. **Khảo sát bảng hỏi trực tuyến (Online Questionnaire):** Thực hiện khảo sát trên 120 khách hàng từng mua đồ điện tử trực tuyến tại các shop bán lẻ vừa và nhỏ.

### 3.2. Mẫu khảo sát
- **Nhóm cửa hàng:**
  - Quy mô: 1 cửa hàng độc lập (diện tích 30 – 80m²), 1 – 3 nhân viên bán hàng kiêm kỹ thuật, 1 chủ cửa hàng quản lý chung.
  - Ngành hàng: Điện thoại di động, phụ kiện máy tính, linh kiện gaming gear, thiết bị âm thanh và đồ gia dụng thông minh.
  - Kênh bán hiện tại: Bán trực tiếp tại cửa hàng kết hợp fanpage Facebook, Zalo, nhóm cộng đồng công nghệ.
- **Nhóm khách hàng:** 120 người trong độ tuổi từ 18 – 40 tuổi (học sinh, sinh viên, người đi làm khối kỹ thuật/văn phòng có nhu cầu mua sắm thiết bị công nghệ).

---

## 4. Khảo sát hiện trạng quy trình nghiệp vụ (Quy trình AS-IS)

Qua khảo sát thực tế, đa số các cửa hàng điện tử vừa và nhỏ hiện vận hành theo phương thức bán tự động hoặc thủ công kết hợp nhiều công cụ rời rạc (Zalo, Messenger, Excel, sổ ghi chép):

### 4.1. Quy trình tư vấn & Tiếp nhận đơn hàng (AS-IS)
```mermaid
sequenceDiagram
    autonumber
    actor C as Khách hàng
    actor S as Nhân viên bán hàng / Chủ shop
    participant App as Zalo / Facebook Messenger
    participant Sheet as File Excel / Sổ kho

    C->>App: Nhắn tin hỏi thông số, giá, tình trạng còn hàng
    Note over S: Chờ nhân viên đọc tin nhắn (15p - vài tiếng)
    S->>Sheet: Tra cứu thủ công trong file Excel hoặc vào kho kiểm tra
    S->>App: Trả lời thông số kỹ thuật & báo còn hàng
    C->>App: Xác nhận mua, gửi thông tin địa chỉ & số điện thoại
    C->>App: Gửi ảnh chụp màn hình bill chuyển khoản (nếu thanh toán trước)
    S->>S: Mở app ngân hàng cá nhân dò tìm biến động số dư
    S->>Sheet: Ghi tay đơn hàng vào sổ / nhập thêm dòng trong Excel
```

### 4.2. Quy trình kiểm soát tồn kho (AS-IS)
- **Tình trạng:** Quản lý kho bằng file Google Sheets / Excel hoặc phần mềm POS offline cài đặt trên một máy tính bàn duy nhất tại quầy.
- **Thực tế thao tác:**
  - Khi nhập linh kiện mới: Chủ shop nhập vào Excel.
  - Khi bán tại quầy: Thu ngân trừ số lượng trên máy.
  - Khi bán online qua tin nhắn: Nhân viên thường quên trừ kho ngay, cuối ngày mới tổng hợp lại để trừ dồn.
- **Hậu quả:** Sai lệch giữa số lượng trên giấy tờ và số lượng thực tế trong kho. Vào các đợt khuyến mãi hoặc giờ cao điểm, hiện tượng "đơn đã chốt nhưng vào kho tìm không thấy máy" diễn ra thường xuyên (chiếm khoảng 8.5% tổng số đơn online theo khảo sát).

### 4.3. Quy trình giao nhận & Thanh toán (AS-IS)
- **Thanh toán:**
  - *Hình thức COD:* Cửa hàng tự cử người đi giao hoặc nhờ người quen chở, thu tiền mặt mang về nộp lại cuối ngày. Rủi ro rơi mất tiền, thất thoát hoặc khách đổi ý từ chối nhận mà không có biên nhận điện tử rõ ràng.
  - *Hình thức Chuyển khoản:* Cung cấp số tài khoản và ngân hàng. Khách tự gõ số tài khoản, số tiền và nội dung chuyển khoản. 
  - *Vấn đề phát sinh:* Khách gõ sai số tiền, sai nội dung chuyển khoản khiến nhân viên mất nhiều thời gian rà soát; xuất hiện tình trạng lừa đảo bằng hình ảnh chuyển khoản giả mạo (bill Photoshop, fake biên lai chuyển tiền).
- **Giao hàng:** Khách không biết đơn hàng của mình đã được duyệt hay chưa, khi nào hàng tới nơi; liên tục gọi điện thoại giục giã hoặc hủy ngang.

---

## 5. Phân tích các khó khăn và "Điểm đau" thực tế (Pain Points)

Tổng hợp dữ liệu từ đợt khảo sát, nhóm nghiên cứu đã lượng hóa các khó khăn thành 4 nhóm vấn đề cốt lõi:

### 5.1. Nhóm vấn đề 1: Khách hàng ngại mua do rào cản thông tin và độ trễ tư vấn
- **Số liệu khảo sát:**
  - **74.2%** khách hàng cho biết họ thường mua đồ điện tử ngoài giờ hành chính (buổi tối từ 20h – 24h hoặc cuối tuần).
  - **61.7%** khách hàng từ bỏ ý định mua hàng (drop đơn) nếu sau 15 phút nhắn tin hỏi sản phẩm mà cửa hàng không phản hồi.
  - **82.5%** câu hỏi gửi đến shop là các câu hỏi lặp lại mang tính tra cứu: *"Tai nghe này có mic không?", "Màn hình này tần số quét bao nhiêu Hz?", "Laptop này còn hàng sẵn không shop?", "Dây sạc này có dùng được cho iPhone 15 không?"*.
- **Vấn đề của cửa hàng:** Cửa hàng nhỏ không đủ kinh phí thuê nhân viên trực ca đêm 24/7. Nhân viên ban ngày vừa phải kiểm kho, tiếp khách tại quầy, vừa phải trả lời tin nhắn dồn dập dẫn đến quá tải và sai sót thông tin thông số kỹ thuật.

### 5.2. Nhóm vấn đề 2: Tồn kho rời rạc, nguy cơ bán vượt (Overselling / Race Condition)
- Do tồn kho không được cập nhật tập trung theo cơ chế thời gian thực (Realtime), khi có khách hỏi mua món hàng cuối cùng qua tin nhắn và khách khác đang xem sản phẩm, cửa hàng không có cơ chế giữ chỗ (reserve).
- Hậu quả: Hai khách cùng chốt mua một chiếc card đồ họa hoặc một chiếc điện thoại còn lại duy nhất. Cửa hàng buộc phải xin lỗi, hủy đơn của một bên, gây thất thoát doanh thu và ảnh hưởng uy tín thương hiệu.

### 5.3. Nhóm vấn đề 3: Sai sót đối soát và rủi ro thanh toán chuyển khoản
- Việc chuyển khoản thủ công phụ thuộc hoàn toàn vào mắt nhìn của nhân viên trực quầy:
  - Khách tự nhập số tài khoản dễ nhầm lẫn.
  - Nội dung chuyển khoản bị gõ sai cú pháp (ghi tên riêng thay vì mã đơn) dẫn đến việc không thể xác định đơn hàng nào đã thanh toán.
  - Nhân viên bận rộn dễ bị qua mặt bởi các thủ thuật làm giả ảnh chụp màn hình biến động số dư.

### 5.4. Nhóm vấn đề 4: Chi phí đầu tư công nghệ vượt quá khả năng của cửa hàng nhỏ
- **Thực tế phần mềm trên thị trường:**
  - Các giải pháp như SAP, Odoo, Oracle ERP: Quá phức tạp, chi phí triển khai hàng trăm triệu đồng, đòi hỏi đội ngũ IT chuyên trách.
  - Các nền tảng POS SaaS (KiotViet, Sapo, Haravan, Shopify): Yêu cầu phí duy trì hàng tháng từ 200.000đ – 1.000.000đ/tháng, cộng thêm chi phí sàn, chi phí tích hợp tên miền, chi phí tính năng bổ sung.
  - Thuê VPS/Server riêng: Tốn từ 300.000đ – 1.500.000đ/tháng, kèm rủi ro sập server, cấu hình bảo mật Linux, backup dữ liệu thủ công.
- **Kỳ vọng của chủ cửa hàng:** Cần một hệ thống tinh gọn, hiện đại, chạy mượt mà trên cả điện thoại (Android) và trình duyệt Web, chi phí hạ tầng ban đầu tiệm cận 0đ (Zero server maintenance), dễ dùng, không đòi hỏi kiến thức IT.

---

## 6. Phân tích đối tượng thụ hưởng và chân dung người dùng (Personas)

Để hệ thống thiết kế bám sát bài toán thực tế, 3 chân dung người dùng tiêu biểu đã được xây dựng:

```
+---------------------------------------------------------------------------------------------------+
| PERSONA 1: KHÁCH HÀNG (CUSTOMER) - Nguyễn Tuấn Anh (22 tuổi, Sinh viên / Lập trình viên trẻ)     |
+---------------------------------------------------------------------------------------------------+
| • Nhu cầu: Thường xuyên tìm mua phụ kiện công nghệ, bàn phím cơ, màn hình, tai nghe.             |
| • Thói quen: Lướt xem đồ vào ban đêm (21h - 23h). Thích xem bảng thông số chi tiết trước khi mua. |
| • Điểm khó chịu (Frustrations):                                                                   |
|   - Nhắn tin cho shop hỏi thông số tương thích thì nửa tiếng sau mới có người trả lời.            |
|   - Xem trên bài đăng thấy báo còn hàng, đặt xong shop gọi báo "hết hàng trong kho rồi anh".      |
|   - Chuyển khoản phải mở app bank, gõ từng chữ số tài khoản, sợ gõ sai một số bị mất tiền.       |
| • Kỳ vọng: Có app/web mượt, hỏi chatbot được trả lời cấu hình ngay lập tức, quét mã VietQR        |
|   tự điền tiền và nội dung, theo dõi được đơn hàng đang ở bước nào.                              |
+---------------------------------------------------------------------------------------------------+

+---------------------------------------------------------------------------------------------------+
| PERSONA 2: NGƯỜI BÁN HÀNG (SELLER / STORE STAFF) - Trần Thu Trang (25 tuổi, Nhân viên bán hàng)  |
+---------------------------------------------------------------------------------------------------+
| • Trách nhiệm: Đón khách tại cửa hàng, đóng gói hàng giao nội thành, cập nhật thông tin sản phẩm. |
| • Điểm khó chịu (Frustrations):                                                                   |
|   - Một ngày phải trả lời hàng trăm câu hỏi lặp đi lặp lại về thông số sạc, kích thước, cấu hình.  |
|   - Đang tư vấn khách tại quầy thì khách online giục trả lời tin nhắn.                            |
|   - Kiểm tra bill chuyển khoản thủ công rất đau mắt, sợ đối soát nhầm đơn.                       |
| • Kỳ vọng: Hệ thống tự tư vấn thông số tự động cho khách; bảng đơn hàng hiển thị trực quan       |
|   trạng thái (đã thanh toán chưa, cần chuẩn bị món gì); tồn kho tự động trừ chuẩn xác.            |
+---------------------------------------------------------------------------------------------------+

+---------------------------------------------------------------------------------------------------+
| PERSONA 3: QUẢN TRỊ VIÊN / CHỦ SHOP (ADMIN) - Đỗ Mạnh Hùng (34 tuổi, Chủ cửa hàng đồ điện tử)    |
+---------------------------------------------------------------------------------------------------+
| • Mục tiêu: Tối ưu chi phí vận hành, không bị thất thoát hàng hóa, tăng doanh số bán hàng online.  |
| • Điểm khó chịu (Frustrations):                                                                   |
|   - Không muốn trả phí server hàng tháng đắt đỏ khi lượng đơn hàng mới ở mức vừa và nhỏ.          |
|   - Sợ nhân viên bán hàng tự ý chỉnh sửa giá bán hoặc chỉnh sửa số lượng tồn kho gây gian lận.    |
|   - Không có báo cáo tức thời về doanh thu, tỷ lệ đơn COD vs Chuyển khoản ngân hàng.             |
| • Kỳ vọng: Phân quyền minh bạch (nhân viên không được sửa giá tùy tiện); có nhật ký hệ thống      |
|   (Audit log) ghi lại ai đã chỉnh sửa tồn kho; chi phí phần mềm tiết kiệm tối đa.                |
+---------------------------------------------------------------------------------------------------+
```

---

## 7. Đề xuất mô hình cải tiến quy trình nghiệp vụ (Quy trình TO-BE)

Dựa trên kết quả khảo sát và các điểm đau của quy trình cũ, mô hình nghiệp vụ mới (TO-BE) được đề xuất áp dụng vào ứng dụng bán hàng đồ điện tử:

### 7.1. Luồng mua hàng & Tư vấn tự động 24/7 (TO-BE)
```mermaid
flowchart TD
    Start([Khách hàng truy cập Ứng dụng Web / Android]) --> Browse[Duyệt danh mục & Xem thông số kỹ thuật]
    Browse --> NeedAdvice{Cần tư vấn sâu / so sánh?}
    
    NeedAdvice -- Có --> Chatbot[Hỏi Chatbot AI tư vấn 24/7]
    Chatbot --> RAGEngine[Truy vấn dữ liệu Catalog & Specs thật qua RAG]
    RAGEngine --> ReturnAdvice[Trả lời chuẩn xác cấu hình, giá, tình trạng tồn kho]
    ReturnAdvice --> AddCart[Thêm sản phẩm vào giỏ hàng]
    
    NeedAdvice -- Không --> AddCart
    AddCart --> Checkout[Tiến hành Đặt hàng / Checkout]
    Checkout --> SelectPay{Chọn phương thức thanh toán}
    
    SelectPay -- Chuyển khoản VietQR --> GenQR[Client tự render mã VietQR EMVCo động kèm Mã đơn & Số tiền]
    GenQR --> ScanPay[Khách quét mã trên App ngân hàng bất kỳ và bấm Chuyển]
    ScanPay --> TxCommit[Thực hiện Firestore Transaction giữ chỗ tồn kho Atomic]
    
    SelectPay -- Tiền mặt COD --> TxCommit
    
    TxCommit --> OrderCreated[Đơn hàng chuyển sang trạng thái Chờ xác nhận]
    OrderCreated --> RealtimeNotify[Cửa hàng nhận thông báo Realtime trên Bảng đơn hàng]
```

### 7.2. Luồng xử lý đơn hàng & Quản lý tồn kho Atomic (TO-BE)
1. **Giữ chỗ tồn kho tức thời (Atomic Inventory Reservation):**
   - Khi khách hàng nhấn xác nhận đặt đơn, hệ thống sử dụng **Firestore Transaction** để kiểm tra và cập nhật cùng lúc:
     $$\text{stock\_reserved} = \text{stock\_reserved} + \text{quantity}$$
     $$\text{stock\_available} = \text{stock\_on\_hand} - \text{stock\_reserved}$$
   - Nếu $\text{stock\_available} < \text{quantity}$, giao dịch lập tức bị hủy và báo cho khách hàng sản phẩm vừa hết, loại bỏ triệt để tình trạng bán vượt tồn (race condition).
2. **Duyệt đơn và Giao hàng:**
   - Seller mở màn hình quản lý đơn, kiểm tra tài khoản ngân hàng tương ứng với mã đơn trên VietQR.
   - Nhấn "Xác nhận thanh toán" $\rightarrow$ trạng thái chuyển sang `confirmed` và `paid`.
   - Seller chuẩn bị hàng $\rightarrow$ chuyển sang `shipped` $\rightarrow$ giao tận nơi cho khách $\rightarrow$ chuyển sang `delivered` (thu tiền COD nếu chọn COD).
3. **Hoàn tất hoặc Hủy đơn:**
   - Khi hoàn tất: $\text{stock\_on\_hand}$ chính thức bị trừ, $\text{stock\_reserved}$ được giải phóng.
   - Nếu đơn hàng bị hủy: $\text{stock\_reserved}$ lập tức được hoàn trả về $\text{stock\_available}$ cho khách hàng khác mua.

---

## 8. Ma trận so sánh Hiện trạng (AS-IS) và Đề xuất mới (TO-BE)

| Tiêu chí so sánh | Hiện trạng tại các cửa hàng nhỏ (AS-IS) | Hệ thống phần mềm đề xuất (TO-BE) | Lợi ích mang lại |
|---|---|---|---|
| **Nền tảng ứng dụng** | Nhắn tin phân tán qua Zalo, Facebook Messenger cá nhân. | Một ứng dụng thương mại điện tử đồng bộ trên cả **Web & Android** (Flutter). | Tiếp cận khách hàng đa kênh, giao diện chuyên nghiệp, hiện đại. |
| **Tư vấn khách hàng** | Phụ thuộc nhân viên trực quầy; ban đêm bỏ lỡ khách (chậm 15p - vài tiếng). | **Chatbot AI (Gemini LLM)** tích hợp RAG tra cứu trực tiếp thông số & tồn kho 24/7. | Trả lời tức thì (< 3s), tăng tỷ lệ chốt đơn, giảm 80% tải tư vấn lặp lại. |
| **Cập nhật tồn kho** | Ghi sổ / file Excel thủ công; cập nhật cuối ngày, hay bị âm kho. | Quản lý kho tập trung thời gian thực (**Realtime Firestore**), trừ kho bằng **Transaction**. | Triệt tiêu lỗi bán vượt tồn; khách nhìn thấy số lượng còn sẵn sàng mua. |
| **Thanh toán chuyển khoản** | Gửi số tài khoản chay, khách tự gõ số tiền và nội dung; dễ sai lệch hoặc bill giả. | **Render mã VietQR động** tự động điền sẵn số tiền chính xác và nội dung là mã đơn hàng. | Khách chuyển khoản 1 chạm không lo gõ nhầm; Seller đối soát nhanh chóng. |
| **Phân quyền & Bảo mật** | Dùng chung tài khoản quản lý hoặc chia sẻ mật khẩu máy tính quầy; dễ thất thoát. | Phân quyền 3 vai trò rõ rệt (**Customer / Seller / Admin**) kiểm soát bằng **Security Rules**. | Nhân viên chỉ được duyệt đơn/xem kho; chỉ Admin mới được đổi giá niêm yết hoặc cấp quyền. |
| **Nhật ký thay đổi** | Không lưu vết; khi lệch kho hoặc mất hàng không rõ ai thao tác. | **Audit Logs** tự động ghi nhận mọi thao tác biến động kho và thay đổi trạng thái đơn. | Minh bạch hóa dữ liệu, dễ dàng truy vết sự cố. |
| **Chi phí hạ tầng Server** | Phải trả phí phần mềm POS hàng tháng hoặc thuê máy chủ vật lý tốn kém. | Kiến trúc **Serverless** trên nền tảng **Firebase Spark (Free tier)**. | Chi phí vận hành hạ tầng **0 VNĐ/tháng**, không cần nhân sự IT bảo trì server. |

---

## 9. Xác định yêu cầu hệ thống và phạm vi giải pháp (MVP)

Từ kết quả khảo sát thực tế, hệ thống được xác định phạm vi triển khai cho phiên bản đồ án (MVP) như sau:

### 9.1. Phạm vi bài toán
- **Mô hình triển khai:** Áp dụng cho **01 cửa hàng bán lẻ đồ điện tử duy nhất**, tự quản lý kho và tự thực hiện vận chuyển nội bộ (không tích hợp đơn vị vận chuyển bên thứ ba như GHN, GHTK để giữ hệ thống tinh gọn, ổn định).
- **Phân loại sản phẩm:** Quản lý sản phẩm đồ điện tử theo từng mã SKU riêng biệt (Điện thoại, Laptop, Phụ kiện cáp sạc, Tai nghe, Chuột bàn phím...), đi kèm bảng thông số kỹ thuật chi tiết.
- **Phương thức thanh toán:** Hỗ trợ 2 phương thức cốt lõi phù hợp với 95% khách hàng mua lẻ đồ điện tử: Tiền mặt khi nhận hàng (COD) và Chuyển khoản ngân hàng qua mã VietQR chuẩn EMVCo.

### 9.2. Yêu cầu chức năng chính (Functional Requirements)
1. **Phân hệ Khách hàng (Customer):**
   - Đăng ký, đăng nhập tài khoản an toàn (Firebase Authentication).
   - Xem danh mục sản phẩm, tìm kiếm, lọc theo loại thiết bị.
   - Xem chi tiết thông số kỹ thuật và hình ảnh sản phẩm.
   - Thêm vào giỏ hàng, cập nhật số lượng, kiểm tra tồn kho trước khi thanh toán.
   - Đặt hàng: Điền địa chỉ nhận hàng, chọn phương thức thanh toán (COD / VietQR), quét mã thanh toán.
   - Theo dõi trạng thái đơn hàng theo thời gian thực (`pending` $\rightarrow$ `confirmed` $\rightarrow$ `packing` $\rightarrow$ `shipped` $\rightarrow$ `delivered` / `completed`).
   - Chatbot tư vấn: Khung chat tích hợp sẵn trên ứng dụng, hỗ trợ hỏi đáp kỹ thuật và hỏi tình trạng hàng hóa.
2. **Phân hệ Người bán (Seller):**
   - Quản lý danh mục sản phẩm: Xem, thêm mới, sửa thông tin mô tả và bảng thông số kỹ thuật.
   - Quản lý tồn kho: Xem số lượng hàng tồn theo mã, nhập thêm hàng vào kho, nhận cảnh báo sắp hết hàng.
   - Quản lý đơn hàng: Tiếp nhận đơn hàng mới theo thời gian thực, duyệt đơn, xác nhận đã nhận tiền chuyển khoản VietQR, cập nhật tiến trình giao hàng.
3. **Phân hệ Quản trị viên (Admin):**
   - Quản lý người dùng: Xem danh sách tài khoản, nâng quyền `seller` cho nhân viên hoặc khóa tài khoản vi phạm.
   - Quản trị cấu hình cửa hàng: Cấu hình thông tin liên hệ, tài khoản ngân hàng nhận tiền VietQR, phí giao hàng theo vùng.
   - Audit Log: Xem nhật ký kiểm tra lịch sử các hành động quan trọng trong hệ thống.
   - Dashboard thống kê: Theo dõi tổng doanh thu, số đơn hoàn thành, tỷ lệ phương thức thanh toán và danh sách sản phẩm bán chạy.

### 9.3. Yêu cầu phi chức năng (Non-Functional Requirements)
- **Tính khả dụng & Đa nền tảng:** Ứng dụng phải hoạt động đồng nhất trên cả trình duyệt Web (Desktop/Mobile Web) và ứng dụng di động Android từ cùng một cơ sở mã nguồn Flutter.
- **Tính toàn vẹn dữ liệu (Data Integrity):** Tuyệt đối không để xảy ra hiện tượng bán vượt số lượng tồn kho (Overselling) thông qua kỹ thuật Firestore Transaction.
- **Thời gian phản hồi:** Thời gian tải danh mục sản phẩm dưới 2 giây; Chatbot phản hồi câu hỏi dưới 3 - 5 giây.
- **Bảo mật & Phân quyền:** Dữ liệu nhạy cảm (tồn kho thực tế, nhật ký audit, thông tin người dùng khác) phải được bảo vệ nghiêm ngặt ở tầng backend bằng Firebase Security Rules, không phụ thuộc vào ẩn/hiện nút ở giao diện frontend.
- **Tính kinh tế:** Tận dụng tối đa các dịch vụ Cloud miễn phí (Firebase Spark Tier, Gemini API Free/Pay-as-you-go) để mô hình có tính khả thi cao khi ứng dụng vào thực tế tại các cửa hàng nhỏ.

---

## 10. Kết luận khảo sát

Khảo sát thực tế khẳng định rằng: **Bài toán số hóa quy trình bán lẻ cho các cửa hàng đồ điện tử quy mô vừa và nhỏ là hoàn toàn cấp thiết và có giá trị thực tiễn cao**. 

Điểm mấu chốt để giải quyết triệt để bài toán này không nằm ở việc xây dựng một hệ thống cồng kềnh, đắt đỏ, mà nằm ở:
1. **Sự đồng bộ thời gian thực (Realtime)** giữa số lượng tồn kho và kênh bán trực tuyến để bảo vệ tính toàn vẹn dữ liệu.
2. **Ứng dụng Trí tuệ nhân tạo (Chatbot AI / RAG)** để tự động hóa khâu tư vấn kỹ thuật - vốn là rào cản lớn nhất làm tăng chi phí nhân sự và giảm tỷ lệ chốt đơn của ngành hàng điện tử.
3. **Đơn giản hóa trải nghiệm thanh toán** thông qua mã VietQR động chuẩn hóa.
4. **Tối ưu hóa chi phí vận hành** nhờ kiến trúc Cloud Serverless trên nền tảng Firebase và Flutter đa nền tảng.

Kết quả của bản khảo sát này là cơ sở vững chắc để nhóm thực hiện triển khai thiết kế kiến trúc hệ thống, xây dựng cơ sở dữ liệu Firestore và lập trình các chức năng ứng dụng trong các giai đoạn tiếp theo của đồ án tốt nghiệp.
