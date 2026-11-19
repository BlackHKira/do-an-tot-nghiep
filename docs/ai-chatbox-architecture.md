# Phân tích Yêu cầu & Thiết kế Luồng Giao tiếp AI Chatbox (DHHShop)

Tài liệu này mô tả chi tiết phần phân tích yêu cầu, kiến trúc phần mềm và luồng giao tiếp của **Trợ lý Mua sắm AI (AI Chatbox)** được tích hợp trong ứng dụng bán hàng đa nền tảng **DHHShop**.

---

## 1. Phân tích Yêu cầu Tích hợp AI Chatbox

### 1.1. Yêu cầu Chức năng (Functional Requirements)
| Mã | Yêu cầu | Hiện thực trong hệ thống |
|---|---|---|
| **FR-01** | Tư vấn sản phẩm theo nhu cầu, cấu hình và tầm giá (VD: *"laptop gaming dưới 25 triệu"*, *"máy rẻ nhất"*, *"bán chạy nhất"*). | `RagKnowledgeService._retrieveTopItems` phân tích trần ngân sách (`duoi X trieu`), ý định câu hỏi và chấm điểm khớp tên/SKU/danh mục/mô tả. |
| **FR-02** | Báo giá và kiểm tra tình trạng **tồn kho thực tế** tại thời điểm hỏi. | Đọc đồng bộ `allCatalogProductsProvider` & `inventoryStreamProvider` để đính kèm giá VNĐ và số lượng tồn (`Còn X` / `Tạm hết`) vào ngữ cảnh RAG. |
| **FR-03** | Giải đáp tự động chính sách bán hàng (bảo hành 12–24 tháng, đổi trả 7 ngày, phí giao hàng, thanh toán COD/VietQR). | Nhúng thông tin cửa hàng (`settings/store`) và chính sách chuẩn vào `[NGỮ CẢNH NỘI BỘ]` + `buildLocalFallbackReply`. |
| **FR-04** | Quản trị viên (Admin) cấu hình nóng không cần build lại app. | Lưu tại Firestore `settings/chatbot`: bật/tắt bảo trì (`enabled`), `apiKey`, `model`, `temperature`, `ragTopK`, `systemPrompt` bổ sung. |
| **FR-05** | Hoạt động xuyên suốt trên cả Web & Mobile (Desktop popup panel + Mobile bottom-sheet/screen). | `ChatPanel` ([chat_panel.dart](file:///C:/code/do-an-tot-nghiep/lib/features/chat/chat_panel.dart)), `ChatScreen` ([chat_screen.dart](file:///C:/code/do-an-tot-nghiep/lib/features/chat/chat_screen.dart)), `ChatFab` ([chat_fab.dart](file:///C:/code/do-an-tot-nghiep/lib/features/shell/chat_fab.dart)). |

### 1.2. Yêu cầu Phi chức năng (Non-Functional Requirements)
- **Độ trễ truy xuất dữ liệu 0ms:** Ưu tiên đọc trực tiếp từ bộ nhớ đệm Riverpod (`allCatalogProductsProvider`, `inventoryStreamProvider`), chỉ truy vấn Firestore khi cache chưa sẵn sàng (kèm timeout 2–3 giây).
- **Chống ảo giác (Anti-Hallucination) & Rào chắn chủ đề (Domain Guardrails):** System Prompt bắt buộc AI chỉ tư vấn dựa trên dữ liệu cửa hàng được cung cấp, cấm tự bịa giá/model và lịch sự từ chối các câu hỏi ngoài phạm vi công nghệ/bán hàng.
- **Độ sẵn sàng cao (High Availability):** Hỗ trợ **Multi-Model Failover** (tự động chuyển model khi gặp lỗi `404`, `429`, `503` hoặc timeout 18s) và **Local RAG Fallback** trả lời trực tiếp từ dữ liệu thật nếu toàn bộ API Gemini gián đoạn.
- **An toàn tài chính & bảo mật:** Chatbot chỉ tư vấn thông tin, không tự ý tạo đơn hàng hoặc thanh toán; chỉ dùng header `Content-Type: application/json` khi gọi Gemini REST để tránh treo CORS preflight trên trình duyệt Web.

---

## 2. Kiến trúc Thành phần & Luồng Giao tiếp

### 2.1. Sơ đồ Thành phần (Component Diagram)

```mermaid
flowchart LR
    UI["Giao diện Chat\n(ChatPanel / ChatScreen)"] -->|"send(text) / reset()"| Ctrl["ChatController\n(Riverpod Notifier)"]
    Ctrl -->|"reply(history)"| Svc["GeminiChatService\n(implements ChatService)"]

    Svc -->|"Đọc cấu hình nóng"| Cfg["chatbotSettingsProvider\n(settings/chatbot)"]
    Svc -->|"Đọc thông tin shop"| Store["storeSettingsProvider\n(settings/store)"]
    Svc -->|"Truy xuất ngữ cảnh"| Rag["RagKnowledgeService"]

    Rag -->|"Ưu tiên cache 0ms"| Cache["allCatalogProductsProvider\n& inventoryStreamProvider"]
    Rag -->|"Fallback nếu cache rỗng"| Repo["CatalogRepository\n(Cloud Firestore)"]

    Svc -->|"POST :generateContent"| Gemini["Google Gemini REST API\n(v1beta)"]
    Gemini -.->|"Lỗi 429/503/Timeout"| Fallback["RagKnowledgeService\n.buildLocalFallbackReply()"]
```

### 2.2. Sơ đồ Tuần tự (Sequence Diagram)

```mermaid
sequenceDiagram
    actor User as Khách hàng
    participant UI as ChatPanel / ChatScreen
    participant Ctrl as ChatController
    participant Svc as GeminiChatService
    participant Rag as RagKnowledgeService
    participant Store as Riverpod Cache / Firestore
    participant API as Google Gemini API

    User->>UI: Nhập câu hỏi (VD: "Laptop dưới 25 triệu")
    UI->>Ctrl: send(query)
    Ctrl->>Ctrl: Thêm tin nhắn user, bật isSending = true
    Ctrl->>Svc: reply(history)
    Svc->>Store: Đọc settings/chatbot & settings/store
    alt Chatbot đang tắt (enabled == false)
        Svc-->>Ctrl: Trả thông báo bảo trì + Hotline cửa hàng
    else Chưa có API Key
        Svc-->>Ctrl: Trả hướng dẫn cấu hình GEMINI_API_KEY
    else Đủ điều kiện gọi AI
        Svc->>Rag: buildRagResult(query, cachedProducts, cachedStocks, topK)
        Rag->>Store: Lấy danh sách SP & tồn kho (ưu tiên cache 0ms)
        Rag->>Rag: Lọc trần ngân sách + chấm điểm Top-K
        Rag-->>Svc: RagResult (contextText, matchedItems, hotline)
        Svc->>Svc: Dựng systemInstruction + [NGỮ CẢNH NỘI BỘ] + lịch sử chat
        loop Thử tối đa 3 model ứng viên (Failover)
            Svc->>API: POST /v1beta/models/{model}:generateContent
            alt HTTP 200 OK
                API-->>Svc: Trả văn bản tư vấn
            else HTTP 429 / 503 / 404 / Timeout
                Svc->>Svc: Chuyển sang model dự phòng tiếp theo
            end
        end
        opt Toàn bộ model thất bại
            Svc->>Rag: buildLocalFallbackReply(query, ragResult)
            Rag-->>Svc: Câu trả lời dự phòng từ dữ liệu kho thật
        end
        Svc-->>Ctrl: Chuỗi phản hồi cuối cùng
    end
    Ctrl->>Ctrl: Thêm ChatMessage(bot), tắt isSending = false
    Ctrl-->>UI: Cập nhật danh sách tin nhắn realtime
```

---

## 3. Thiết kế Chi tiết Thuật toán RAG & Prompt

### 3.1. Thuật toán Xếp hạng Top-K (`_retrieveTopItems`)
1. Lọc các sản phẩm đang kinh doanh (`p.isAvailable == true`).
2. Chuẩn hoá câu hỏi về chữ thường không dấu (`normalizeSearch`).
3. **Lọc theo trần ngân sách:** Nếu phát hiện mẫu `duoi <số> trieu|tr|m`, giữ lại các sản phẩm có `price <= maxVnd`.
4. **Chấm điểm từ khoá:**
   - Khớp tên sản phẩm: `+10.0`
   - Khớp mã SKU: `+8.0`
   - Khớp danh mục (`categoryId`): `+6.0`
   - Khớp mô tả (`description`): `+2.0`
   - Sản phẩm còn tồn kho (`stockAvailable > 0`): `+1.5`
5. Sắp xếp theo điểm giảm dần (hoặc theo giá tăng/giảm/tồn kho nếu khách hỏi *"rẻ nhất"*, *"đắt nhất"*, *"bán chạy"*) và lấy `topK` (mặc định `5`) đưa vào ngữ cảnh.

### 3.2. Cấu trúc Payload gửi Google Gemini API
- **`systemInstruction`:** Định danh vai trò nhân viên DHHShop (xưng "em", gọi "anh/chị"), yêu cầu trả lời thẳng vào trọng tâm ngay câu đầu tiên, cấm nói các cụm từ máy móc (*"dựa trên dữ liệu được cung cấp"*), cấm bịa thông số/giá, từ chối câu hỏi ngoài lề, kèm `customAdminPrompt` (nếu có).
- **`contents`:** Lịch sử hội thoại sạch (đã lọc bỏ tin nhắn lỗi/chào mặc định) + lượt hỏi mới nhất được bọc trong cấu trúc:
  ```text
  [NGỮ CẢNH NỘI BỘ]:
  CỬA HÀNG: ... | Hotline: ... | Địa chỉ: ...
  CHÍNH SÁCH: ...
  SẢN PHẨM PHÙ HỢP TẠI CỬA HÀNG:
  1. <Tên SP> (SKU: ... | Nhóm: ...) — Giá: ... — Kho: ...

  [CÂU HỎI CỦA KHÁCH]:
  <Nội dung khách hỏi>
  ```
- **`generationConfig`:** `temperature` (lấy từ `settings/chatbot`), `maxOutputTokens: 1024`, và `thinkingConfig` tối ưu tốc độ (`MINIMAL` cho `flash-lite`, `LOW` cho `3.8/3.7/3.6/2.5`).
