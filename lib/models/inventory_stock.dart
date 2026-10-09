// lib/models/inventory_stock.dart
// Tồn kho — map collection `inventory/{productId}` (api-spec §3.3).
// docID = productId. Bất biến: stock_available == stock_on_hand - stock_reserved.

class InventoryStock {
  final String productId;
  final int stockOnHand;
  final int stockReserved;
  final int stockAvailable;

  const InventoryStock({
    required this.productId,
    this.stockOnHand = 0,
    this.stockReserved = 0,
    this.stockAvailable = 0,
  });

  factory InventoryStock.fromFirestore(
      String productId, Map<String, dynamic> data) {
    return InventoryStock(
      productId: productId,
      stockOnHand: (data['stock_on_hand'] as num?)?.toInt() ?? 0,
      stockReserved: (data['stock_reserved'] as num?)?.toInt() ?? 0,
      stockAvailable: (data['stock_available'] as num?)?.toInt() ?? 0,
    );
  }
}
