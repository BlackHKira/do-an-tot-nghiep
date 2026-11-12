// lib/features/catalog/category_screen.dart
// Danh sách sản phẩm theo danh mục / tìm kiếm chuẩn CellphoneS (GĐ 2.1).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/cart/cart_controller.dart';
import '../../models/catalog_item.dart';
import '../../models/category.dart';
import '../shell/customer_shell.dart';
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
  Timer? _searchDebounce;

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
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _submitSearch(raw);
    });
  }

  void _submitSearch(String raw) {
    _searchDebounce?.cancel();
    final q = raw.trim();
    final cat = GoRouterState.of(context).uri.queryParameters['cat'];
    final params = <String, String>{};
    if (q.isNotEmpty) params['q'] = q;
    if (cat != null && cat.isNotEmpty) params['cat'] = cat;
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

    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final currentCat = categories.where((c) => c.id == cat).firstOrNull;
    final currentCategoryName = currentCat?.name ?? cat ?? 'Tất cả sản phẩm';

    // Kiểm tra xem có đang ở trên Web bên trong CustomerShell không (Header đã có ô tìm kiếm)
    final hasShellHeader = context.findAncestorWidgetOfExactType<CustomerShell>() != null;
    final isWebWithHeader = hasShellHeader && MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Breadcrumbs: Trang chủ / Tên danh mục (chuẩn CellphoneS)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => context.go('/'),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.home_outlined, size: 16, color: Color(0xFF64748B)),
                              SizedBox(width: 4),
                              Text('Trang chủ', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                            ],
                          ),
                        ),
                        const Text('  /  ', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
                        Text(
                          currentCategoryName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. Ô tìm kiếm: Chỉ hiện khi ở mobile hoặc trong test độc lập (tránh lặp lại với Header web)
                  if (!isWebWithHeader) ...[
                    _SearchBar(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      onSubmit: _submitSearch,
                    ),
                    const SizedBox(height: 12),
                  ],

                  // 3. Khung chuyển đổi danh mục nhanh dạng hộp có icon (chuẩn CellphoneS ảnh 2)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: _CategoryChips(selectedCat: cat, query: query),
                  ),

                  // 4. Tiêu đề danh mục & Tag từ khóa tìm kiếm (nếu có)
                  Padding(
                    padding: const EdgeInsets.only(top: 18, bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          currentCategoryName,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.5,
                          ),
                        ),
                        if (query != null && query.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFBFDBFE)),
                            ),
                            child: Text(
                              'Từ khóa: "$query"',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // 5. Danh sách sản phẩm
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

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onSubmit,
    this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmit;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onChanged: onChanged,
            onSubmitted: onSubmit,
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
          onPressed: () => onSubmit(controller.text),
          child: const Text('Tìm'),
        ),
      ],
    );
  }
}

class _CategoryChips extends ConsumerWidget {
  const _CategoryChips({this.selectedCat, this.query});

