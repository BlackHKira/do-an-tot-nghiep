// lib/features/catalog/category_screen.dart
// Danh sách sản phẩm theo danh mục, tìm kiếm & bộ lọc đa chiều — Stitch UC-06.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../features/cart/cart_controller.dart';
import '../../models/catalog_item.dart';
import '../../models/category.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'catalog_providers.dart';
import 'widgets/product_card.dart';

part 'category_screen_widgets.dart';
part 'category_screen_sections.dart';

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

enum _PriceRange {
  all('Tất cả mức giá'),
  under5m('Dưới 5 triệu'),
  from5To15m('5 – 15 triệu'),
  from15To30m('15 – 30 triệu'),
  over30m('Trên 30 triệu');

  const _PriceRange(this.label);
  final String label;

  bool matches(num price) {
    return switch (this) {
      _PriceRange.all => true,
      _PriceRange.under5m => price < 5000000,
      _PriceRange.from5To15m => price >= 5000000 && price < 15000000,
      _PriceRange.from15To30m => price >= 15000000 && price <= 30000000,
      _PriceRange.over30m => price > 30000000,
    };
  }
}

enum _CategorySort {
  featured('Nổi bật nhất'),
  priceAsc('Giá thấp → cao'),
  priceDesc('Giá cao → thấp'),
  stockDesc('Tồn kho nhiều nhất');

