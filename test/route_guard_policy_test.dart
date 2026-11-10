import 'package:flutter_test/flutter_test.dart';
import 'package:do_an_tot_nghiem/core/route_guard_policy.dart';
import 'package:do_an_tot_nghiem/models/user_profile.dart';

void main() {
  const policy = RouteGuardPolicy();

  group('isPrivate / requiredRole', () {
    test('route catalog la public', () {
      expect(policy.isPublic('/'), isTrue);
      expect(policy.isPublic('/category'), isTrue);
      expect(policy.isPublic('/product/abc123'), isTrue);
      expect(policy.isPublic('/cart'), isTrue);
      expect(policy.isPublic('/chat'), isTrue);
      expect(policy.isPublic('/login'), isTrue);
    });

    test('route cua khach hang la private', () {
      for (final path in [
        '/checkout',
        '/qr',
        '/order-success',
        '/orders',
        '/order/abc123',
        '/account',
      ]) {
        expect(policy.isPrivate(path), isTrue, reason: path);
      }
    });

    test('route theo vai tro nhan dung role', () {
      expect(policy.requiredRole('/seller'), UserRole.seller);
      expect(policy.requiredRole('/admin'), UserRole.admin);
      expect(policy.requiredRole('/'), isNull);
      expect(policy.requiredRole('/orders'), isNull);
    });
  });

  group('redirect — chua dang nhap', () {
    const decision = RouteGuardDecision.signedOut();

    test('xem catalog binh thuong', () {
      expect(policy.redirect(decision: decision, location: '/'), isNull);
      expect(policy.redirect(decision: decision, location: '/category'), isNull);
      expect(policy.redirect(decision: decision, location: '/cart'), isNull);
      expect(policy.redirect(decision: decision, location: '/chat'), isNull);
    });

    test('route private bi da ve /login', () {
      expect(policy.redirect(decision: decision, location: '/checkout'), '/login');
      expect(policy.redirect(decision: decision, location: '/orders'), '/login');
      expect(policy.redirect(decision: decision, location: '/account'), '/login');
      expect(policy.redirect(decision: decision, location: '/order/abc'), '/login');
    });

    test('route theo vai tro cung bi da ve /login', () {
      expect(policy.redirect(decision: decision, location: '/seller'), '/login');
      expect(policy.redirect(decision: decision, location: '/admin'), '/login');
    });
  });

  group('redirect — da dang nhap', () {
    const customer = RouteGuardDecision.signedIn(UserRole.customer);
    const seller = RouteGuardDecision.signedIn(UserRole.seller);
    const admin = RouteGuardDecision.signedIn(UserRole.admin);

    test('customer vao duoc route rieng cua minh', () {
      expect(policy.redirect(decision: customer, location: '/checkout'), isNull);
      expect(policy.redirect(decision: customer, location: '/orders'), isNull);
      expect(policy.redirect(decision: customer, location: '/account'), isNull);
    });

    test('customer khong vao duoc panel seller/admin', () {
      expect(policy.redirect(decision: customer, location: '/seller'), '/');
      expect(policy.redirect(decision: customer, location: '/admin'), '/');
    });

    test('customer truy cap route cua khach bi dua ve trang chu', () {
      // Khong phai customer (seller dang test) thi khong vao duoc /checkout.
      expect(policy.redirect(decision: seller, location: '/checkout'), '/');
      expect(policy.redirect(decision: admin, location: '/orders'), '/');
    });

    test('seller vao duoc panel seller', () {
      expect(policy.redirect(decision: seller, location: '/seller'), isNull);
      expect(policy.redirect(decision: seller, location: '/admin'), '/seller');
    });

    test('admin vao duoc panel admin', () {
      expect(policy.redirect(decision: admin, location: '/admin'), isNull);
      // Admin là super admin: cũng mở được panel seller để vận hành toàn hệ thống.
      expect(policy.redirect(decision: admin, location: '/seller'), isNull);
    });

    test('dang o /login thi ve trang chu (seller/admin ve panel cua ho)', () {
      expect(policy.redirect(decision: customer, location: '/login'), '/');
      expect(policy.redirect(decision: seller, location: '/login'), '/');
      expect(policy.redirect(decision: admin, location: '/login'), '/');
    });
  });

  group('redirect — chua ro trang thai', () {
    test('dung yen, khong nhay man hinh', () {
      expect(
        policy.redirect(
          decision: const RouteGuardDecision.unknown(),
          location: '/checkout',
        ),
        isNull,
      );
    });
  });
}
