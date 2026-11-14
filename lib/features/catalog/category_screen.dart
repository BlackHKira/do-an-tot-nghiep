// lib/features/catalog/category_screen.dart
// Danh sách sản phẩm theo danh mục / tìm kiếm (GĐ 2.1).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../features/cart/cart_controller.dart';
import '../../models/catalog_item.dart';
import '../../models/category.dart';
import '../shell/customer_shell.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'catalog_providers.dart';
import 'widgets/product_card.dart';

const _kCategoryIcons = <String, IconData>{
  'dien-thoai': Icons.phone_iphone_rounded,
  'laptop': Icons.laptop_mac_rounded,
  'may-tinh-bang': Icons.tablet_mac_rounded,
  'linh-kien-pc': Icons.memory_rounded,
  'pc-nguyen-bo': Icons.desktop_windows_rounded,
  'pc-gaming': Icons.desktop_windows_rounded,
  'pc-mini': Icons.desktop_windows_rounded,
  'man-hinh': Icons.tv_rounded,
  'gaming-gear': Icons.sports_esports_rounded,
  'am-thanh': Icons.headphones_rounded,
  'camera': Icons.photo_camera_rounded,
  'smartwatch': Icons.watch_rounded,
  'phu-kien': Icons.devices_other_rounded,
};

String _categoryRoute({String? cat, String? query}) {
  final params = <String, String>{};
  final q = query?.trim() ?? '';
  if (q.isNotEmpty) params['q'] = q;
  if (cat != null && cat.isNotEmpty) params['cat'] = cat;
  return '/category?${Uri(queryParameters: params).query}';
}

class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({super.key});

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncQueryText(GoRouterState.of(context).uri.queryParameters['q'] ?? '');
  }

  void _syncQueryText(String q) {
    if (_searchController.text != q) {
      _searchController
        ..text = q
        ..selection = TextSelection.collapsed(offset: q.length);
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _submitSearch(raw);
    });
  }

  void _submitSearch(String raw) {
    _searchDebounce?.cancel();
    final cat = GoRouterState.of(context).uri.queryParameters['cat'];
    context.go(_categoryRoute(cat: cat, query: raw));
  }

  @override
  Widget build(BuildContext context) {
    final uri = GoRouterState.of(context).uri;
    final cat = uri.queryParameters['cat'];
    final query = uri.queryParameters['q'];
    if (query != null) _syncQueryText(query);

    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final currentCat = categories.where((c) => c.id == cat).firstOrNull;
    final currentCategoryName = currentCat?.name ?? cat ?? 'Tất cả sản phẩm';

    final hasShellHeader =
        context.findAncestorWidgetOfExactType<CustomerShell>() != null;
    final isWebWithHeader =
        hasShellHeader && MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => context.go('/'),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.home_outlined,
                                  size: 16, color: AppColors.ink3),
                              SizedBox(width: 4),
                              Text('Trang chủ',
                                  style: TextStyle(
                                      fontSize: 13, color: AppColors.ink3)),
                            ],
                          ),
                        ),
                        const Text('  /  ',
                            style: TextStyle(
                                color: AppColors.ink4, fontSize: 13)),
                        Text(
                          currentCategoryName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isWebWithHeader) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            textInputAction: TextInputAction.search,
                            onChanged: _onSearchChanged,
                            onSubmitted: _submitSearch,
                            decoration: InputDecoration(
                              hintText: 'Tìm theo tên / SKU sản phẩm',
                              prefixIcon: const Icon(Icons.search),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => _submitSearch(_searchController.text),
                          child: const Text('Tìm'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  CustomerCard(
                    padding: const EdgeInsets.all(12),
                    radius: 10,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                    child: _CategoryChips(selectedCat: cat, query: query),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 18, bottom: 12),
                    child: Row(
                      children: [
                        Text(
                          currentCategoryName,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink1,
                            letterSpacing: -0.5,
                          ),
                        ),
                        if (query != null && query.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.brand50,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.brand200),
                            ),
                            child: Text(
                              'Từ khóa: "$query"',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.brand600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _ResultsBody(cat: cat, query: query),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          const WebFooter(),
        ],
      ),
    );
  }
}

