import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/core/widgets/app_ui_components.dart';
import 'package:do_an_tot_nghiem/features/account/account_screen.dart';
import 'package:do_an_tot_nghiem/features/admin/admin_audit_logs_screen.dart';
import 'package:do_an_tot_nghiem/features/admin/admin_break_glass_screen.dart';
import 'package:do_an_tot_nghiem/features/admin/admin_categories_screen.dart';
import 'package:do_an_tot_nghiem/features/admin/admin_invoices_screen.dart';
import 'package:do_an_tot_nghiem/features/admin/admin_stores_screen.dart';
import 'package:do_an_tot_nghiem/features/admin/admin_users_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/seller/seller_inventory_screen.dart';
import 'package:do_an_tot_nghiem/features/seller/seller_orders_screen.dart';
import 'package:do_an_tot_nghiem/features/seller/seller_products_screen.dart';
import 'package:do_an_tot_nghiem/features/seller/seller_providers.dart';
import 'package:do_an_tot_nghiem/features/seller/seller_revenue_screen.dart';
import 'package:do_an_tot_nghiem/models/audit_log_entry.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/order.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:do_an_tot_nghiem/models/product_spec.dart';
import 'package:do_an_tot_nghiem/models/stock_movement.dart';
import 'package:do_an_tot_nghiem/models/store_item.dart';
import 'package:do_an_tot_nghiem/models/user_profile.dart';
import 'package:do_an_tot_nghiem/repositories/seller_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeQuerySnapshot extends Fake
    implements QuerySnapshot<Map<String, dynamic>> {
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => const [];
}

// ignore: subtype_of_sealed_class
class _FakeCollectionRef extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) => Stream.value(_FakeQuerySnapshot());

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) => _FakeDocRef();
}

// ignore: subtype_of_sealed_class
class _FakeDocRef extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _FakeCollectionRef();
}

class _FakeFirestore extends Fake implements FirebaseFirestore {
  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _FakeCollectionRef();
}

const _onePixelPng =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

const _mockCategories = [
  Category(id: 'laptop', name: 'Laptop Gaming', sortOrder: 1, isActive: true),
  Category(id: 'ram', name: 'RAM & Bộ nhớ', sortOrder: 2, isActive: true),
];

List<SellerStockItem> _buildMockItems(int count) {
  return List.generate(count, (i) {
    final idx = i + 1;
    return SellerStockItem(
      productId: 'p$idx',
      productName: 'Laptop Acer Nitro $idx Core i7-13620H RTX 4060',
      sku: 'ACER-N$idx',
      categoryId: i.isEven ? 'laptop' : 'ram',
      price: 18990000 + i * 500000,
      isAvailable: i % 3 != 0,
      imageData: _onePixelPng,
      stockOnHand: i == 1 ? 0 : 12,
      stockReserved: i == 0 ? 2 : 0,
      stockAvailable: i == 1 ? 0 : (i == 0 ? 10 : 12),
    );
  });
}

