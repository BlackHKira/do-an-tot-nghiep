// lib/models/catalog_item.dart
// Sản phẩm đã ghép tồn kho — dùng cho mọi luồng hiển thị storefront
// (product doc không chứa tồn, tồn nằm ở collection `inventory`).

import 'inventory_stock.dart';
import 'product.dart';

class CatalogItem {
  final Product product;
  final InventoryStock? stock;

  const CatalogItem({required this.product, this.stock});

  /// Số lượng có thể bán = stock_available của `inventory/{productId}`.
  int get stockAvailable => stock?.stockAvailable ?? 0;

  bool get inStock => stockAvailable > 0;

  /// Sắp hết theo ngưỡng tuỳ chỉnh.
  bool isLowStockWith(int threshold) => inStock && stockAvailable <= threshold;

  /// Sắp hết — ngưỡng mặc định dùng cho chip cảnh báo trên product card.
  bool get lowStock => isLowStockWith(5);
}