  const _CategorySort(this.label);
  final String label;
}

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
  final _searchFocusNode = FocusNode();
  Timer? _searchDebounce;
  String? _lastUrlQuery;

  bool _onlyInStock = false;
  bool _onlyLowStock = false;
  bool _includeOutOfStock = true;
  _PriceRange _priceRange = _PriceRange.all;
  _CategorySort _sort = _CategorySort.featured;
  bool _isGridView = true;
  bool _mobileFiltersExpanded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final q = GoRouterState.of(context).uri.queryParameters['q'] ?? '';
    if (_lastUrlQuery != q) {
      _lastUrlQuery = q;
      if (!_searchFocusNode.hasFocus) {
        _syncQueryText(q);
      }
    }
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
    _searchFocusNode.dispose();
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

  void _resetAllFilters({String? cat, String? query}) {
    setState(() {
      _onlyInStock = false;
      _onlyLowStock = false;
      _includeOutOfStock = true;
      _priceRange = _PriceRange.all;
      _sort = _CategorySort.featured;
    });
    if ((cat != null && cat.isNotEmpty) || (query != null && query.isNotEmpty)) {
      _searchController.clear();
      context.go('/category');
    }
  }

  List<CatalogItem> _applyFilters(List<CatalogItem> raw, {String? query}) {
    final normQuery = query == null
        ? ''
        : normalizeSearch(query).replaceAll(RegExp(r'\s+'), ' ').trim();
    final isMonitorIntent =
        normQuery == 'man hinh' || normQuery.startsWith('man hinh ');

    final filtered = raw.where((item) {
      if (isMonitorIntent) {
        final normName = normalizeSearch(item.product.name)
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (item.product.categoryId != 'man-hinh' &&
            !normName.startsWith('man hinh')) {
          return false;
        }
      }
      final s = item.stockAvailable;
      if (!_includeOutOfStock && s <= 0) return false;
      if (_onlyInStock && _onlyLowStock) {
        if (s <= 0 || s > 5) return false;
      } else if (_onlyInStock && s <= 0) {
        return false;
      } else if (_onlyLowStock && (s <= 0 || s > 5)) {
        return false;
      }
      if (!_priceRange.matches(item.product.price)) return false;
      return true;
    }).toList();

    switch (_sort) {
      case _CategorySort.featured:
        if (isMonitorIntent) {
          filtered.sort((a, b) {
            int rank(CatalogItem it) {
              final normName = normalizeSearch(it.product.name)
                  .replaceAll(RegExp(r'\s+'), ' ')
                  .trim();
              final inCat = it.product.categoryId == 'man-hinh';
              final starts = normName.startsWith(normQuery);
              if (inCat && starts) return 0;
              if (starts) return 1;
              if (inCat) return 2;
              return 3;
            }

            final cmp = rank(a).compareTo(rank(b));
            return cmp != 0
                ? cmp
                : a.product.name.compareTo(b.product.name);
          });
        }
      case _CategorySort.priceAsc:
        filtered.sort((a, b) => a.product.price.compareTo(b.product.price));
      case _CategorySort.priceDesc:
        filtered.sort((a, b) => b.product.price.compareTo(a.product.price));
      case _CategorySort.stockDesc:
        filtered.sort((a, b) => b.stockAvailable.compareTo(a.stockAvailable));
    }
    return filtered;
  }

  bool get _hasLocalFilter =>
      _onlyInStock ||
      _onlyLowStock ||
      !_includeOutOfStock ||
      _priceRange != _PriceRange.all;

  @override
  Widget build(BuildContext context) {
    final uri = GoRouterState.of(context).uri;
    final cat = uri.queryParameters['cat'];
    final query = uri.queryParameters['q'];

    final hasQuery = query?.trim().isNotEmpty ?? false;
    final hasCat = cat?.trim().isNotEmpty ?? false;

    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final currentCat = categories.where((c) => c.id == cat).firstOrNull;
    final currentCategoryName =
        currentCat?.name ?? cat ?? (hasQuery ? 'Kết quả tìm kiếm' : 'Tất cả sản phẩm');

    final AsyncValue<List<CatalogItem>> itemsAsync;
    if (hasCat && !hasQuery) {
      itemsAsync = ref.watch(categoryProductsProvider(cat!));
    } else if (hasCat && hasQuery) {
      itemsAsync = ref.watch(productSearchItemsProvider(query!)).whenData(
          (items) => items.where((item) => item.product.categoryId == cat).toList());
    } else {
      itemsAsync = ref.watch(productSearchItemsProvider(hasQuery ? query! : ''));
    }

    final rawItems = itemsAsync.value ?? const <CatalogItem>[];
    final filteredItems = _applyFilters(rawItems, query: query);
    final screenW = MediaQuery.sizeOf(context).width;
    final isDesktop = screenW >= 900;
    final isMobile = screenW < 600;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(
        padding: EdgeInsets.only(top: isMobile ? 10 : 14),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _CategoryBreadcrumb(
                      currentCategoryName: currentCategoryName,
                      query: query,
                      showEnginePill: screenW >= 760,
                    ),
                    const SizedBox(height: 10),
                    _CategoryHeroCard(
                      title: currentCategoryName,
                      query: query,
                      cat: cat,
                      filteredCount: itemsAsync.hasValue
                          ? filteredItems.length
                          : null,
                      searchController: _searchController,
                      searchFocusNode: _searchFocusNode,
                      onSearchChanged: _onSearchChanged,
                      onSubmitSearch: _submitSearch,
                      onQuickSuggestion: (term) {
                        _syncQueryText(term);
                        _submitSearch(term);
                      },
                      onlyInStock: _onlyInStock,
                      onlyLowStock: _onlyLowStock,
                      includeOutOfStock: _includeOutOfStock,
                      priceRange: _priceRange,
                      sort: _sort,
                      isGridView: _isGridView,
                      hasAnyActiveFilter: _hasLocalFilter || hasCat || hasQuery,
                      onClearQuery: () {
                        _searchController.clear();
                        context.go(_categoryRoute(cat: cat));
                      },
                      onClearCat: () => context.go(_categoryRoute(query: query)),
                      onClearStockFilter: () => setState(() {
                        _onlyInStock = false;
                        _onlyLowStock = false;
                        _includeOutOfStock = true;
                      }),
                      onClearPriceFilter: () =>
                          setState(() => _priceRange = _PriceRange.all),
                      onResetAll: () => _resetAllFilters(cat: cat, query: query),
                      onSortChanged: (next) => setState(() => _sort = next),
                      onViewChanged: (grid) => setState(() => _isGridView = grid),
                    ),
                    const SizedBox(height: 16),
                    if (!isDesktop) ...[
                      _MobileFilterHeader(
                        cat: cat,
                        query: query,
                        expanded: _mobileFiltersExpanded,
                        hasLocalFilter: _hasLocalFilter,
                        onToggleExpanded: () => setState(
                          () => _mobileFiltersExpanded = !_mobileFiltersExpanded,
                        ),
                      ),
                      if (_mobileFiltersExpanded) ...[
                        const SizedBox(height: 10),
                        _FilterSidebarCard(
                          cat: cat,
                          query: query,
                          items: rawItems,
                          onlyInStock: _onlyInStock,
                          onlyLowStock: _onlyLowStock,
                          includeOutOfStock: _includeOutOfStock,
                          priceRange: _priceRange,
                          showCategorySection: false,
                          onChangedInStock: (v) =>
                              setState(() => _onlyInStock = v),
                          onChangedLowStock: (v) =>
                              setState(() => _onlyLowStock = v),
                          onChangedIncludeOos: (v) =>
                              setState(() => _includeOutOfStock = v),
                          onChangedPriceRange: (r) =>
                              setState(() => _priceRange = r),
                          onResetAll: () =>
                              _resetAllFilters(cat: cat, query: query),
                        ),
                      ],
                      const SizedBox(height: 14),
                      _ResultsColumn(
                        cat: cat,
                        query: query,
                        itemsAsync: itemsAsync,
                        filteredItems: filteredItems,
                        isGridView: _isGridView,
                        hasLocalFilter: _hasLocalFilter,
                        onResetLocalFilters: () => setState(() {
                          _onlyInStock = false;
                          _onlyLowStock = false;
                          _includeOutOfStock = true;
                          _priceRange = _PriceRange.all;
                        }),
                      ),
                    ] else ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 276,
                            child: _FilterSidebarCard(
                              cat: cat,
                              query: query,
                              items: rawItems,
                              onlyInStock: _onlyInStock,
                              onlyLowStock: _onlyLowStock,
                              includeOutOfStock: _includeOutOfStock,
                              priceRange: _priceRange,
                              showCategorySection: true,
                              onChangedInStock: (v) =>
                                  setState(() => _onlyInStock = v),
                              onChangedLowStock: (v) =>
                                  setState(() => _onlyLowStock = v),
                              onChangedIncludeOos: (v) =>
                                  setState(() => _includeOutOfStock = v),
                              onChangedPriceRange: (r) =>
                                  setState(() => _priceRange = r),
                              onResetAll: () =>
                                  _resetAllFilters(cat: cat, query: query),
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: _ResultsColumn(
                              cat: cat,
                              query: query,
                              itemsAsync: itemsAsync,
                              filteredItems: filteredItems,
                              isGridView: _isGridView,
                              hasLocalFilter: _hasLocalFilter,
                              onResetLocalFilters: () => setState(() {
                                _onlyInStock = false;
                                _onlyLowStock = false;
                                _includeOutOfStock = true;
                                _priceRange = _PriceRange.all;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    const _CategoryCommitmentStrip(),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),
          ),
          const WebFooter(),
        ],
      ),
    );
  }
}

