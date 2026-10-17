// lib/features/catalog/category_screen.dart
// Danh sÃ¡ch sáº£n pháº©m theo danh má»¥c / tÃ¬m kiáº¿m (GÄ2.1).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/cart/cart_controller.dart';
import '../shell/web_footer.dart';
import './catalog_providers.dart';
import 'widgets/product_card.dart';

class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({super.key});

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final q = GoRouterState.of(context).uri.queryParameters['q'] ?? '';
    if (_searchController.text != q) {
      _searchController
        ..text = q
        ..selection = TextSelection.collapsed(offset: q.length);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch(String raw) {
    final q = raw.trim();
    final params = <String, String>{};
    if (q.isNotEmpty) params['q'] = q;
    context.go('/category?${Uri(queryParameters: params).query}');
  }

  @override
  Widget build(BuildContext context) {
    final cat = GoRouterState.of(context).uri.queryParameters['cat'];
    final query = GoRouterState.of(context).uri.queryParameters['q'];
    if (query != null && _searchController.text != query) {
      _searchController
        ..text = query
        ..selection = TextSelection.collapsed(offset: query.length);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        children: [
          _SearchBar(controller: _searchController, onSubmit: _submitSearch),
          const SizedBox(height: 12),
          const _CategoryChips(),
          const SizedBox(height: 12),
          _ResultsBody(cat: cat, query: query),
          const SizedBox(height: 20),
          const WebFooter(),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller, required this.onSubmit});

  final TextEditingController controller;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: onSubmit,
            decoration: InputDecoration(
              hintText: 'TÃ¬m theo tÃªn / SKU sáº£n pháº©m',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: () => onSubmit(controller.text),
          child: const Text('TÃ¬m'),
        ),
      ],
    );
  }
}

class _CategoryChips extends ConsumerWidget {
  const _CategoryChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    return categories.when(
      loading: () => const SizedBox(
        height: 36,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (e, _) => Text(
        'ChÆ°a táº£i Ä‘Æ°á»£c danh má»¥c: $e',
        style: const TextStyle(fontSize: 12, color: Color(0xFFB91C1C)),
      ),
      data: (list) {
        if (list.isEmpty) return const SizedBox.shrink();
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in list)
              ActionChip(
                label: Text(c.name),
                onPressed: () => context.go('/category?cat=${Uri.encodeComponent(c.id)}'),
              ),
            ActionChip(
              label: const Text('Táº¥t cáº£'),
              onPressed: () => context.go('/category'),
            ),
          ],
        );
      },
    );
  }
}

class _ResultsBody extends ConsumerWidget {
  const _ResultsBody({required this.cat, required this.query});

  final String? cat;
  final String? query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasQuery = query?.trim().isNotEmpty ?? false;
    final hasCat = cat?.trim().isNotEmpty ?? false;

    if (!hasCat && !hasQuery) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Nháº­p tá»« khÃ³a hoáº·c chá»n danh má»¥c Ä‘á»ƒ xem sáº£n pháº©m.',
            style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
          ),
        ),
      );
    }

    final itemsProvider = hasQuery
        ? productSearchItemsProvider(query!)
        : categoryProductsProvider(cat!);

    final itemsAsync = ref.watch(itemsProvider);

    return itemsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => _ErrorBox(
        detail: '$e',
        onRetry: () {
          if (hasQuery) {
            ref.invalidate(productSearchFutureProvider(query!));
            ref.invalidate(productSearchItemsProvider(query!));
          } else if (hasCat) {
            ref.invalidate(categoryProductsStreamProvider(cat!));
            ref.invalidate(categoryProductsProvider(cat!));
          }
        },
      ),
      data: (items) {
        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'KhÃ´ng cÃ³ sáº£n pháº©m nÃ o phÃ¹ há»£p.',
                style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
              ),
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = (constraints.maxWidth / 220).floor().clamp(1, 4);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.7,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return ProductCard(
                  item: item,
                  onTap: () => context.go('/product/${item.product.id}'),
                  onAddToCart: () =>
                      ref.read(cartProvider.notifier).add(item.product.id),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.detail, required this.onRetry});

  final String detail;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'KhÃ´ng táº£i Ä‘Æ°á»£c sáº£n pháº©m.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFFB91C1C),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: onRetry, child: const Text('Thá»­ láº¡i')),
        ],
      ),
    );
  }
}