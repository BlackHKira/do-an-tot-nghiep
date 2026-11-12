// test/admin_categories_and_360_test.dart
// Kiểm thử tính năng Admin nâng cao:
// 1. Model Category (is_active, description) + activeCategoriesProvider lọc danh mục ẩn
// 2. Model InvoiceInfo (issued, invoiceNumber)
// 3. Màn AdminCategoriesScreen (thống kê số SP, tồn kho, giá trị tồn, bộ lọc)
// 4. Màn AdminInvoicesScreen (lọc đơn yêu cầu VAT, hiển thị MST & công ty)
// 5. Màn AdminUsersScreen (Hồ sơ Khách hàng 360° & Hạng thành viên)
// 6. RouteGuardPolicy cho /admin/categories và /admin/invoices

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/core/route_guard_policy.dart';
import 'package:do_an_tot_nghiem/features/account/account_screen.dart';
import 'package:do_an_tot_nghiem/features/admin/admin_categories_screen.dart';
import 'package:do_an_tot_nghiem/features/admin/admin_invoices_screen.dart';
import 'package:do_an_tot_nghiem/features/admin/admin_users_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/seller/seller_providers.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/order.dart';
import 'package:do_an_tot_nghiem/models/user_profile.dart';
import 'package:do_an_tot_nghiem/repositories/seller_repository.dart';

