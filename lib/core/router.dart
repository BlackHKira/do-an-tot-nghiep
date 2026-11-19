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
import '../features/admin/admin_break_glass_screen.dart';
import '../features/admin/admin_categories_screen.dart';
import '../features/admin/admin_dashboard_screen.dart';
import '../features/admin/admin_audit_logs_screen.dart';
import '../features/admin/admin_content_screen.dart';
import '../features/admin/admin_invoices_screen.dart';
import '../features/admin/admin_settings_screen.dart';
import '../features/admin/admin_stores_screen.dart';
import '../features/admin/admin_system_overview_screen.dart';
import '../features/admin/admin_users_screen.dart';
import '../features/seller/seller_inventory_screen.dart';
import '../features/seller/seller_orders_screen.dart';
import '../features/seller/seller_products_screen.dart';
import '../features/seller/seller_revenue_screen.dart';
import '../features/seller/seller_shell.dart';
import '../features/shell/customer_shell.dart';
import '../models/user_profile.dart';
import 'firebase_providers.dart';
import 'route_guard_policy.dart';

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
  final resetLink =
      (urlOobCode == null || urlOobCode.isEmpty) ? null : urlOobCode;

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
      ShellRoute(
        builder: (context, state, child) => CustomerShell(
          showChat: state.uri.path != '/chat',
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/category',
            builder: (context, state) => const CategoryScreen(),
          ),
          GoRoute(
            path: '/product/:productId',
            builder: (context, state) => ProductDetailScreen(
              productId: state.pathParameters['productId']!,
            ),
          ),
          GoRoute(
            path: '/cart',
            builder: (context, state) => const CartScreen(),
          ),
          GoRoute(
            path: '/checkout',
            builder: (context, state) => const CheckoutScreen(),
          ),
          GoRoute(
            path: '/qr',
            builder: (context, state) => const QrPaymentScreen(),
          ),
          GoRoute(
            path: '/order-success',
            builder: (context, state) => const OrderSuccessScreen(),
          ),
          GoRoute(
            path: '/orders',
            builder: (context, state) => const OrdersScreen(),
          ),
          GoRoute(
            path: '/order/:orderId',
            builder: (context, state) => OrderDetailScreen(
              orderId: state.pathParameters['orderId']!,
            ),
          ),
          GoRoute(
            path: '/account',
            builder: (context, state) => const AccountScreen(),
          ),
          GoRoute(
            path: '/chat',
            builder: (context, state) => const ChatScreen(),
          ),
          GoRoute(
            path: '/info',
            redirect: (context, state) => '/info/about',
          ),
          GoRoute(
            path: '/info/:topic',
            builder: (context, state) {
              final topic = state.pathParameters['topic'] ?? 'about';
              return InfoScreen(
                key: ValueKey(topic),
                topicId: topic,
              );
            },
          ),
        ],
      ),
      // Phân hệ Người bán (Seller Panel)
      ShellRoute(
        builder: (context, state, child) => SellerShell(child: child),
        routes: [
          GoRoute(
            path: '/seller',
            redirect: (context, state) => '/seller/dashboard',
          ),
          GoRoute(
            path: '/seller/dashboard',
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: '/seller/orders',
            builder: (context, state) => const SellerOrdersScreen(),
          ),
          GoRoute(
            path: '/seller/products',
            builder: (context, state) => const SellerProductsScreen(),
          ),
          GoRoute(
            path: '/seller/inventory',
            builder: (context, state) => const SellerInventoryScreen(),
          ),
          GoRoute(
            path: '/seller/revenue',
            builder: (context, state) => const SellerRevenueScreen(),
          ),
          // Các phân hệ Quản trị viên (Admin Panel §6.1)
          GoRoute(
            path: '/admin',
            redirect: (context, state) => '/admin/dashboard',
          ),
          GoRoute(
            path: '/admin/dashboard',
            builder: (context, state) => const AdminSystemOverviewScreen(),
          ),
          GoRoute(
            path: '/admin/users',
            builder: (context, state) => const AdminUsersScreen(),
          ),
          GoRoute(
            path: '/admin/categories',
            builder: (context, state) => const AdminCategoriesScreen(),
          ),
          GoRoute(
            path: '/admin/invoices',
            builder: (context, state) => const AdminInvoicesScreen(),
          ),
          GoRoute(
            path: '/admin/stores',
            builder: (context, state) => const AdminStoresScreen(),
          ),
          GoRoute(
            path: '/admin/break-glass',
            builder: (context, state) => const AdminBreakGlassScreen(),
          ),
          GoRoute(
            path: '/admin/content',
            builder: (context, state) => const AdminContentScreen(),
          ),
          GoRoute(
            path: '/admin/settings',
            builder: (context, state) => const AdminSettingsScreen(),
          ),
          GoRoute(
            path: '/admin/audit-logs',
            builder: (context, state) => const AdminAuditLogsScreen(),
          ),
        ],
      ),
    ],
  );
});