final _mockOrders = [
  Order(
    id: 'ord_mobile_001',
    userId: 'u1',
    status: OrderStatus.pending,
    paymentMethod: PaymentMethod.bankTransfer,
    paymentStatus: PaymentStatus.paid,
    subtotal: 24990000,
    deliveryFee: 30000,
    total: 25020000,
    firstItemName: 'Laptop Acer Nitro 1 Core i7',
    itemCount: 1,
    createdAt: DateTime.now().subtract(const Duration(days: 2)),
    shipping: const ShippingInfo(
      receiverName: 'Nguyễn Văn An',
      phone: '0901234567',
      addressLine: '123 Nguyễn Trãi, Thanh Xuân',
      district: 'Thanh Xuân',
      city: 'Hà Nội',
    ),
    invoiceInfo: const InvoiceInfo(
      required: true,
      taxCode: '0109998888',
      companyName: 'Công ty TNHH Công Nghệ & Giải Pháp Số DHH Việt Nam',
      companyAddress: 'Hà Nội',
      email: 'ketoan@dhh.vn',
    ),
  ),
];

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  group('Seller Mobile Responsive (< 760)', () {
    for (final size in const [Size(448, 645), Size(390, 844)]) {
      testWidgets(
        'SellerProductsScreen at ${size.width.toInt()}x${size.height.toInt()} renders mobile cards instead of desktop table',
        (tester) async {
          await _setViewport(tester, size);
          final items = _buildMockItems(25);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                categoriesProvider.overrideWith(
                  (_) => Stream.value(_mockCategories),
                ),
                sellerProductsStreamProvider.overrideWith(
                  (_) => Stream.value(items),
                ),
                productSalesCountMapProvider.overrideWithValue(
                  const {'p1': 14, 'p2': 3},
                ),
              ],
              child: const MaterialApp(home: SellerProductsScreen()),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(Table), findsNothing);
          expect(find.text('Chọn tất cả trang này'), findsOneWidget);
          expect(find.text('SKU: ACER-N1'), findsOneWidget);
          expect(find.byTooltip('Xem chi tiết sản phẩm'), findsWidgets);
          expect(find.byTooltip('Sửa thông tin sản phẩm'), findsWidgets);
          expect(find.byTooltip('Nhập/Điều chỉnh kho nhanh'), findsWidgets);
          expect(find.byTooltip('Xoá vĩnh viễn sản phẩm'), findsWidgets);

          final firstItemCheckbox = find.byType(Checkbox).at(1);
          await tester.ensureVisible(firstItemCheckbox);
          await tester.pumpAndSettle();
          await tester.tap(firstItemCheckbox);
          await tester.pumpAndSettle();
          expect(find.text('Đã chọn 1 sản phẩm:'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'SellerInventoryScreen and SellerMovementsTab at 390x844 render mobile cards with zero overflow',
      (tester) async {
        await _setViewport(tester, const Size(390, 844));
        final items = _buildMockItems(4);
        final movements = [
          StockMovement(
            id: 'm1',
            productId: 'p1',
            type: 'purchase',
            quantity: 10,
            reason: 'Nhập lô hàng đợt tháng 11',
            actorId: 'seller1',
            createdAt: DateTime(2026, 11, 10, 9, 15),
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              categoriesProvider.overrideWith(
                (_) => Stream.value(_mockCategories),
              ),
              sellerProductsStreamProvider.overrideWith(
                (_) => Stream.value(items),
              ),
              stockMovementsStreamProvider.overrideWith(
                (_) => Stream.value(movements),
              ),
            ],
            child: const MaterialApp(home: SellerInventoryScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(Table), findsNothing);
        expect(find.text('Điều chỉnh kho'), findsWidgets);

        await tester.tap(find.text('Lịch sử phiếu'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(Table), findsNothing);
        expect(find.text('+10'), findsOneWidget);
        expect(find.text('Nhập lô hàng đợt tháng 11'), findsOneWidget);
      },
    );

    testWidgets(
      'SellerRevenueScreen at 390x844 renders mobile revenue cards instead of desktop table',
      (tester) async {
        await _setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              firestoreProvider.overrideWithValue(_FakeFirestore()),
              sellerOrdersStreamProvider.overrideWith(
                (_) => Stream.value(_mockOrders),
              ),
            ],
            child: const MaterialApp(home: SellerRevenueScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(Table), findsNothing);
        expect(find.text('Quản lý Doanh thu'), findsOneWidget);
        expect(find.text('Nguyễn Văn An'), findsOneWidget);
        expect(find.text('Xem chi tiết'), findsOneWidget);
      },
    );

    testWidgets(
      'SellerOrdersScreen at 390x844 renders KPI wrap and order card with zero overflow',
      (tester) async {
        await _setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              firestoreProvider.overrideWithValue(_FakeFirestore()),
              sellerOrdersStreamProvider.overrideWith(
                (_) => Stream.value(_mockOrders),
              ),
              allCatalogProductsProvider.overrideWith(
                (_) async => const <Product>[],
              ),
            ],
            child: const MaterialApp(home: SellerOrdersScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Quản lý Đơn hàng'), findsOneWidget);
        expect(find.text('Xem chi tiết'), findsOneWidget);
      },
    );

    testWidgets(
      'SellerProductFormDialog at 390x844 renders all 3 tabs with zero overflow',
      (tester) async {
        await _setViewport(tester, const Size(390, 844));
        final sampleItem = _buildMockItems(1).first;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              categoriesProvider.overrideWith(
                (_) => Stream.value(_mockCategories),
              ),
              productSpecsProvider('p1').overrideWith(
                (_) async => const <ProductSpec>[],
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SellerProductFormDialog(item: sampleItem),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final uploadBtn = find.text('Tải ảnh từ máy');
        await tester.ensureVisible(uploadBtn);
        await tester.pumpAndSettle();
        expect(uploadBtn.hitTestable(), findsOneWidget);

        final specsTab = find.text('Thông số kỹ thuật');
        await tester.ensureVisible(specsTab);
        await tester.pumpAndSettle();
        await tester.tap(specsTab);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final customSpecHeader = find.text('Thêm thông số kỹ thuật tuỳ chỉnh');
        await tester.ensureVisible(customSpecHeader);
        await tester.pumpAndSettle();
        expect(customSpecHeader.hitTestable(), findsOneWidget);

        final optionsTab = find.text('Biến thể tuỳ chọn');
        await tester.ensureVisible(optionsTab);
        await tester.pumpAndSettle();
        await tester.tap(optionsTab);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Thêm nhóm tuỳ chọn').hitTestable(), findsOneWidget);
      },
    );

    testWidgets(
      'AppPaginationBar with showPageNumbers at 390px width fits without overflow',
      (tester) async {
        await _setViewport(tester, const Size(390, 200));

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: AppPaginationBar(
                  currentPage: 5,
                  totalPages: 12,
                  totalItems: 240,
                  startIndex: 80,
                  endIndex: 100,
                  itemLabel: 'sản phẩm',
                  showPageNumbers: true,
                  onPageChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('5'), findsOneWidget);
      },
    );
  });

  group('Admin Mobile Responsive (390x844 & 448x645)', () {
    testWidgets(
      'AdminCategoriesScreen and CategoryProductsManagerDialog at 448x645 render mobile cards cleanly',
      (tester) async {
        await _setViewport(tester, const Size(448, 645));
        final items = _buildMockItems(2);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              categoriesProvider.overrideWith(
                (_) => Stream.value(_mockCategories),
              ),
              sellerProductsStreamProvider.overrideWith(
                (_) => Stream.value(items),
              ),
              productSalesCountMapProvider.overrideWithValue(const {'p1': 5}),
              authStateProvider.overrideWith((_) => Stream.value(null)),
            ],
            child: const MaterialApp(home: AdminCategoriesScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.drag(find.byType(ListView).first, const Offset(0, -350));
        await tester.pumpAndSettle();
        final viewProdsIcon = find.byIcon(Icons.list_alt_rounded).first;
        await tester.ensureVisible(viewProdsIcon);
        await tester.pumpAndSettle();
        await tester.tap(viewProdsIcon);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(Table), findsNothing);
        expect(find.text('Danh sách SP: Laptop Gaming'), findsOneWidget);
        expect(find.text('Chọn tất cả trang này'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminInvoicesScreen at 390x844 renders VAT card without overflow',
      (tester) async {
        await _setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sellerOrdersStreamProvider.overrideWith(
                (_) => Stream.value(_mockOrders),
              ),
            ],
            child: const MaterialApp(home: AdminInvoicesScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Hoá đơn VAT & Kế toán'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminUsersScreen and AdminCustomer360Dialog at 390x844 render without overflow',
      (tester) async {
        await _setViewport(tester, const Size(390, 844));
        const mockUsers = [
          UserProfile(
            uid: 'u1',
            email: 'admin@dhh.vn',
            displayName: 'Nguyễn Quản Trị',
            phone: '0909000111',
            role: UserRole.admin,
            isActive: true,
          ),
          UserProfile(
            uid: 'u2',
            email: 'khachhang@example.com',
            displayName: 'Trần Thị Khách Hàng',
            phone: '0912345678',
            role: UserRole.customer,
            isActive: true,
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((_) => Stream.value(null)),
              allUsersStreamProvider.overrideWith((_) => Stream.value(mockUsers)),
              sellerOrdersStreamProvider.overrideWith(
                (_) => Stream.value(_mockOrders),
              ),
              userAddressesProvider('u2').overrideWith(
                (_) => Stream.value(const <SavedAddress>[]),
              ),
            ],
            child: const MaterialApp(home: AdminUsersScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.drag(find.byType(ListView).first, const Offset(0, -450));
        await tester.pumpAndSettle();
        final insightsIcon = find.byIcon(Icons.insights_rounded).last;
        await tester.ensureVisible(insightsIcon);
        await tester.pumpAndSettle();
        await tester.tap(insightsIcon);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Sổ địa chỉ nhận hàng đã lưu'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminStoresScreen at 390x844 renders store cards without horizontal overflow',
      (tester) async {
        await _setViewport(tester, const Size(390, 844));
        const mockStores = [
          StoreItem(
            id: 's1',
            name: 'Showroom Cầu Giấy — Trụ sở chính',
            code: 'DHH-HN01',
            phone: '02439998888',
            address: '123 Cầu Giấy, Hà Nội',
            managerName: 'Lê Minh Tuấn',
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              allStoresStreamProvider.overrideWith(
                (_) => Stream.value(mockStores),
              ),
            ],
            child: const MaterialApp(home: AdminStoresScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Showroom Cầu Giấy — Trụ sở chính'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminAuditLogsScreen at 390x844 renders audit log rows without overflow',
      (tester) async {
        await _setViewport(tester, const Size(390, 844));
        final mockLogs = [
          AuditLogEntry(
            id: 'log1',
            userId: 'u1',
            action: 'user.change_role',
            targetType: 'user',
            targetId: 'u2',
            actorEmail: 'admin@dhh.vn',
            reason: 'Cập nhật phân quyền định kỳ',
            createdAt: DateTime(2026, 11, 10, 10, 0),
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              adminAuditLogsProvider.overrideWith((_) => Stream.value(mockLogs)),
            ],
            child: const MaterialApp(home: AdminAuditLogsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nhật Ký Kiểm Toán (Audit Logs)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AdminBreakGlassScreen at 390x844 shows concise mobile tabs without overflow',
      (tester) async {
        await _setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((_) => Stream.value(null)),
              breakGlassProductsProvider.overrideWith(
                (_) => Stream.value(const [
                  Product(
                    id: 'p1',
                    name: 'Laptop Acer Nitro 1',
                    sku: 'ACER-N1',
                    price: 18990000,
                    categoryId: 'laptop',
                    isAvailable: true,
                  ),
                ]),
              ),
              breakGlassInventoryProvider.overrideWith((_) async => const []),
              breakGlassOrdersProvider.overrideWith(
                (_) => Stream.value(_mockOrders),
              ),
            ],
            child: const MaterialApp(home: AdminBreakGlassScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('1. Giá SP'), findsOneWidget);
        expect(find.text('2. Tồn kho'), findsOneWidget);
        expect(find.text('3. Đơn hàng'), findsOneWidget);
      },
    );
  });
}
