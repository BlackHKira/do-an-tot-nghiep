import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/repositories/cart_repository.dart';

Future<SharedPreferences> _makePrefs(Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  return SharedPreferences.getInstance();
}

Future<ProviderContainer> _makeContainer(Map<String, Object> values) async {
  final prefs = await _makePrefs(values);
  final c = ProviderContainer(overrides: [
    authStateProvider.overrideWith((ref) => Stream.value(null)),
    cartRepositoryProvider.overrideWithValue(_NoopCartRepository()),
    sharedPrefsProvider.overrideWith((ref) => Future.value(prefs)),
  ]);
  // Wait for async notifier builds.
  await c.read(cartSelectionProvider.notifier).future;
  return c;
}

void main() {
  group('cart selection logic (unit)', () {
    test('toggle selects/deselects one item', () async {
      final container = await _makeContainer({});
      addTearDown(container.dispose);

      await container.read(cartSelectionProvider.notifier).selectAll(['g1', 'g2']);
      await Future.delayed(const Duration(milliseconds: 10));
      expect(container.read(cartSelectionProvider.notifier).state.value, {'g1', 'g2'});

      await container.read(cartSelectionProvider.notifier).toggle('g1');
      expect(container.read(cartSelectionProvider.notifier).state.value, {'g2'});
      await container.read(cartSelectionProvider.notifier).toggle('g1');
      expect(container.read(cartSelectionProvider.notifier).state.value, {'g1', 'g2'});
    });

    test('add new item -> auto ticks tat ca gio hang', () async {
      final container = await _makeContainer({});
      addTearDown(container.dispose);

      container.read(cartProvider.notifier).replaceAll([
        const CartEntry(productId: 'g1', quantity: 1),
        const CartEntry(productId: 'g2', quantity: 1),
      ]);
      await Future.delayed(const Duration(milliseconds: 50));
      expect(container.read(cartProvider), {'g1': 1, 'g2': 1});
      expect(container.read(cartSelectionProvider.notifier).state.value, {'g1', 'g2'});

      container.read(cartProvider.notifier).add('g3');
      await Future.delayed(const Duration(milliseconds: 50));
      expect(container.read(cartProvider), {'g1': 1, 'g2': 1, 'g3': 1});
      expect(container.read(cartSelectionProvider.notifier).state.value, {'g1', 'g2', 'g3'});
    });

    test('remove item -> pruned from selection', () async {
      final container = await _makeContainer({});
      addTearDown(container.dispose);

      container.read(cartProvider.notifier).replaceAll([
        const CartEntry(productId: 'g1', quantity: 1),
        const CartEntry(productId: 'g2', quantity: 1),
      ]);
      await Future.delayed(const Duration(milliseconds: 50));

      container.read(cartProvider.notifier).remove('g2');
      await Future.delayed(const Duration(milliseconds: 50));

      expect(container.read(cartProvider).containsKey('g2'), isFalse);
      expect(container.read(cartSelectionProvider.notifier).state.value, {'g1'});
    });

    test('selection persists across reload (SharedPreferences)', () async {
      final container = await _makeContainer({'cart_selection': ['g1', 'g2']});
      addTearDown(container.dispose);

      final value = await container.read(cartSelectionProvider.notifier).future;
      expect(value, {'g1', 'g2'});
    });

    test('clear empties selection', () async {
      final container = await _makeContainer({});
      addTearDown(container.dispose);

      container.read(cartProvider.notifier).replaceAll([
        const CartEntry(productId: 'g1', quantity: 1),
        const CartEntry(productId: 'g2', quantity: 1),
      ]);
      await Future.delayed(const Duration(milliseconds: 50));
      expect(container.read(cartSelectionProvider.notifier).state.value, isNotEmpty);

      container.read(cartProvider.notifier).clear();
      await Future.delayed(const Duration(milliseconds: 50));
      expect(container.read(cartProvider), isEmpty);
      expect(container.read(cartSelectionProvider.notifier).state.value, isEmpty);
    });
  });
}

class _NoopCartRepository extends CartRepository {}