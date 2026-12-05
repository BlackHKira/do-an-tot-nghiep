// lib/core/router.dart
// Định tuyến go_router + Route Guard (checklist 2.1).
//
// Guard đọc `users/{uid}.role` — cùng nguồn với Security Rules (không dùng
// custom claims). Lúc chưa biết đã đăng nhập chưa (`unknown`) thì giữ nguyên
// màn, tránh nháy: đợi Auth lẫn profile Firestore về rồi mới quyết định.
//
// Cơ chế: `routeGuardProvider` là Stream, bọc qua `GoRouterRefreshStream`
// thành ChangeNotifier để go_router tự chạy lại `redirect` mỗi khi đổi.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/account/account_screen.dart';
import '../features/auth/auth_screen.dart';
import '../features/auth/reset_password_screen.dart';
import '../features/cart/cart_screen.dart';
import '../features/cart/checkout_screen.dart';
import '../features/cart/order_success_screen.dart';
import '../features/cart/qr_payment_screen.dart';
import '../features/catalog/category_screen.dart';
import '../features/catalog/home_screen.dart';
import '../features/catalog/product_detail_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/info/info_screen.dart';
import '../features/orders/order_detail_screen.dart';
import '../features/orders/orders_screen.dart';
import '../features/admin/admin_break_glass_screen.dart'
    deferred as admin_break_glass;
import '../features/admin/admin_categories_screen.dart'
    deferred as admin_categories;
import '../features/admin/admin_dashboard_screen.dart'
    deferred as admin_dashboard;
import '../features/admin/admin_audit_logs_screen.dart'
    deferred as admin_audit_logs;
import '../features/admin/admin_content_screen.dart' deferred as admin_content;
import '../features/admin/admin_invoices_screen.dart'
    deferred as admin_invoices;
import '../features/admin/admin_settings_screen.dart'
    deferred as admin_settings;
import '../features/admin/admin_stores_screen.dart' deferred as admin_stores;
import '../features/admin/admin_system_overview_screen.dart'
    deferred as admin_system_overview;
import '../features/admin/admin_users_screen.dart' deferred as admin_users;
import '../features/seller/seller_inventory_screen.dart'
    deferred as seller_inventory;
import '../features/seller/seller_orders_screen.dart' deferred as seller_orders;
import '../features/seller/seller_products_screen.dart'
    deferred as seller_products;
import '../features/seller/seller_revenue_screen.dart'
    deferred as seller_revenue;
import '../features/seller/seller_shell.dart' deferred as seller_shell;
import '../features/shell/customer_shell.dart';
import '../models/user_profile.dart';
import 'firebase_providers.dart';
import 'route_guard_policy.dart';
import 'widgets/deferred_route_loader.dart';

/// Quản lý trạng thái phân quyền (Route Guard) tập trung, đồng bộ và phản ứng tức thì.
class RouteGuardNotifier extends ChangeNotifier {
  RouteGuardNotifier(this.ref) {
    final auth = ref.watch(firebaseAuthProvider);
    _authSub = auth.authStateChanges().listen((user) {
      _docSub?.cancel();
      _docSub = null;
      if (user == null) {
        _decision = const RouteGuardDecision.signedOut();
        notifyListeners();
        return;
      }
      _docSub = ref
          .read(firestoreProvider)
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .listen(
        (doc) {
          _decision = RouteGuardDecision.signedIn(
            UserProfile.fromFirestore(user.uid, doc.data() ?? {}).role,
          );
          notifyListeners();
        },
        onError: (Object error) {
          assert(() {
            debugPrint('routeGuard: lỗi khi đọc users/: $error');
            return true;
          }());
        },
      );
    });
  }

  final Ref ref;
  StreamSubscription<dynamic>? _authSub;
  StreamSubscription<dynamic>? _docSub;
  RouteGuardDecision _decision = const RouteGuardDecision.unknown();

  RouteGuardDecision get decision => _decision;

