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

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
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
    ],
  );
});
