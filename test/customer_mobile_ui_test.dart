import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/core/settings_providers.dart';
import 'package:do_an_tot_nghiem/features/account/account_screen.dart';
import 'package:do_an_tot_nghiem/features/auth/auth_screen.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_screen.dart';
import 'package:do_an_tot_nghiem/features/cart/checkout_screen.dart';
import 'package:do_an_tot_nghiem/features/cart/order_success_screen.dart';
import 'package:do_an_tot_nghiem/features/cart/qr_payment_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/catalog/category_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/home_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/product_detail_screen.dart';
import 'package:do_an_tot_nghiem/features/chat/chat_screen.dart';
import 'package:do_an_tot_nghiem/features/info/info_screen.dart';
import 'package:do_an_tot_nghiem/features/orders/order_detail_screen.dart';
import 'package:do_an_tot_nghiem/features/orders/order_providers.dart';
import 'package:do_an_tot_nghiem/features/orders/orders_screen.dart';
import 'package:do_an_tot_nghiem/features/shell/app_header.dart';
import 'package:do_an_tot_nghiem/features/shell/customer_shell.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/chatbot_settings.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/operations_settings.dart';
import 'package:do_an_tot_nghiem/models/order.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:do_an_tot_nghiem/models/product_review.dart';
import 'package:do_an_tot_nghiem/models/product_spec.dart';
import 'package:do_an_tot_nghiem/models/store_settings.dart';
import 'package:do_an_tot_nghiem/models/user_profile.dart';
import 'package:do_an_tot_nghiem/models/voucher_settings.dart';
import 'package:do_an_tot_nghiem/repositories/cart_repository.dart';
import 'package:do_an_tot_nghiem/repositories/order_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'user_mobile_1';

  @override
  String? get email => 'khachhang@dhhshop.vn';
}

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
  }) =>
      Stream.value(_FakeQuerySnapshot());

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

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  _FakeFirebaseAuth(this._user);
  final User? _user;

  @override
  User? get currentUser => _user;

  @override
  Stream<User?> authStateChanges() => Stream.value(_user);
}

class _NoopCartRepository extends CartRepository {}

const _onePixelPng =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

final _mockCategories = [
  const Category(id: 'phone', name: 'Điện thoại', sortOrder: 1, isActive: true),
  const Category(id: 'laptop', name: 'Laptop', sortOrder: 2, isActive: true),
];

final _mockProduct = Product(
  id: 'prod_1',
  name: 'iPhone 16 Pro Max 256GB Chính Hãng VN/A',
  sku: 'IP16PM-256',
  price: 34990000,
  categoryId: 'phone',
  isAvailable: true,
  imageData: _onePixelPng,
  description: 'Màn hình Super Retina XDR 6.9 inch, chip A18 Pro.',
  options: [
    ProductOption(
      name: 'Màu sắc',
      choices: [
        ProductOptionChoice(label: 'Titan Sa Mạc', priceDiff: 0),
        ProductOptionChoice(label: 'Titan Đen', priceDiff: 500000),
      ],
    ),
    ProductOption(
      name: 'Dung lượng',
      choices: [
        ProductOptionChoice(label: '256GB', priceDiff: 0),
        ProductOptionChoice(label: '512GB', priceDiff: 6000000),
      ],
    ),
  ],
);

final _mockRelatedProduct = Product(
  id: 'prod_2',
  name: 'Samsung Galaxy S25 Ultra 512GB',
  sku: 'S25U-512',
  price: 29990000,
  categoryId: 'phone',
  isAvailable: true,
  imageData: _onePixelPng,
);

final _mockOrderPendingQr = Order(
  id: 'ord_qr_001',
  userId: 'user_mobile_1',
  status: OrderStatus.pending,
  paymentMethod: PaymentMethod.bankTransfer,
  paymentStatus: PaymentStatus.unpaid,
  subtotal: 34990000,
  deliveryFee: 0,
  total: 34990000,
  firstItemName: 'iPhone 16 Pro Max 256GB Chính Hãng VN/A',
  itemCount: 1,
  createdAt: DateTime.now().subtract(const Duration(minutes: 2)),
  shipping: const ShippingInfo(
    receiverName: 'Nguyễn Văn An',
    phone: '0901234567',
    addressLine: '83 Thái Hà, Trung Liệt',
    district: 'Đống Đa',
    city: 'Hà Nội',
    note: 'Giao giờ hành chính',
  ),
  invoiceInfo: const InvoiceInfo(
    required: true,
    taxCode: '0109998888',
    companyName: 'Công ty TNHH Công Nghệ & Giải Pháp Số DHH Việt Nam',
    companyAddress: '83 Thái Hà, Đống Đa, Hà Nội',
    email: 'ketoan@dhhshop.vn',
  ),
);

