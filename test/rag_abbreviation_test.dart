import 'package:flutter_test/flutter_test.dart';

import 'package:do_an_tot_nghiem/features/chat/rag_knowledge_service.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:do_an_tot_nghiem/repositories/catalog_repository.dart';

class _FakeCatalogRepo implements CatalogRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const sampleProducts = <Product>[
    Product(
      id: 'iphone-14-128gb',
      name: 'iPhone 14',
      sku: 'IP14-128',
      price: 14990000,
      categoryId: 'dien-thoai',
      isAvailable: true,
    ),
    Product(
      id: 'iphone-15-128gb',
      name: 'iPhone 15',
      sku: 'IP15-128',
      price: 19490000,
      categoryId: 'dien-thoai',
      isAvailable: true,
    ),
    Product(
      id: 'iphone-15-pro-max',
      name: 'iPhone 15 Pro Max',
      sku: 'IP15PM-512',
      price: 34990000,
      categoryId: 'dien-thoai',
      isAvailable: true,
    ),
    Product(
      id: 'galaxy-s24-ultra',
      name: 'Samsung Galaxy S24 Ultra',
      sku: 'SS-S24U',
      price: 31990000,
      categoryId: 'dien-thoai',
      isAvailable: true,
    ),
    Product(
      id: 'acer-aspire-7',
      name: 'Acer Aspire 7',
      sku: 'ACER-A7',
      price: 16990000,
      categoryId: 'laptop',
      isAvailable: true,
    ),
  ];

  const sampleStocks = <String, InventoryStock>{
    'iphone-14-128gb': InventoryStock(
      productId: 'iphone-14-128gb',
      stockOnHand: 10,
      stockAvailable: 10,
    ),
    'iphone-15-128gb': InventoryStock(
      productId: 'iphone-15-128gb',
      stockOnHand: 8,
      stockAvailable: 8,
    ),
    'iphone-15-pro-max': InventoryStock(
      productId: 'iphone-15-pro-max',
      stockOnHand: 5,
      stockAvailable: 5,
    ),
    'galaxy-s24-ultra': InventoryStock(
      productId: 'galaxy-s24-ultra',
      stockOnHand: 6,
      stockAvailable: 6,
    ),
    'acer-aspire-7': InventoryStock(
      productId: 'acer-aspire-7',
      stockOnHand: 7,
      stockAvailable: 7,
    ),
  };

  test('RAG returns all matching iPhones for "còn ip nào nữa ko"', () async {
    const ragService = RagKnowledgeService();
    final res = await ragService.buildRagResult(
      query: 'còn ip nào nữa ko',
      catalogRepo: _FakeCatalogRepo(),
      storeSettings: null,
      cachedProducts: sampleProducts,
      cachedStocks: sampleStocks,
      topK: 5,
    );

    final ids = res.items.map((e) => e.product.id).toList();
    expect(
      ids,
      containsAll(['iphone-14-128gb', 'iphone-15-128gb', 'iphone-15-pro-max']),
    );
    expect(ids, isNot(contains('acer-aspire-7')));
    expect(res.contextText, contains('iPhone 14'));
    expect(res.contextText, contains('iPhone 15 Pro Max'));
  });
}