void main() {
  group('Category & InvoiceInfo models', () {
    test('Category.fromFirestore parse is_active (mac dinh true) va description', () {
      final visibleCat = Category.fromFirestore('cat1', {
        'name': 'Laptop Gaming',
        'sort_order': 1,
        'icon': '💻',
      });
      expect(visibleCat.isActive, isTrue);
      expect(visibleCat.description, isNull);

      final hiddenCat = Category.fromFirestore('cat2', {
        'name': 'Phụ kiện cũ',
        'sort_order': 9,
        'is_active': false,
        'description': 'Tạm ẩn khỏi trang chủ',
      });
      expect(hiddenCat.isActive, isFalse);
      expect(hiddenCat.description, 'Tạm ẩn khỏi trang chủ');
    });

    test('activeCategoriesProvider chi giu danh muc isActive == true', () async {
      final container = ProviderContainer(
        overrides: [
          categoriesProvider.overrideWith(
            (ref) => Stream.value(const [
              Category(id: 'c1', name: 'Laptop', isActive: true),
              Category(id: 'c2', name: 'Hàng tạm ẩn', isActive: false),
              Category(id: 'c3', name: 'Màn hình', isActive: true),
            ]),
          ),
        ],
      );
      addTearDown(container.dispose);

      container.listen(activeCategoriesProvider, (_, __) {});
      await container.read(categoriesProvider.future);
      final active = container.read(activeCategoriesProvider).value!;
      expect(active.map((c) => c.id).toList(), ['c1', 'c3']);
    });

    test('InvoiceInfo parse trang thai da xuat va so hoa don', () {
      final order = Order.fromFirestore('ord12345678', {
        'user_id': 'u1',
        'status': 'delivered',
        'payment_method': 'bank_transfer',
        'payment_status': 'paid',
        'subtotal': 10000000,
        'delivery_fee': 0,
        'total': 10000000,
        'receiver_name': 'Nguyễn Văn A',
        'phone': '0901234567',
        'address_line': 'Số 1 Đại Cồ Việt',
        'district': 'Hai Bà Trưng',
        'city': 'Hà Nội',
        'invoice_required': true,
        'tax_code': '0109998888',
        'company_name': 'Công ty TNHH Công Nghệ DHH',
        'company_address': 'Hà Nội',
        'invoice_email': 'ketoan@dhh.vn',
        'invoice_issued': true,
        'invoice_number': 'HD-000128',
      });

      expect(order.invoiceInfo?.required, isTrue);
      expect(order.invoiceInfo?.taxCode, '0109998888');
      expect(order.invoiceInfo?.issued, isTrue);
      expect(order.invoiceInfo?.invoiceNumber, 'HD-000128');
    });
  });

  group('RouteGuardPolicy Admin routes', () {
    const policy = RouteGuardPolicy();

    test('chi admin vao duoc /admin/categories va /admin/invoices', () {
      const customer = RouteGuardDecision.signedIn(UserRole.customer);
      const seller = RouteGuardDecision.signedIn(UserRole.seller);
      const admin = RouteGuardDecision.signedIn(UserRole.admin);

      expect(policy.redirect(decision: customer, location: '/admin/categories'), '/');
      expect(policy.redirect(decision: customer, location: '/admin/invoices'), '/');
      expect(policy.redirect(decision: seller, location: '/admin/categories'), '/seller');
      expect(policy.redirect(decision: seller, location: '/admin/invoices'), '/seller');
      expect(policy.redirect(decision: admin, location: '/admin/categories'), isNull);
      expect(policy.redirect(decision: admin, location: '/admin/invoices'), isNull);
    });
  });

  group('Admin Screens Widget Tests', () {
    testWidgets('AdminCategoriesScreen hien thi thong ke SP va an/hien danh muc', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const onePixelPng =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

      final mockCats = const [
        Category(id: 'laptop', name: 'Laptop', sortOrder: 1, isActive: true),
        Category(id: 'old', name: 'Hàng thanh lý', sortOrder: 9, isActive: false),
      ];
      final mockProds = const [
        SellerStockItem(
          productId: 'p1',
          productName: 'Laptop Acer Nitro 5',
          sku: 'ACER-N5',
          categoryId: 'laptop',
          price: 20000000,
          isAvailable: true,
          imageData: onePixelPng,
          stockOnHand: 3,
          stockReserved: 1,
          stockAvailable: 2,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith((ref) => Stream.value(mockCats)),
            sellerProductsStreamProvider.overrideWith((ref) => Stream.value(mockProds)),
          ],
          child: const MaterialApp(home: AdminCategoriesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quản lý Danh mục Sản phẩm'), findsOneWidget);
      expect(find.text('Laptop'), findsOneWidget);
      expect(find.text('Hàng thanh lý'), findsOneWidget);
      expect(find.text('1 sản phẩm'), findsOneWidget);
      expect(find.text('40.000.000₫'), findsWidgets);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('📦'), findsNothing);
    });

    testWidgets('AdminCategoriesScreen mo form danh sach SP giong Quan ly SP va doi gia nhanh', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const onePixelPng =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

      const mockCats = [
        Category(id: 'laptop', name: 'Laptop', sortOrder: 1, isActive: true),
        Category(id: 'ram', name: 'RAM', sortOrder: 2, isActive: true),
      ];
      const mockProds = [
        SellerStockItem(
          productId: 'p1',
          productName: 'Laptop Acer Nitro 5',
          sku: 'ACER-N5',
          categoryId: 'laptop',
          price: 20000000,
          isAvailable: true,
          imageData: onePixelPng,
          stockOnHand: 5,
          stockReserved: 1,
          stockAvailable: 4,
        ),
        SellerStockItem(
          productId: 'p2',
          productName: 'MacBook Pro M3',
          sku: 'MBP-M3',
          categoryId: 'laptop',
          price: 42000000,
          isAvailable: false,
          imageData: onePixelPng,
          stockOnHand: 0,
          stockReserved: 0,
          stockAvailable: 0,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith((ref) => Stream.value(mockCats)),
            sellerProductsStreamProvider.overrideWith((ref) => Stream.value(mockProds)),
            productSalesCountMapProvider.overrideWithValue(const {'p1': 7, 'p2': 2}),
            authStateProvider.overrideWith((ref) => Stream.value(null)),
          ],
          child: const MaterialApp(home: AdminCategoriesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Mở form danh sách SP thuộc danh mục Laptop
      await tester.tap(find.byIcon(Icons.list_alt_rounded).first);
      await tester.pumpAndSettle();

      expect(find.text('Danh sách SP: Laptop'), findsOneWidget);
      expect(find.text('Đơn giá niêm yết'), findsOneWidget);
      expect(find.text('Thêm sản phẩm'), findsOneWidget);
      expect(find.text('Laptop Acer Nitro 5'), findsOneWidget);
      expect(find.text('MacBook Pro M3'), findsOneWidget);
      expect(find.text('7 sp'), findsOneWidget);

      // Lọc theo từ khóa và bấm Áp dụng
      final searchField = find.widgetWithText(TextField, 'Tên sản phẩm, mã SKU, ID...');
      expect(searchField, findsOneWidget);
      await tester.enterText(searchField, 'MacBook');
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(find.text('MacBook Pro M3'), findsOneWidget);
      expect(find.text('Laptop Acer Nitro 5'), findsNothing);

      // Bấm Đặt lại để hiện đủ 2 sản phẩm
      await tester.tap(find.text('Đặt lại'));
      await tester.pumpAndSettle();
      expect(find.text('Laptop Acer Nitro 5'), findsOneWidget);
      expect(find.text('MacBook Pro M3'), findsOneWidget);

      // Bấm vào giá để mở form Thay đổi giá nhanh
      await tester.tap(find.text('20.000.000₫'));
      await tester.pumpAndSettle();
      expect(find.text('Thay đổi giá nhanh'), findsOneWidget);
      expect(find.text('Đơn giá niêm yết mới (VNĐ) *'), findsOneWidget);
      await tester.tap(find.text('Huỷ'));
      await tester.pumpAndSettle();
    });

    testWidgets('AdminInvoicesScreen chi hien don co yeu cau VAT va hien MST', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final mockOrders = [
        Order(
          id: 'ord_vat_1',
          userId: 'u1',
          status: OrderStatus.confirmed,
          paymentMethod: PaymentMethod.bankTransfer,
          paymentStatus: PaymentStatus.paid,
          subtotal: 15000000,
          deliveryFee: 0,
          total: 15000000,
          shipping: const ShippingInfo(
            receiverName: 'Trần Văn B',
            phone: '0988111222',
            addressLine: '123 Cầu Giấy',
            district: 'Cầu Giấy',
            city: 'Hà Nội',
          ),
          invoiceInfo: const InvoiceInfo(
            required: true,
            taxCode: '0312345678',
            companyName: 'Công ty Cổ phần ABC Tech',
            companyAddress: 'Hà Nội',
            email: 'finance@abctech.vn',
          ),
        ),
        const Order(
          id: 'ord_no_vat',
          userId: 'u2',
          status: OrderStatus.pending,
          paymentMethod: PaymentMethod.cod,
          paymentStatus: PaymentStatus.unpaid,
          subtotal: 500000,
          deliveryFee: 30000,
          total: 530000,
          shipping: ShippingInfo(
            receiverName: 'Khách Lẻ',
            phone: '0911222333',
            addressLine: 'Hà Nội',
            district: 'Đống Đa',
            city: 'Hà Nội',
          ),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sellerOrdersStreamProvider.overrideWith((ref) => Stream.value(mockOrders)),
          ],
          child: const MaterialApp(home: AdminInvoicesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hoá đơn VAT & Kế toán'), findsOneWidget);
      expect(find.text('Công ty Cổ phần ABC Tech'), findsOneWidget);
      expect(find.text('MST: 0312345678'), findsOneWidget);
      expect(find.text('Khách Lẻ'), findsNothing);
    });

    testWidgets('AdminUsersScreen tinh hang thanh vien va mo Ho so 360', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final mockUsers = const [
        UserProfile(
          uid: 'u_vip',
          email: 'vip@gmail.com',
          displayName: 'Nguyễn Khách VIP',
          phone: '0909888777',
          role: UserRole.customer,
          isActive: true,
        ),
      ];
      final mockOrders = [
        Order(
          id: 'ord_vip_1',
          userId: 'u_vip',
          status: OrderStatus.completed,
          paymentMethod: PaymentMethod.bankTransfer,
          paymentStatus: PaymentStatus.paid,
          subtotal: 55000000,
          deliveryFee: 0,
          total: 55000000,
          firstItemName: 'PC Đồ Hoạ RTX 4080',
          itemCount: 1,
          shipping: const ShippingInfo(
            receiverName: 'Nguyễn Khách VIP',
            phone: '0909888777',
            addressLine: 'Hà Nội',
            district: 'Ba Đình',
            city: 'Hà Nội',
          ),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            allUsersStreamProvider.overrideWith((ref) => Stream.value(mockUsers)),
            sellerOrdersStreamProvider.overrideWith((ref) => Stream.value(mockOrders)),
            userAddressesProvider('u_vip').overrideWith(
              (ref) => Stream.value(const <SavedAddress>[]),
            ),
          ],
          child: const MaterialApp(home: AdminUsersScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('VIP Kim Cương'), findsOneWidget);
      expect(find.textContaining('55.000.000₫'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.insights_rounded).first);
      await tester.pumpAndSettle();

      expect(find.text('Sổ địa chỉ nhận hàng đã lưu'), findsOneWidget);
      expect(find.textContaining('Lịch sử đơn hàng (1)'), findsOneWidget);
      expect(find.textContaining('PC Đồ Hoạ RTX 4080'), findsOneWidget);
    });
  });
}