final _mockOrderDelivered = Order(
  id: 'ord_done_002',
  userId: 'user_mobile_1',
  status: OrderStatus.delivered,
  paymentMethod: PaymentMethod.cod,
  paymentStatus: PaymentStatus.paid,
  subtotal: 29990000,
  deliveryFee: 0,
  total: 29990000,
  firstItemName: 'Samsung Galaxy S25 Ultra 512GB',
  itemCount: 1,
  createdAt: DateTime.now().subtract(const Duration(days: 3)),
  deliveredAt: DateTime.now().subtract(const Duration(days: 1)),
  shipping: const ShippingInfo(
    receiverName: 'Nguyễn Văn An',
    phone: '0901234567',
    addressLine: '83 Thái Hà, Trung Liệt',
    district: 'Đống Đa',
    city: 'Hà Nội',
  ),
);

final _mockAddresses = [
  const SavedAddress(
    id: 'addr_1',
    label: 'Nhà riêng',
    receiverName: 'Nguyễn Văn An',
    phone: '0901234567',
    addressLine: '83 Thái Hà, Phường Trung Liệt',
    district: 'Quận Đống Đa',
    city: 'Hà Nội',
    isDefault: true,
  ),
  const SavedAddress(
    id: 'addr_2',
    label: 'Văn phòng',
    receiverName: 'Nguyễn Văn An',
    phone: '0901234567',
    addressLine: 'Tầng 12 Keangnam Landmark 72',
    district: 'Quận Nam Từ Liêm',
    city: 'Hà Nội',
    isDefault: false,
  ),
];

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

List<dynamic> _buildOverrides({bool signedIn = true}) {
  final fakeUser = signedIn ? _FakeUser() : null;
  return [
    firebaseAuthProvider.overrideWithValue(_FakeFirebaseAuth(fakeUser)),
    firestoreProvider.overrideWithValue(_FakeFirestore()),
    authStateProvider.overrideWith((ref) => Stream.value(fakeUser)),
    cartRepositoryProvider.overrideWithValue(_NoopCartRepository()),
    categoriesProvider.overrideWith((ref) => Stream.value(_mockCategories)),
    inventoryStreamProvider.overrideWith(
      (ref) => Stream.value({
        'prod_1': const InventoryStock(
          productId: 'prod_1',
          stockOnHand: 15,
          stockAvailable: 12,
        ),
        'prod_2': const InventoryStock(
          productId: 'prod_2',
          stockOnHand: 8,
          stockAvailable: 8,
        ),
      }),
    ),
    categoryShowcaseStreamProvider.overrideWith(
      (ref, args) => Stream.value(
        args.categoryId == 'phone'
            ? [_mockProduct, _mockRelatedProduct]
                .where((p) => p.id != args.excludeId)
                .toList()
            : const <Product>[],
      ),
    ),
    allCatalogProductsProvider.overrideWith(
      (ref) async => [_mockProduct, _mockRelatedProduct],
    ),
    productProvider.overrideWith((ref, id) async {
      if (id == 'prod_1') return _mockProduct;
      if (id == 'prod_2') return _mockRelatedProduct;
      return null;
    }),
    productSpecsProvider.overrideWith(
      (ref, id) async => const [
        ProductSpec(key: 'ram', value: '8GB'),
        ProductSpec(key: 'rom', value: '256GB'),
        ProductSpec(key: 'chip', value: 'Apple A18 Pro'),
      ],
    ),
    productStockProvider.overrideWith(
      (ref, id) => Stream.value(
        InventoryStock(productId: id, stockOnHand: 15, stockAvailable: 12),
      ),
    ),
    productImageProvider.overrideWith((ref, id) => Stream.value(_onePixelPng)),
    productReviewsProvider.overrideWith(
      (ref, id) => Stream.value(const <ProductReview>[]),
    ),
    storeSettingsProvider.overrideWith(
      (ref) => Stream.value(const StoreSettings()),
    ),
    voucherSettingsProvider.overrideWith(
      (ref) => Stream.value(VoucherSettings.defaults()),
    ),
    operationsSettingsProvider.overrideWith(
      (ref) => Stream.value(OperationsSettings.defaults()),
    ),
    chatbotSettingsProvider.overrideWith(
      (ref) => Stream.value(ChatbotSettings.defaults()),
    ),
    deliveryZonesProvider.overrideWith(
      (ref) async => const [
        DeliveryZone(
          id: 'z1',
          city: 'Hà Nội',
          district: 'Đống Đa',
          fee: 0,
        ),
      ],
    ),
    userProfileProvider.overrideWith(
      (ref, uid) => Stream.value(
        UserProfile(
          uid: uid,
          email: 'khachhang@dhhshop.vn',
          displayName: 'Nguyễn Văn An',
          phone: '0901234567',
          role: UserRole.customer,
        ),
      ),
    ),
    userAddressesProvider.overrideWith((ref, uid) => Stream.value(_mockAddresses)),
    myOrdersProvider.overrideWith(
      (ref) => Stream.value([_mockOrderPendingQr, _mockOrderDelivered]),
    ),
    orderStreamProvider.overrideWith((ref, id) {
      if (id == _mockOrderPendingQr.id) return Stream.value(_mockOrderPendingQr);
      if (id == _mockOrderDelivered.id) return Stream.value(_mockOrderDelivered);
      return Stream.value(null);
    }),
    orderItemsProvider.overrideWith(
      (ref, id) async => const [
        OrderItem(
          productId: 'prod_1',
          itemKey: 'prod_1',
          productName: 'iPhone 16 Pro Max 256GB Chính Hãng VN/A',
          unitPrice: 34990000,
          quantity: 1,
        ),
      ],
    ),
  ];
}

