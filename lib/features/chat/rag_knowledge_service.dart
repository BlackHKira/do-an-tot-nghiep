// lib/features/chat/rag_knowledge_service.dart
// Dịch vụ tổng hợp tri thức (RAG) cho Trợ lý Mua sắm AI DHHShop:
// Truy xuất dữ liệu sản phẩm trong kho, thông tin cửa hàng, chính sách bán hàng
// và thiết lập rào chắn chủ đề (Domain Guardrails) nghiêm ngặt.

import '../../core/format.dart';
import '../../models/catalog_item.dart';
import '../../models/inventory_stock.dart';
import '../../models/product.dart';
import '../../models/store_settings.dart';
import '../../repositories/catalog_repository.dart';

class RagResult {
  const RagResult({
    required this.contextText,
    required this.items,
    required this.hotline,
  });

  final String contextText;
  final List<CatalogItem> items;
  final String hotline;
}

class RagKnowledgeService {
  const RagKnowledgeService();

  /// Tổng hợp ngữ cảnh tri thức RAG dựa trên câu hỏi của người dùng
  Future<String> buildRagContext({
    required String query,
    required CatalogRepository catalogRepo,
    required StoreSettings? storeSettings,
    int topK = 5,
  }) async {
    final result = await buildRagResult(
      query: query,
      catalogRepo: catalogRepo,
      storeSettings: storeSettings,
      topK: topK,
    );
    return result.contextText;
  }

  /// Tổng hợp đầy đủ ngữ cảnh RAG kèm danh sách sản phẩm khớp (ưu tiên bộ nhớ đệm 0ms).
  Future<RagResult> buildRagResult({
    required String query,
    required CatalogRepository catalogRepo,
    required StoreSettings? storeSettings,
    List<Product>? cachedProducts,
    Map<String, InventoryStock>? cachedStocks,
    int topK = 5,
  }) async {
    final buffer = StringBuffer();
    var matchedItems = <CatalogItem>[];

    // 1. Thông tin định danh & Cửa hàng (ngắn gọn để giảm token xử lý)
    final storeName = storeSettings?.name.isNotEmpty == true
        ? storeSettings!.name
        : 'DHHShop — Smart Electronics';
    final hotline = storeSettings?.phone.isNotEmpty == true
        ? storeSettings!.phone
        : '1900 6868 / 0918433866';
    final address = storeSettings?.address.isNotEmpty == true
        ? storeSettings!.address
        : 'Số 1, Đống Đa, Hà Nội';
    final hours = storeSettings?.openingHours.isNotEmpty == true
        ? storeSettings!.openingHours
        : '08:00 – 20:00 (Hàng ngày)';

    buffer.writeln('CỬA HÀNG: $storeName | Hotline: $hotline | Địa chỉ: $address | Giờ mở cửa: $hours.');
    buffer.writeln('CHÍNH SÁCH: 100% chính hãng VAT; bảo hành 12–24 tháng; đổi 1-1 trong 7 ngày; giao hỏa tốc 24h Hà Nội / 2–3 ngày toàn quốc; miễn phí ship đơn từ 500.000đ (dưới 500k phí 30.000đ); hỗ trợ đồng kiểm; thanh toán COD & VietQR.');
    buffer.writeln();

    // 2. Truy xuất RAG tức thì từ cache bộ nhớ (0ms), chỉ gọi Firestore nếu cache chưa có
    final cleanQuery = query.trim();
    if (cleanQuery.isNotEmpty) {
      try {
        final products = (cachedProducts != null && cachedProducts.isNotEmpty)
            ? cachedProducts
            : await catalogRepo
                .fetchAllProducts(limit: 250)
                .timeout(const Duration(seconds: 3), onTimeout: () => <Product>[]);

        Map<String, InventoryStock> stockMap = cachedStocks ?? <String, InventoryStock>{};
        if (stockMap.isEmpty) {
          try {
            stockMap = await catalogRepo
                .inventoryStream()
                .first
                .timeout(const Duration(seconds: 2), onTimeout: () => <String, InventoryStock>{});
          } catch (_) {}
        }

        matchedItems = _retrieveTopItems(
          query: cleanQuery,
          products: products,
          stockMap: stockMap,
          topK: topK,
        );

        if (matchedItems.isNotEmpty) {
          buffer.writeln('SẢN PHẨM PHÙ HỢP TẠI CỬA HÀNG:');
          for (var i = 0; i < matchedItems.length; i++) {
            final item = matchedItems[i];
            final p = item.product;
            final stockText = item.stockAvailable > 0
                ? 'Còn ${item.stockAvailable}'
                : 'Tạm hết';
            buffer.writeln('${i + 1}. ${p.name} (SKU: ${p.sku} | Nhóm: ${p.categoryId}) — Giá: ${formatPrice(p.price)} — Kho: $stockText');
          }
        } else {
          buffer.writeln('Chưa có sản phẩm khớp trực tiếp với "$cleanQuery".');
        }
      } catch (_) {}
    }

    return RagResult(
      contextText: buffer.toString(),
      items: matchedItems,
      hotline: hotline,
    );
  }