  final String? selectedCat;
  final String? query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(activeCategoriesProvider);
    return categories.when(
      loading: () => const SizedBox(
        height: 40,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (e, _) => Text(
        'Chưa tải được danh mục: $e',
        style: const TextStyle(fontSize: 12, color: Color(0xFFB91C1C)),
      ),
      data: (list) {
        if (list.isEmpty) return const SizedBox.shrink();
        final hasSelectedCat = selectedCat != null && selectedCat!.isNotEmpty;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final c in list)
              _buildCategoryChip(
                context: context,
                category: c,
                isSelected: selectedCat == c.id,
                query: query,
              ),
            _buildAllChip(
              context: context,
              isSelected: !hasSelectedCat,
              query: query,
            ),
          ],
        );
      },
    );
  }

  Widget _buildCategoryChip({
    required BuildContext context,
    required Category category,
    required bool isSelected,
    required String? query,
  }) {
    return ActionChip(
      avatar: Icon(
        _getCategoryIcon(category.id),
        size: 18,
        color: isSelected ? const Color(0xFFD70018) : const Color(0xFF64748B),
      ),
      label: Text(
        category.name,
        style: TextStyle(
          fontSize: 13,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          color: isSelected ? const Color(0xFFD70018) : const Color(0xFF1E293B),
        ),
      ),
      backgroundColor: isSelected ? const Color(0xFFFEF2F2) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected ? const Color(0xFFD70018) : const Color(0xFFCBD5E1),
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      onPressed: () {
        final params = <String, String>{};
        if (query != null && query.trim().isNotEmpty) {
          params['q'] = query.trim();
        }
        if (!isSelected) {
          params['cat'] = category.id;
        }
        context.go('/category?${Uri(queryParameters: params).query}');
      },
    );
  }

  Widget _buildAllChip({
    required BuildContext context,
    required bool isSelected,
    required String? query,
  }) {
    return ActionChip(
      avatar: Icon(
        Icons.apps_rounded,
        size: 18,
        color: isSelected ? const Color(0xFFD70018) : const Color(0xFF64748B),
      ),
      label: Text(
        'Tất cả',
        style: TextStyle(
          fontSize: 13,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          color: isSelected ? const Color(0xFFD70018) : const Color(0xFF1E293B),
        ),
      ),
      backgroundColor: isSelected ? const Color(0xFFFEF2F2) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected ? const Color(0xFFD70018) : const Color(0xFFCBD5E1),
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      onPressed: () {
        final params = <String, String>{};
        if (query != null && query.trim().isNotEmpty) {
          params['q'] = query.trim();
        }
        context.go('/category?${Uri(queryParameters: params).query}');
      },
    );
  }
}

IconData _getCategoryIcon(String id) {
  switch (id) {
    case 'dien-thoai':
      return Icons.phone_iphone_rounded;
    case 'laptop':
      return Icons.laptop_mac_rounded;
    case 'may-tinh-bang':
      return Icons.tablet_mac_rounded;
    case 'linh-kien-pc':
      return Icons.memory_rounded;
    case 'pc-nguyen-bo':
    case 'pc-gaming':
    case 'pc-mini':
      return Icons.desktop_windows_rounded;
    case 'man-hinh':
      return Icons.tv_rounded;
    case 'gaming-gear':
      return Icons.sports_esports_rounded;
    case 'am-thanh':
      return Icons.headphones_rounded;
    case 'camera':
      return Icons.photo_camera_rounded;
    case 'smartwatch':
      return Icons.watch_rounded;
    case 'phu-kien':
      return Icons.devices_other_rounded;
    default:
      return Icons.devices_rounded;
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
            style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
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
      // Cả hasCat và hasQuery: Lấy kết quả tìm kiếm và lọc đúng danh mục được chọn
      final searchAsync = ref.watch(productSearchItemsProvider(query!));
      itemsAsync = searchAsync.whenData((items) {
        return items.where((item) => item.product.categoryId == cat).toList();
      });
    }

    return itemsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => _ErrorBox(
        detail: '$e',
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
                    const Icon(Icons.search_off_rounded, size: 48, color: Color(0xFF94A3B8)),
                    const SizedBox(height: 12),
                    Text(
                      'Không tìm thấy sản phẩm nào khớp với từ khóa "$query" trong danh mục này.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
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
                          onPressed: () => context.go('/category?q=${Uri.encodeComponent(query!)}'),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1D4ED8),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.category_outlined, size: 16),
                          label: const Text('Xem tất cả trong danh mục này'),
                          onPressed: () => context.go('/category?cat=${Uri.encodeComponent(cat!)}'),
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
                style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
              ),
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = (constraints.maxWidth / 220).floor().clamp(1, 5);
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
            'Không tải được sản phẩm.',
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
          OutlinedButton(onPressed: onRetry, child: const Text('Thử lại')),
        ],
      ),
    );
  }
}