Future<GoRouter> _pumpRouterApp(
  WidgetTester tester, {
  required Size size,
  required String initialLocation,
  bool signedIn = true,
  List<CartEntry> initialCart = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  await _setViewport(tester, size);

  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const AuthScreen()),
      ShellRoute(
        builder: (context, state, child) => CustomerShell(
          showChat: state.uri.path != '/chat',
          child: child,
        ),
        routes: [
          GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/category', builder: (_, __) => const CategoryScreen()),
          GoRoute(
            path: '/category/:catId',
            builder: (_, __) => const CategoryScreen(),
          ),
          GoRoute(
            path: '/product/:productId',
            builder: (_, state) => ProductDetailScreen(
              productId: state.pathParameters['productId']!,
            ),
          ),
          GoRoute(path: '/cart', builder: (_, __) => const CartScreen()),
          GoRoute(path: '/checkout', builder: (_, __) => const CheckoutScreen()),
          GoRoute(path: '/qr', builder: (_, __) => const QrPaymentScreen()),
          GoRoute(
            path: '/order-success',
            builder: (_, __) => const OrderSuccessScreen(),
          ),
          GoRoute(path: '/orders', builder: (_, __) => const OrdersScreen()),
          GoRoute(
            path: '/order/:orderId',
            builder: (_, state) => OrderDetailScreen(
              orderId: state.pathParameters['orderId']!,
            ),
          ),
          GoRoute(path: '/account', builder: (_, __) => const AccountScreen()),
          GoRoute(path: '/chat', builder: (_, __) => const ChatScreen()),
          GoRoute(
            path: '/info/:topic',
            builder: (_, state) => InfoScreen(
              topicId: state.pathParameters['topic'] ?? 'about',
            ),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: _buildOverrides(signedIn: signedIn).cast(),
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();

  if (initialCart.isNotEmpty) {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CustomerShell)),
    );
    await container.read(cartSelectionProvider.notifier).future;
    await container.read(cartProvider.notifier).replaceAll(initialCart);
    await tester.pumpAndSettle();
  }

  return router;
}