class _CategoryChips extends ConsumerWidget {
  const _CategoryChips({this.selectedCat, this.query});

  final String? selectedCat;
  final String? query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(activeCategoriesProvider).when(
          loading: () => const SizedBox(
            height: 40,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (e, _) => Text(
            'Chưa tải được danh mục: $e',
            style: const TextStyle(fontSize: 12, color: AppColors.errDark),
          ),
          data: (list) {
            if (list.isEmpty) return const SizedBox.shrink();
            final hasSelected = selectedCat != null && selectedCat!.isNotEmpty;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final c in list)
                  _buildChip(
                    context: context,
                    icon: _kCategoryIcons[c.id] ?? Icons.devices_rounded,
                    label: c.name,
                    isSelected: selectedCat == c.id,
                    targetCat: selectedCat == c.id ? null : c.id,
                  ),
                _buildChip(
                  context: context,
                  icon: Icons.apps_rounded,
                  label: 'Tất cả',
                  isSelected: !hasSelected,
                  targetCat: null,
                ),
              ],
            );
          },
        );
  }

  Widget _buildChip({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isSelected,
    required String? targetCat,
  }) {
    const activeRed = Color(0xFFD70018);
    return ActionChip(
      avatar: Icon(
        icon,
        size: 18,
        color: isSelected ? activeRed : AppColors.ink3,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          color: isSelected ? activeRed : const Color(0xFF1E293B),
        ),
      ),
      backgroundColor: isSelected ? const Color(0xFFFEF2F2) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected ? activeRed : AppColors.line2,
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      onPressed: () =>
          context.go(_categoryRoute(cat: targetCat, query: query)),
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
            'Nhập từ khóa hoặc chọn danh mục để xem sản phẩm.',
            style: TextStyle(fontSize: 14, color: AppColors.ink3),
          ),
        ),
      );
    }

    final AsyncValue<List<CatalogItem>> itemsAsync;
    if (hasCat && !hasQuery) {
      itemsAsync = ref.watch(categoryProductsProvider(cat!));
    } else if (!hasCat && hasQuery) {
      itemsAsync = ref.watch(productSearchItemsProvider(query!));
    } else {
      itemsAsync = ref.watch(productSearchItemsProvider(query!)).whenData(
          (items) => items.where((item) => item.product.categoryId == cat).toList());
    }

    return itemsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => CatalogErrorBox(
        title: 'Không tải được sản phẩm.',
        detail: '$e',
        margin: const EdgeInsets.all(12),
        onRetry: () {
          if (hasQuery) {
            ref.read(catalogRepositoryProvider).invalidateProductCache();
            ref.invalidate(allCatalogProductsProvider);
            ref.invalidate(productSearchFutureProvider(query!));
            ref.invalidate(productSearchItemsProvider(query!));
          }
          if (hasCat) {
            ref.invalidate(categoryProductsStreamProvider(cat!));
            ref.invalidate(categoryProductsProvider(cat!));
          }
        },
      ),
      data: (items) {
        if (items.isEmpty) {
          if (hasCat && hasQuery) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.search_off_rounded,
                        size: 48, color: AppColors.ink4),
                    const SizedBox(height: 12),
                    Text(
                      'Không tìm thấy sản phẩm nào khớp với từ khóa "$query" trong danh mục này.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.ink3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.search, size: 16),
                          label: Text('Tìm "$query" trên tất cả danh mục'),
                          onPressed: () =>
                              context.go(_categoryRoute(query: query)),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brand600,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.category_outlined, size: 16),
                          label: const Text('Xem tất cả trong danh mục này'),
                          onPressed: () => context.go(_categoryRoute(cat: cat)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text(
                'Không có sản phẩm nào phù hợp.',
                style: TextStyle(fontSize: 14, color: AppColors.ink3),
              ),
            ),
          );
        }

        return LayoutBuilder(
          builder: (_, constraints) {
            final crossAxisCount =
                (constraints.maxWidth / 220).floor().clamp(1, 5);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.72,
              ),
              itemCount: items.length,
              itemBuilder: (_, index) {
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
