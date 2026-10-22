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
import '../features/orders/order_detail_screen.dart';
import '../features/orders/orders_screen.dart';
import '../features/admin/admin_break_glass_screen.dart';
import '../features/admin/admin_settings_screen.dart';
import '../features/admin/admin_stores_screen.dart';
import '../features/admin/admin_users_screen.dart';
import '../features/seller/seller_inventory_screen.dart';
import '../features/seller/seller_orders_screen.dart';
import '../features/seller/seller_products_screen.dart';
import '../features/seller/seller_shell.dart';
import '../features/shell/customer_shell.dart';
import '../models/user_profile.dart';
import 'firebase_providers.dart';
import 'route_guard_policy.dart';

/// Stream trạng thái guard — tách riêng để `GoRouterRefreshStream` lắng nghe
/// được (Riverpod 3 không cho `.stream` trên StreamProvider).
final routeGuardStreamProvider = Provider<Stream<RouteGuardDecision>>((ref) {
  final auth = ref.watch(firebaseAuthProvider);
  return auth.authStateChanges().asyncExpand((user) {
    if (user == null) {
      return Stream.value(const RouteGuardDecision.signedOut());
    }
    return ref
        .watch(firestoreProvider)
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .map((doc) => RouteGuardDecision.signedIn(
              UserProfile.fromFirestore(user.uid, doc.data() ?? {}).role,
            ));
  })
      // `snapshots()` phát lỗi (mất mạng, chặn quyền, hết quota) thì
      // `asyncExpand` truyền lỗi lên và stream guard CHẾT VĨNH VIỄN — không còn
      // redirect nữa mà không có báo lỗi gì, đúng triệu chứng "bấm Đăng nhập
      // không có sự kiện". `handleError` nuốt lỗi, giữ nguyên quyết định cũ;
      // `authStateChanges()` vẫn sống nên lần emit sau tự hồi.
      .handleError((Object error) {
    assert(() {
      debugPrint('routeGuard: lỗi khi đọc users/: $error');
      return true;
    }());
  });
});

/// Trạng thái guard cho người đang dùng app.
final StreamProvider<RouteGuardDecision> routeGuardProvider =
    StreamProvider<RouteGuardDecision>((ref) {
  return ref.watch(routeGuardStreamProvider);
});

/// Cầu nối Stream -> ChangeNotifier để go_router tự chạy lại redirect.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  const policy = RouteGuardPolicy();
  final refresh =
      GoRouterRefreshStream(ref.watch(routeGuardStreamProvider));
  ref.onDispose(refresh.dispose);

  // Link đặt lại mật khẩu từ email đến ở dạng
  // `https://site/?oobCode=XXX&mode=resetPassword&apiKey=...`. App KHÔNG bật
  // `usePathUrlStrategy` nên nó dùng hash routing: go_router chỉ thấy vị trí
  // `/`, còn `oobCode` nằm ở query thật của URL. Vì vậy phải tự bắt, nếu không
  // bấm link sẽ chỉ ra trang chủ.
  //
  // Chỉ đọc một lần lúc khởi động: ngay sau lần điều hướng đầu tiên, go_router
  // đưa cả path lẫn query vào phần hash, nên `Uri.base.queryParameters` trống.
  final urlOobCode =
      kIsWeb ? Uri.base.queryParameters['oobCode'] : null;
  final resetLink =
      (urlOobCode == null || urlOobCode.isEmpty) ? null : urlOobCode;

  // Cờ chặn bắt lại: nếu không, mỗi lần khách bấm "Về trang đăng nhập" ở màn
  // đặt lại mật khẩu lại bị ném ngược về `/reset-password` — vì `resetLink` vẫn
  // còn giá trị trong closure.
  var resetLinkHandled = false;

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      if (!resetLinkHandled &&
          resetLink != null &&
          state.matchedLocation != '/reset-password') {
        resetLinkHandled = true;
        return '/reset-password?oobCode=${Uri.encodeQueryComponent(resetLink)}';
      }

      final decision = ref.read(routeGuardProvider).value ??
          const RouteGuardDecision.unknown();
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
        builder: (context, state, child) => CustomerShell(child: child),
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
        ],
      ),
      // Phân hệ Người bán (Seller Panel)
      ShellRoute(
        builder: (context, state, child) => SellerShell(child: child),
        routes: [
          GoRoute(
            path: '/seller',
            builder: (context, state) => const SellerOrdersScreen(),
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
          // Các phân hệ Quản trị viên (Admin Panel §6.1)
          GoRoute(
            path: '/admin',
            redirect: (context, state) => '/admin/users',
          ),
          GoRoute(
            path: '/admin/users',
            builder: (context, state) => const AdminUsersScreen(),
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
            path: '/admin/settings',
            builder: (context, state) => const AdminSettingsScreen(),
          ),
        ],
      ),
    ],
  );
});