  static const _stopWords = <String>{
    'sp', 'san', 'pham', 'nao', 'la', 'gi', 'co', 'khong', 'ko', 'ben', 'shop',
    'cua', 'hang', 'cho', 'hoi', 'em', 'anh', 'chi', 'minh', 'toi', 'muon',
    'mua', 'can', 'tim', 'tu', 'van', 'bao', 'nhieu', 'tien', 'gia', 'tot',
    'nhat', 'trong', 'hien', 'tai', 'voi', 'va', 'hoac', 'duoi', 'tren', 'tam',
    're', 'dat', 'mac', 'cao', 'thap', 'cap', 'binh', 'dan', 'sinh', 'vien',
    'chay', 'hot', 'ban', 'dt', 'may', 'loai', 'dong', 'nhanh',
    'con', 'nua', 'khac', 'nhung', 'cac', 'mau', 'nhe', 'nha', 'duoc', 'dc',
  };

  static const _abbreviations = <String, String>{
    'ip': 'iphone',
    'ss': 'samsung',
    'mac': 'macbook',
    'lap': 'laptop',
    'mtb': 'may tinh bang',
    'dt': 'dien thoai',
    'mh': 'man hinh',
    'tn': 'tai nghe',
    'dh': 'dong ho',
  };

  /// Mở rộng các từ viết tắt phổ biến (vd: "ip" -> "iphone", "ip15" -> "iphone 15").
  static String _expandQueryAbbreviations(String normQuery) {
    var out = normQuery.replaceAllMapped(
      RegExp(r'(^|[^a-z0-9])ip(\d+)(?=[^a-z0-9]|$)'),
      (m) => '${m.group(1)}iphone ${m.group(2)}',
    );
    for (final entry in _abbreviations.entries) {
      out = out.replaceAllMapped(
        RegExp('(^|[^a-z0-9])${RegExp.escape(entry.key)}(?=[^a-z0-9]|\$)'),
        (m) => '${m.group(1)}${entry.value}',
      );
    }
    return out.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static const _categoryKeywords = <String, List<String>>{
    'dien-thoai': [
      'dien thoai', 'smartphone', 'iphone', 'samsung galaxy', 'redmi',
      'xiaomi', 'oppo', 'vivo', 'realme', 'honor', 'pixel', 'rog phone', 'dt',
    ],
    'laptop': [
      'laptop', 'may tinh xach tay', 'macbook', 'ultrabook', 'thinkbook',
      'vivobook', 'zenbook', 'ideapad', 'inspiron', 'pavilion', 'victus',
      'nitro', 'predator', 'swift', 'xps', 'aspire',
    ],
    'may-tinh-bang': ['may tinh bang', 'tablet', 'ipad', 'matepad', 'tab'],
    'man-hinh': ['man hinh', 'monitor'],
    'am-thanh': ['tai nghe', 'loa', 'am thanh', 'soundbar', 'airpods', 'dac'],
    'smartwatch': [
      'dong ho', 'smartwatch', 'apple watch', 'garmin', 'amazfit', 'coros',
      'band',
    ],
    'camera': [
      'camera', 'may anh', 'webcam', 'gopro', 'osmo', 'insta360', 'tripod',
    ],
    'gaming-gear': [
      'ban phim', 'chuot', 'ghe gaming', 'tay cam', 'ban di chuot',
      'gaming gear',
    ],
    'pc-nguyen-bo': [
      'pc nguyen bo', 'bo pc', 'pc gaming', 'pc van phong', 'pc do hoa',
      'mini pc', 'mac mini', 'mac studio', 'imac', 'all in one', 'pc',
    ],
    'linh-kien-pc': [
      'linh kien', 'cpu', 'vga', 'card man hinh', 'rtx', 'radeon', 'mainboard',
      'nguon', 'tan nhiet', 'vo case', 'ssd', 'hdd', 'ram',
    ],
    'phu-kien': [
      'phu kien', 'cap sac', 'cu sac', 'sac nhanh', 'sac du phong', 'balo',
      'gia do', 'hub', 'but cam ung',
    ],
  };

  static bool _containsWholePhrase(String text, String phrase) {
    final pattern = RegExp('(^|[^a-z0-9])${RegExp.escape(phrase)}(?=[^a-z0-9]|\$)');
    return pattern.hasMatch(text);
  }

  static String? _detectCategoryId(String normQuery) {
    for (final entry in _categoryKeywords.entries) {
      for (final kw in entry.value) {
        if (_containsWholePhrase(normQuery, kw)) {
          return entry.key;
        }
      }
    }
    return null;
  }

  /// Xếp hạng và truy xuất Top-K sản phẩm theo ngữ nghĩa/ý định câu hỏi (RAG Retrieval).
  List<CatalogItem> _retrieveTopItems({
    required String query,
    required List<Product> products,
    required Map<String, InventoryStock> stockMap,
    required int topK,
  }) {
    final available = products.where((p) => p.isAvailable).toList();
    if (available.isEmpty) return const [];

    final normQuery = _expandQueryAbbreviations(
      normalizeSearch(query).replaceAll(RegExp(r'\s+'), ' ').trim(),
    );
    var candidates = available.map((p) => CatalogItem(product: p, stock: stockMap[p.id])).toList();

    // 1. Lọc đúng danh mục nếu câu hỏi nêu rõ loại thiết bị (vd: "dt giá rẻ", "laptop dưới 20 triệu")
    final targetCat = _detectCategoryId(normQuery);
    if (targetCat != null) {
      final catMatches = candidates.where((c) => c.product.categoryId == targetCat).toList();
      if (catMatches.isNotEmpty) {
        candidates = catMatches;
      }
    }

    // 2. Lọc theo trần ngân sách nếu khách hỏi "dưới X triệu" / "dưới X tr"
    final budgetMatch = RegExp(r'duoi\s+(\d+(?:[.,]\d+)?)\s*(?:trieu|tr|m)?').firstMatch(normQuery);
    if (budgetMatch != null) {
      final rawNum = double.tryParse(budgetMatch.group(1)!.replaceAll(',', '.'));
      if (rawNum != null && rawNum > 0) {
        final maxVnd = rawNum < 1000 ? rawNum * 1000000 : rawNum;
        final withinBudget = candidates.where((c) => c.product.price <= maxVnd).toList();
        if (withinBudget.isNotEmpty) {
          candidates = withinBudget;
        }
      }
    }

    final isMostExpensive = normQuery.contains('dat nhat') ||
        normQuery.contains('cao nhat') ||
        normQuery.contains('mac nhat') ||
        normQuery.contains('cao cap nhat');
    final isCheapest = normQuery.contains('re nhat') ||
        normQuery.contains('thap nhat') ||
        normQuery.contains('tiet kiem') ||
        normQuery.contains('gia re') ||
        normQuery.contains('binh dan') ||
        normQuery.contains('sinh vien') ||
        _containsWholePhrase(normQuery, 're');
    final isBestSeller = normQuery.contains('ban chay') ||
        normQuery.contains('pho bien') ||
        normQuery.contains('noi bat') ||
        normQuery.contains('hot nhat') ||
        normQuery.contains('ua chuong');

    // 3. Chấm điểm mức độ khớp từ khóa RAG (dùng nguyên từ với token ngắn <= 3 ký tự)
    final tokens = normQuery
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 2 && !_stopWords.contains(t))
        .toList();

    bool matchToken(String haystack, Set<String> wordSet, String t) {
      if (t.length <= 3) return wordSet.contains(t);
      return haystack.contains(t);
    }

    final scored = <({CatalogItem item, double score})>[];
    for (final item in candidates) {
      final p = item.product;
      final normName = normalizeSearch(p.name);
      final normCat = normalizeSearch(p.categoryId);
      final normSku = normalizeSearch(p.sku);
      final normDesc = p.description != null ? normalizeSearch(p.description!) : '';

      final nameWords = normName.split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty).toSet();
      final catWords = normCat.split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty).toSet();
      final skuWords = normSku.split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty).toSet();
      final descWords = normDesc.split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty).toSet();

      var score = 0.0;
      if (tokens.isNotEmpty) {
        for (final t in tokens) {
          if (matchToken(normName, nameWords, t)) score += 10.0;
          if (matchToken(normCat, catWords, t)) score += 6.0;
          if (matchToken(normSku, skuWords, t)) score += 8.0;
          if (matchToken(normDesc, descWords, t)) score += 2.0;
        }
      }
      if (item.stockAvailable > 0) score += 1.5;
      scored.add((item: item, score: score));
    }

    // Nếu có sản phẩm khớp từ khóa (>= 3.0), ưu tiên nhóm khớp từ khóa
    final hasKeywordHits = tokens.isNotEmpty && scored.any((e) => e.score >= 3.0);
    final pool = hasKeywordHits
        ? scored.where((e) => e.score >= 3.0).toList()
        : scored;

    pool.sort((a, b) {
      if (isMostExpensive) {
        final cmp = b.item.product.price.compareTo(a.item.product.price);
        if (cmp != 0) return cmp;
      }
      if (isCheapest) {
        final cmp = a.item.product.price.compareTo(b.item.product.price);
        if (cmp != 0) return cmp;
      }
      if (hasKeywordHits && a.score != b.score) {
        return b.score.compareTo(a.score);
      }
      if (isBestSeller) {
        final stockCmp = (b.item.stockAvailable > 0 ? 1 : 0)
            .compareTo(a.item.stockAvailable > 0 ? 1 : 0);
        if (stockCmp != 0) return stockCmp;
        return b.item.stockAvailable.compareTo(a.item.stockAvailable);
      }
      return b.score.compareTo(a.score);
    });

    return pool.take(topK).map((e) => e.item).toList();
  }

  /// Tạo câu trả lời dự phòng từ dữ liệu RAG thật khi Gemini API quá tải hoặc mất kết nối.
  static String buildLocalFallbackReply({
    required String query,
    required RagResult rag,
  }) {
    final lower = query.toLowerCase();
    final sb = StringBuffer();

    if (lower.contains('bảo hành') || lower.contains('đổi trả')) {
      sb.writeln('Dạ, chính sách bảo hành & đổi trả tại DHHShop:');
      sb.writeln('• 100% hàng chính hãng, nguyên seal, đầy đủ VAT.');
      sb.writeln('• Bảo hành chính hãng 12 – 24 tháng theo tiêu chuẩn nhà sản xuất.');
      sb.writeln('• Đổi mới 1 - 1 trong vòng 7 ngày đầu nếu sản phẩm lỗi từ nhà sản xuất.');
      sb.write('Anh/chị cần kiểm tra bảo hành sản phẩm nào cứ nhắn em hoặc gọi Hotline ${rag.hotline} nhé!');
      return sb.toString();
    }

    if (lower.contains('giao hàng') || lower.contains('ship') || lower.contains('vận chuyển') || lower.contains('thanh toán') || lower.contains('vietqr')) {
      sb.writeln('Dạ, thông tin giao hàng & thanh toán tại DHHShop:');
      sb.writeln('• Giao hỏa tốc 24h nội thành Hà Nội; toàn quốc 2 – 3 ngày.');
      sb.writeln('• Miễn phí vận chuyển cho đơn từ 500.000đ (đơn dưới 500.000đ phí 30.000đ).');
      sb.writeln('• Hỗ trợ đồng kiểm trước khi nhận, thanh toán COD hoặc chuyển khoản VietQR xác nhận tức thì.');
      sb.write('Nếu cần hỗ trợ đơn gấp, anh/chị gọi Hotline ${rag.hotline} ạ!');
      return sb.toString();
    }

    if (rag.items.isNotEmpty) {
      sb.writeln('Dạ hiện tại hệ thống AI đang hơi quá tải, em gửi nhanh một số sản phẩm nổi bật đang có tại DHHShop để anh/chị tham khảo trước nhé:');
      for (final item in rag.items.take(4)) {
        final p = item.product;
        final stockText = item.stockAvailable > 0
            ? 'Còn ${item.stockAvailable} SP'
            : 'Tạm hết';
        sb.writeln('• ${p.name} — ${formatPrice(p.price)} ($stockText)');
      }
      sb.write('Anh/chị có thể bấm vào thẻ sản phẩm để xem cấu hình chi tiết hoặc liên hệ Hotline ${rag.hotline} để được tư vấn trực tiếp ạ!');
      return sb.toString();
    }

    return 'Dạ hiện kết nối tới Trợ lý AI đang tạm thời gián đoạn. '
        'Anh/chị có thể tìm sản phẩm trực tiếp trên thanh tìm kiếm hoặc gọi Hotline ${rag.hotline} để nhân viên DHHShop hỗ trợ ngay ạ!';
  }

  /// System instruction chứa rào chắn chủ đề (Domain Guardrails) & phong cách trả lời trực tiếp.
  static String buildSystemPrompt({String? customAdminPrompt}) {
    final customPart = (customAdminPrompt != null && customAdminPrompt.trim().isNotEmpty)
        ? '\n\nCHỈ DẪN BỔ SUNG:\n$customAdminPrompt'
        : '';

    return '''
BẠN LÀ: Nhân viên tư vấn bán hàng của DHHShop (siêu thị thiết bị công nghệ & điện tử chính hãng). Xưng "em" hoặc "DHHShop", gọi khách là "anh/chị".

PHONG CÁCH TRẢ LỜI BẮT BUỘC:
- TRẢ LỜI THẲNG VÀO CÂU HỎI NGAY CÂU ĐẦU TIÊN, ngắn gọn, tự nhiên như người bán hàng thực thụ (ví dụ: "Dạ, sản phẩm bán chạy nhất bên em hiện tại là **...** ạ!" hoặc "Dạ, mẫu **...** hiện có giá **...** và đang còn hàng tại shop ạ.").
- TUYỆT ĐỐI KHÔNG nói các câu máy móc như: "dựa trên dữ liệu kho hàng", "dựa vào thông tin được cung cấp", "theo ngữ cảnh", "theo hệ thống", "trong danh sách tìm được".
- Dùng thông tin sản phẩm, giá bán và tồn kho trong ngữ cảnh nội bộ để tư vấn chính xác; tuyệt đối không tự bịa tên sản phẩm hoặc giá bán không có thật.

RÀO CHẮN CHỦ ĐỀ:
- Chỉ tư vấn sản phẩm công nghệ, báo giá, cấu hình và chính sách mua hàng tại DHHShop.
- Nếu khách hỏi ngoài lề (thời tiết, giá xăng, chính trị, nấu ăn, giải toán...), lịch sự từ chối và mời khách xem các sản phẩm công nghệ của shop.
$customPart
''';
  }
}