void main() {
  const mobileSizes = [Size(360, 800), Size(390, 844)];

  group('Customer Mobile UI Audit (360x800 & 390x844)', () {
    for (final size in mobileSizes) {
      final label = '${size.width.toInt()}x${size.height.toInt()}';

      testWidgets('HomeScreen + CategoryDrawer + TradeInDialog @ $label',
          (tester) async {
        await _pumpRouterApp(tester, size: size, initialLocation: '/');
        expect(tester.takeException(), isNull);
        expect(find.byType(MobileAppHeader), findsOneWidget);

        // Open CategoryDrawer via menu icon
        await tester.tap(find.byIcon(Icons.menu_rounded));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('DANH MỤC SẢN PHẨM'), findsOneWidget);

        // Close drawer
        Navigator.of(tester.element(find.text('DANH MỤC SẢN PHẨM'))).pop();
        await tester.pumpAndSettle();

        // Open Trade-In dialog from Home promo card
        final tradeInText = find.text('Thu cũ đổi mới');
        await tester.ensureVisible(tradeInText);
        await tester.pumpAndSettle();
        await tester.tap(tradeInText);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Định giá Thu Cũ Đổi Mới'), findsOneWidget);

        // Step 1 -> Step 2 -> Step 3
        await tester.tap(find.text('Đánh giá tình trạng'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Xem báo giá ngay'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Lưu phiếu & Chọn máy lên đời'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('ProductDetailScreen inside CustomerShell @ $label',
          (tester) async {
        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/product/prod_1',
        );
        expect(tester.takeException(), isNull);
        expect(
          find.text('iPhone 16 Pro Max 256GB Chính Hãng VN/A'),
          findsAtLeastNWidgets(1),
        );

        // Select option chip
        final optionChip = find.text('512GB');
        await tester.ensureVisible(optionChip);
        await tester.pumpAndSettle();
        await tester.tap(optionChip);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('CartScreen (with items) inside CustomerShell @ $label',
          (tester) async {
        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/cart',
          initialCart: const [
            CartEntry(
              productId: 'prod_1',
              quantity: 1,
            ),
          ],
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Về trang chủ'), findsOneWidget);
        expect(find.text('iPhone 16 Pro Max 256GB Chính Hãng VN/A'), findsOneWidget);
      });

      testWidgets('CheckoutScreen (with items + VAT + address dialog) @ $label',
          (tester) async {
        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/checkout',
          initialCart: const [CartEntry(productId: 'prod_1', quantity: 1)],
        );
        expect(tester.takeException(), isNull);
        expect(find.text('1. Thông tin giao nhận hàng'), findsOneWidget);

        // Open create address dialog and verify no overflow inside AlertDialog
        await tester.ensureVisible(find.text('Thêm địa chỉ mới'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Thêm địa chỉ mới'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Thêm địa chỉ nhận hàng mới'), findsOneWidget);
        await tester.tap(find.text('Huỷ'));
        await tester.pumpAndSettle();
      });

      testWidgets('CheckoutScreen (empty cart state) @ $label', (tester) async {
        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/checkout',
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Không có sản phẩm nào được chọn'), findsOneWidget);
      });

      testWidgets('QrPaymentScreen @ $label', (tester) async {
        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/qr?orderId=ord_qr_001',
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Cổng VietQR EMVCo'), findsOneWidget);
      });

      testWidgets('OrderSuccessScreen @ $label', (tester) async {
        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/order-success?orderId=ord_qr_001&method=vietqr&verify=pending',
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Đang chờ đối soát thanh toán VietQR'), findsOneWidget);
      });

      testWidgets('OrdersScreen & OrderDetailScreen (+ dialogs) @ $label',
          (tester) async {
        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/orders',
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Theo Dõi & Quản Lý Đơn Hàng'), findsOneWidget);

        // Open OrderDetailScreen for pending order with VAT invoice
        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/order/ord_qr_001',
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Kiện Hàng Đóng Gói'), findsOneWidget);

        // Open cancel dialog
        final cancelBtn = find.text('Huỷ đơn hàng này');
        await tester.ensureVisible(cancelBtn);
        await tester.pumpAndSettle();
        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Huỷ đơn hàng'), findsOneWidget);
      });

      testWidgets('AccountScreen (+ TierBenefits + Address dialog) @ $label',
          (tester) async {
        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/account',
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Đặc Quyền Hạng Thành Viên'), findsOneWidget);

        final tierBtn = find.byKey(const ValueKey('account-tier-benefits-btn'));
        await tester.ensureVisible(tierBtn);
        await tester.pumpAndSettle();
        await tester.tap(tierBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Đã hiểu'));
        await tester.pumpAndSettle();

        final addAddressBtn = find.text('Thêm địa chỉ mới');
        await tester.ensureVisible(addAddressBtn);
        await tester.pumpAndSettle();
        await tester.tap(addAddressBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Thêm địa chỉ nhận hàng'), findsOneWidget);
        await tester.tap(find.text('Huỷ'));
        await tester.pumpAndSettle();
      });

      testWidgets('ChatScreen, InfoScreen, AuthScreen @ $label', (tester) async {
        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/chat',
        );
        expect(tester.takeException(), isNull);

        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/info/warranty',
        );
        expect(tester.takeException(), isNull);

        await _pumpRouterApp(
          tester,
          size: size,
          initialLocation: '/login',
          signedIn: false,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Đăng Nhập'), findsWidgets);
      });
    }
  });
}