  @override
  void dispose() {
    _docSub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}

final routeGuardNotifierProvider = Provider<RouteGuardNotifier>((ref) {
  final notifier = RouteGuardNotifier(ref);
  ref.onDispose(notifier.dispose);
  return notifier;
});

final routeGuardProvider = Provider<RouteGuardDecision>((ref) {
  final notifier = ref.watch(routeGuardNotifierProvider);
  return notifier.decision;
});

/// Bọc nội dung từng route bằng SelectionArea bên trong Navigator/Overlay để
/// người dùng có thể bôi đen & sao chép tên sản phẩm, SKU, mô tả trên Web.
Widget _selectable(Widget child) => SelectionArea(child: child);

final routerProvider = Provider<GoRouter>((ref) {
  const policy = RouteGuardPolicy();
  final guardNotifier = ref.watch(routeGuardNotifierProvider);

  // Link đặt lại mật khẩu từ email đến ở dạng
  // `https://site/?oobCode=XXX&mode=resetPassword&apiKey=...`. App KHÔNG bật
  // `usePathUrlStrategy` nên nó dùng hash routing: go_router chỉ thấy vị trí
  // `/`, còn `oobCode` nằm ở query thật của URL. Vì vậy phải tự bắt, nếu không
  // bấm link sẽ chỉ ra trang chủ.
  final urlOobCode =
      kIsWeb ? Uri.base.queryParameters['oobCode'] : null;
  final urlMode = kIsWeb ? Uri.base.queryParameters['mode'] : null;
  final isResetMode =
      urlMode == null || urlMode.isEmpty || urlMode == 'resetPassword';
  final resetLink =
      (isResetMode && urlOobCode != null && urlOobCode.isNotEmpty)
          ? urlOobCode
          : null;

  var resetLinkHandled = false;

  return GoRouter(
    initialLocation: '/',
    refreshListenable: guardNotifier,
    redirect: (context, state) {
      if (!resetLinkHandled &&
          resetLink != null &&
          state.matchedLocation != '/reset-password') {
        resetLinkHandled = true;
        return '/reset-password?oobCode=${Uri.encodeQueryComponent(resetLink)}';
      }

      final decision = guardNotifier.decision;
      return policy.redirect(
        decision: decision,
        location: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const AuthScreen(),
      ),
      // Ngoài `ShellRoute`: đây là màn xác thực, không có header/footer cửa
      // hàng — cùng cách `/login` được bố trí.
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => ResetPasswordScreen(
          oobCode: state.uri.queryParameters['oobCode'] ?? resetLink,
        ),
      ),
      GoRoute(
        path: '/auth/action',
        redirect: (context, state) {
          final mode = state.uri.queryParameters['mode'] ?? urlMode;
          final code = state.uri.queryParameters['oobCode'] ?? resetLink;
          final validMode =
              mode == null || mode.isEmpty || mode == 'resetPassword';
          if (validMode && code != null && code.isNotEmpty) {
            return '/reset-password?oobCode=${Uri.encodeQueryComponent(code)}';
          }
          return '/login';
        },
      ),
      ShellRoute(
        builder: (context, state, child) => CustomerShell(
          showChat: state.uri.path != '/chat',
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => _selectable(const HomeScreen()),
          ),
          GoRoute(
            path: '/category',
            builder: (context, state) => _selectable(const CategoryScreen()),
          ),
          GoRoute(
            path: '/category/:catId',
            redirect: (context, state) {
              final catId = state.pathParameters['catId'] ?? '';
              if (catId.isEmpty || catId == 'all') return '/category';
              return '/category?cat=${Uri.encodeQueryComponent(catId)}';
            },
          ),
          GoRoute(
            path: '/product/:productId',
            builder: (context, state) => _selectable(
              ProductDetailScreen(
                productId: state.pathParameters['productId']!,
              ),
            ),
          ),
          GoRoute(
            path: '/cart',
            builder: (context, state) => _selectable(const CartScreen()),
          ),
          GoRoute(
            path: '/checkout',
            builder: (context, state) => _selectable(const CheckoutScreen()),
          ),
          GoRoute(
            path: '/qr',
            builder: (context, state) => _selectable(const QrPaymentScreen()),
          ),
          GoRoute(
            path: '/order-success',
            builder: (context, state) =>
                _selectable(const OrderSuccessScreen()),
          ),
          GoRoute(
            path: '/orders',
            builder: (context, state) => _selectable(const OrdersScreen()),
          ),
          GoRoute(
            path: '/order/:orderId',
            builder: (context, state) => _selectable(
              OrderDetailScreen(
                orderId: state.pathParameters['orderId']!,
              ),
            ),
          ),
          GoRoute(
            path: '/account',
            builder: (context, state) => _selectable(const AccountScreen()),
          ),
          GoRoute(
            path: '/chat',
            builder: (context, state) => _selectable(const ChatScreen()),
          ),
          GoRoute(
            path: '/info',
            redirect: (context, state) => '/info/about',
          ),
          GoRoute(
            path: '/info/:topic',
            builder: (context, state) {
              final topic = state.pathParameters['topic'] ?? 'about';
              return _selectable(
                InfoScreen(
                  key: ValueKey(topic),
                  topicId: topic,
                ),
              );
            },
          ),
        ],
      ),
      // Phân hệ Người bán & Quản trị viên (Tải lười Deferred Loading giúp giảm
      // dung lượng bundle `main.dart.js` ban đầu cho Khách hàng trên Flutter Web).
      ShellRoute(
        builder: (context, state, child) => DeferredRouteLoader(
          libraryKey: 'seller_shell',
          loadLibrary: seller_shell.loadLibrary,
          loadingLabel: 'Đang tải không gian quản trị...',
          builder: () => _selectable(seller_shell.SellerShell(child: child)),
        ),
        routes: [
          GoRoute(
            path: '/seller',
            redirect: (context, state) => '/seller/dashboard',
          ),
          GoRoute(
            path: '/seller/dashboard',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'admin_dashboard',
              loadLibrary: admin_dashboard.loadLibrary,
              builder: () => admin_dashboard.AdminDashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/seller/orders',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'seller_orders',
              loadLibrary: seller_orders.loadLibrary,
              builder: () => seller_orders.SellerOrdersScreen(),
            ),
          ),
          GoRoute(
            path: '/seller/products',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'seller_products',
              loadLibrary: seller_products.loadLibrary,
              builder: () => seller_products.SellerProductsScreen(),
            ),
          ),
          GoRoute(
            path: '/seller/inventory',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'seller_inventory',
              loadLibrary: seller_inventory.loadLibrary,
              builder: () => seller_inventory.SellerInventoryScreen(),
            ),
          ),
          GoRoute(
            path: '/seller/revenue',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'seller_revenue',
              loadLibrary: seller_revenue.loadLibrary,
              builder: () => seller_revenue.SellerRevenueScreen(),
            ),
          ),
          // Các phân hệ Quản trị viên (Admin Panel §6.1)
          GoRoute(
            path: '/admin',
            redirect: (context, state) => '/admin/dashboard',
          ),
          GoRoute(
            path: '/admin/dashboard',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'admin_system_overview',
              loadLibrary: admin_system_overview.loadLibrary,
              builder: () => admin_system_overview.AdminSystemOverviewScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/users',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'admin_users',
              loadLibrary: admin_users.loadLibrary,
              builder: () => admin_users.AdminUsersScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/categories',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'admin_categories',
              loadLibrary: admin_categories.loadLibrary,
              builder: () => admin_categories.AdminCategoriesScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/invoices',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'admin_invoices',
              loadLibrary: admin_invoices.loadLibrary,
              builder: () => admin_invoices.AdminInvoicesScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/stores',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'admin_stores',
              loadLibrary: admin_stores.loadLibrary,
              builder: () => admin_stores.AdminStoresScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/break-glass',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'admin_break_glass',
              loadLibrary: admin_break_glass.loadLibrary,
              builder: () => admin_break_glass.AdminBreakGlassScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/content',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'admin_content',
              loadLibrary: admin_content.loadLibrary,
              builder: () => admin_content.AdminContentScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/settings',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'admin_settings',
              loadLibrary: admin_settings.loadLibrary,
              builder: () => admin_settings.AdminSettingsScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/audit-logs',
            builder: (context, state) => DeferredRouteLoader(
              libraryKey: 'admin_audit_logs',
              loadLibrary: admin_audit_logs.loadLibrary,
              builder: () => admin_audit_logs.AdminAuditLogsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});
