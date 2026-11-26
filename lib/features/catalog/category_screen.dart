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

class _CategoryBreadcrumb extends StatelessWidget {
  const _CategoryBreadcrumb({
    required this.currentCategoryName,
    required this.query,
    required this.showEnginePill,
  });

  final String currentCategoryName;
  final String? query;
  final bool showEnginePill;

  @override
  Widget build(BuildContext context) {
    final hasQuery = query != null && query!.trim().isNotEmpty;
    return Row(
      children: [
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              InkWell(
                onTap: () => context.go('/'),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.home_outlined, size: 15, color: AppColors.ink3),
                    SizedBox(width: 4),
                    Text(
                      'Trang chủ',
                      style: TextStyle(fontSize: 13, color: AppColors.ink3),
                    ),
                  ],
                ),
              ),
              const Text('›', style: TextStyle(color: AppColors.ink4, fontSize: 13)),
              InkWell(
                onTap: () => context.go('/category'),
                child: const Text(
                  'Danh mục',
                  style: TextStyle(fontSize: 13, color: AppColors.ink3),
                ),
              ),
              const Text('›', style: TextStyle(color: AppColors.ink4, fontSize: 13)),
              Text(
                currentCategoryName,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: hasQuery ? FontWeight.w500 : FontWeight.w700,
                  color: hasQuery ? AppColors.ink3 : AppColors.onSurface,
                ),
              ),
              if (hasQuery) ...[
                const Text('›', style: TextStyle(color: AppColors.ink4, fontSize: 13)),
                Text(
                  'Kết quả “${query!.trim()}”',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (showEnginePill) ...[
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.surfaceHigh),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 7, color: AppColors.flameBright),
                SizedBox(width: 6),
                Text(
                  'UC-06 Catalog Engine · Đồng bộ tồn kho realtime',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryHeroCard extends StatelessWidget {
  const _CategoryHeroCard({
    required this.title,
    required this.query,
    required this.cat,
    required this.filteredCount,
    required this.searchController,
    required this.searchFocusNode,
    required this.onSearchChanged,
    required this.onSubmitSearch,
    required this.onQuickSuggestion,
    required this.onlyInStock,
    required this.onlyLowStock,
    required this.includeOutOfStock,
    required this.priceRange,
    required this.sort,
    required this.isGridView,
    required this.hasAnyActiveFilter,
    required this.onClearQuery,
    required this.onClearCat,
    required this.onClearStockFilter,
    required this.onClearPriceFilter,
    required this.onResetAll,
    required this.onSortChanged,
    required this.onViewChanged,
  });

  final String title;
  final String? query;
  final String? cat;
  final int? filteredCount;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSubmitSearch;
  final ValueChanged<String> onQuickSuggestion;
  final bool onlyInStock;
  final bool onlyLowStock;
  final bool includeOutOfStock;
  final _PriceRange priceRange;
  final _CategorySort sort;
  final bool isGridView;
  final bool hasAnyActiveFilter;
  final VoidCallback onClearQuery;
  final VoidCallback onClearCat;
  final VoidCallback onClearStockFilter;
  final VoidCallback onClearPriceFilter;
  final VoidCallback onResetAll;
  final ValueChanged<_CategorySort> onSortChanged;
  final ValueChanged<bool> onViewChanged;

  static const _suggestions = <String>[
    'MacBook',
    'iPhone',
    'SSD',
    'RAM DDR5',
    'Màn hình',
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 700;
    final hasQuery = query != null && query!.trim().isNotEmpty;
    final hasCat = cat != null && cat!.trim().isNotEmpty;
    final hasStockFilter = onlyInStock || onlyLowStock || !includeOutOfStock;

    final skuCountBox = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceHigh),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.line),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 18,
              color: AppColors.navyPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                filteredCount == null ? 'Sẵn sàng lọc' : '$filteredCount sản phẩm',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyPrimary,
                ),
              ),
              const Text(
                'Phù hợp tiêu chí lọc',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return CustomerCard(
      radius: 16,
      padding: EdgeInsets.all(isCompact ? 12 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isCompact) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: const [
                CustomerBadge(
                  label: 'TECH AUTHORISED RESELLER',
                  bgColor: AppColors.surfaceContainer,
                  fgColor: AppColors.navyPrimary,
                ),
                CustomerBadge(
                  label: 'Tồn kho thời gian thực',
                  bgColor: AppColors.flameSoft,
                  fgColor: AppColors.flame,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.onSurface,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Hệ thống lọc đa chiều theo danh mục, khoảng giá và tồn kho realtime.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Align(alignment: Alignment.centerLeft, child: skuCountBox),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          CustomerBadge(
                            label: 'TECH AUTHORISED RESELLER',
                            bgColor: AppColors.surfaceContainer,
                            fgColor: AppColors.navyPrimary,
                          ),
                          CustomerBadge(
                            label: 'Tồn kho thời gian thực',
                            bgColor: AppColors.flameSoft,
                            fgColor: AppColors.flame,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurface,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Hệ thống lọc đa chiều theo danh mục, khoảng giá và lượng tồn kho thực thời gian thực.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                skuCountBox,
              ],
            ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isCompact ? double.infinity : 540,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        focusNode: searchFocusNode,
                        textInputAction: TextInputAction.search,
                        onChanged: onSearchChanged,
                        onSubmitted: onSubmitSearch,
                        decoration: InputDecoration(
                          hintText: 'Tìm theo tên, thương hiệu hoặc SKU...',
                          hintStyle: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.outline,
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceLow,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppColors.navyPrimary,
                          ),
                          suffixIcon: searchController.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Xóa từ khóa',
                                  onPressed: onClearQuery,
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(11),
                            borderSide: const BorderSide(
                              color: AppColors.surfaceHigh,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(11),
                            borderSide: const BorderSide(
                              color: AppColors.surfaceHigh,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => onSubmitSearch(searchController.text),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: const Text(
                        'Tìm kiếm',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 16,
                        color: AppColors.flame,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Gợi ý:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  for (final term in _suggestions)
                    InkWell(
                      onTap: () => onQuickSuggestion(term),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: query?.toLowerCase() == term.toLowerCase()
                              ? AppColors.navyPrimary
                              : AppColors.surfaceLow,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: query?.toLowerCase() == term.toLowerCase()
                                ? AppColors.navyPrimary
                                : AppColors.line,
                          ),
                        ),
                        child: Text(
                          term,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: query?.toLowerCase() == term.toLowerCase()
                                ? Colors.white
                                : AppColors.onSurface,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Lọc nhanh:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  if (hasQuery)
                    _RemovableFilterTag(
                      label: 'Từ khóa: "${query!.trim()}"',
                      onRemove: onClearQuery,
                    ),
                  if (hasCat)
                    _RemovableFilterTag(
                      label: 'Danh mục: $title',
                      onRemove: onClearCat,
                    ),
                  if (hasStockFilter)
                    _RemovableFilterTag(
                      label: onlyLowStock
                          ? 'Kho: Sắp hết'
                          : (onlyInStock ? 'Kho: Còn hàng' : 'Ẩn hết hàng'),
                      onRemove: onClearStockFilter,
                    ),
                  if (priceRange != _PriceRange.all)
                    _RemovableFilterTag(
                      label: 'Giá: ${priceRange.label}',
                      onRemove: onClearPriceFilter,
                    ),
                  if (!hasAnyActiveFilter)
                    const Text(
                      'Chưa áp dụng bộ lọc phụ',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.outline,
                      ),
                    )
                  else
                    TextButton(
                      onPressed: onResetAll,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.flame,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Xóa tất cả',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Sắp xếp:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<_CategorySort>(
                        value: sort,
                        isDense: true,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                        onChanged: (val) {
                          if (val != null) onSortChanged(val);
                        },
                        items: [
                          for (final opt in _CategorySort.values)
                            DropdownMenuItem(
                              value: opt,
                              child: Text(opt.label),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    height: 34,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ViewToggleBtn(
                          icon: Icons.grid_view_rounded,
                          tooltip: 'Dạng lưới',
                          active: isGridView,
                          onTap: () => onViewChanged(true),
                        ),
                        _ViewToggleBtn(
                          icon: Icons.view_list_rounded,
                          tooltip: 'Dạng danh sách',
                          active: !isGridView,
                          onTap: () => onViewChanged(false),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RemovableFilterTag extends StatelessWidget {
  const _RemovableFilterTag({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.primaryFixed),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.navyPrimary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(999),
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: AppColors.navyPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewToggleBtn extends StatelessWidget {
  const _ViewToggleBtn({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          width: 30,
          height: 28,
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            boxShadow: active ? AppTokens.cardShadows : null,
          ),
          child: Icon(
            icon,
            size: 17,
            color: active ? AppColors.navyPrimary : AppColors.outline,
          ),
        ),
      ),
    );
  }
}

class _MobileFilterHeader extends StatelessWidget {
  const _MobileFilterHeader({
    required this.cat,
    required this.query,
    required this.expanded,
    required this.hasLocalFilter,
    required this.onToggleExpanded,
  });

  final String? cat;
  final String? query;
  final bool expanded;
  final bool hasLocalFilter;
  final VoidCallback onToggleExpanded;

  @override
  Widget build(BuildContext context) {
    return CustomerCard(
      radius: 14,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.category_outlined,
                size: 16,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Danh mục sản phẩm',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onToggleExpanded,
                style: OutlinedButton.styleFrom(
                  foregroundColor:
                      hasLocalFilter ? AppColors.flame : AppColors.navyPrimary,
                  side: BorderSide(
                    color: hasLocalFilter ? AppColors.flame : AppColors.line2,
                  ),
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(
                  expanded ? Icons.expand_less_rounded : Icons.tune_rounded,
                  size: 16,
                ),
                label: Text(
                  hasLocalFilter ? 'Bộ lọc • Đang bật' : 'Bộ lọc',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _CategoryChips(selectedCat: cat, query: query),
        ],
      ),
    );
  }
}

class _FilterSidebarCard extends StatelessWidget {
  const _FilterSidebarCard({
    required this.cat,
    required this.query,
    required this.items,
    required this.onlyInStock,
    required this.onlyLowStock,
    required this.includeOutOfStock,
    required this.priceRange,
    required this.showCategorySection,
    required this.onChangedInStock,
    required this.onChangedLowStock,
    required this.onChangedIncludeOos,
    required this.onChangedPriceRange,
    required this.onResetAll,
  });

  final String? cat;
  final String? query;
  final List<CatalogItem> items;
  final bool onlyInStock;
  final bool onlyLowStock;
  final bool includeOutOfStock;
  final _PriceRange priceRange;
  final bool showCategorySection;
  final ValueChanged<bool> onChangedInStock;
  final ValueChanged<bool> onChangedLowStock;
  final ValueChanged<bool> onChangedIncludeOos;
  final ValueChanged<_PriceRange> onChangedPriceRange;
  final VoidCallback onResetAll;

  @override
  Widget build(BuildContext context) {
    final inStockCount = items.where((i) => i.stockAvailable > 0).length;
    final lowStockCount =
        items.where((i) => i.stockAvailable > 0 && i.stockAvailable <= 5).length;
    final oosCount = items.where((i) => i.stockAvailable <= 0).length;

    return CustomerCard(
      radius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.tune_rounded,
                size: 18,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Bộ Lọc Đa Chiều',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              InkWell(
                onTap: onResetAll,
                child: const Text(
                  'Đặt lại',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.flame,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.line),
          if (showCategorySection) ...[
            const SizedBox(height: 12),
            const Row(
              children: [
                Icon(
                  Icons.grid_view_rounded,
                  size: 15,
                  color: AppColors.navyPrimary,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Danh mục sản phẩm',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _CategoryChips(selectedCat: cat, query: query),
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.line),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.warehouse_outlined,
                size: 15,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Tình trạng kho',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.flameSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Realtime',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.flame,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _FilterCheckTile(
            label: 'Còn hàng giao ngay',
            count: items.isEmpty ? null : inStockCount,
            value: onlyInStock,
            onChanged: onChangedInStock,
          ),
          _FilterCheckTile(
            label: 'Sắp hết (≤ 5 máy)',
            count: items.isEmpty ? null : lowStockCount,
            value: onlyLowStock,
            onChanged: onChangedLowStock,
          ),
          _FilterCheckTile(
            label: 'Xem cả hàng tạm hết',
            count: items.isEmpty ? null : oosCount,
            value: includeOutOfStock,
            onChanged: onChangedIncludeOos,
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(
                Icons.payments_outlined,
                size: 15,
                color: AppColors.navyPrimary,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Khoảng giá',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final preset in _PriceRange.values)
                InkWell(
                  onTap: () => onChangedPriceRange(preset),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: priceRange == preset
                          ? AppColors.surfaceContainer
                          : AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: priceRange == preset
                            ? AppColors.navyPrimary
                            : AppColors.line,
                      ),
                    ),
                    child: Text(
                      preset.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: priceRange == preset
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: priceRange == preset
                            ? AppColors.navyPrimary
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterCheckTile extends StatelessWidget {
  const _FilterCheckTile({
    required this.label,
    required this.count,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int? count;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: value ? AppColors.surfaceLow : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: Checkbox(
                value: value,
                activeColor: AppColors.navyPrimary,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (v) => onChanged(v ?? false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: value ? FontWeight.w700 : FontWeight.w500,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            if (count != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: value ? Colors.white : AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: value
                        ? AppColors.navyPrimary
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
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
            style: const TextStyle(fontSize: 12, color: AppColors.crimson),
          ),
          data: (list) {
            if (list.isEmpty) return const SizedBox.shrink();
            final hasSelected = selectedCat != null && selectedCat!.isNotEmpty;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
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
    return ActionChip(
      avatar: Icon(
        icon,
        size: 17,
        color: isSelected ? AppColors.navyPrimary : AppColors.onSurfaceVariant,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          color: isSelected ? AppColors.navyPrimary : AppColors.onSurface,
        ),
      ),
      backgroundColor: isSelected ? AppColors.surfaceContainer : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: BorderSide(
          color: isSelected ? AppColors.navyPrimary : AppColors.line,
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      onPressed: () => context.go(_categoryRoute(cat: targetCat, query: query)),
    );
  }
}

class _ResultsColumn extends ConsumerWidget {
  const _ResultsColumn({
    required this.cat,
    required this.query,
    required this.itemsAsync,
    required this.filteredItems,
    required this.isGridView,
    required this.hasLocalFilter,
    required this.onResetLocalFilters,
  });

  final String? cat;
  final String? query;
  final AsyncValue<List<CatalogItem>> itemsAsync;
  final List<CatalogItem> filteredItems;
  final bool isGridView;
  final bool hasLocalFilter;
  final VoidCallback onResetLocalFilters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasQuery = query?.trim().isNotEmpty ?? false;
    final hasCat = cat?.trim().isNotEmpty ?? false;

    return itemsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(36),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => CatalogErrorBox(
        title: 'Không tải được sản phẩm.',
        detail: '$e',
        margin: const EdgeInsets.all(8),
        onRetry: () {
          if (hasQuery || !hasCat) {
            final qKey = hasQuery ? query! : '';
            ref.read(catalogRepositoryProvider).invalidateProductCache();
            ref.invalidate(allCatalogProductsProvider);
            ref.invalidate(productSearchFutureProvider(qKey));
            ref.invalidate(productSearchItemsProvider(qKey));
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
            return CustomerCard(
              radius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.search_off_rounded,
                    size: 48,
                    color: AppColors.outline,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Không tìm thấy sản phẩm nào khớp với từ khóa "$query" trong danh mục này.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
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
                        onPressed: () => context.go(_categoryRoute(query: query)),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.navyPrimary,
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
            );
          }
          return const CustomerCard(
            radius: 16,
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text(
                'Không có sản phẩm nào phù hợp.',
                style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
              ),
            ),
          );
        }

        if (filteredItems.isEmpty && hasLocalFilter) {
          return CustomerCard(
            radius: 16,
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Icon(
                  Icons.filter_alt_off_outlined,
                  size: 42,
                  color: AppColors.outline,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Không có sản phẩm nào khớp với bộ lọc đã chọn.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: onResetLocalFilters,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                  ),
                  child: const Text('Xóa bộ lọc'),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.flameSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.verified_outlined,
                      size: 18,
                      color: AppColors.flame,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Đang hiển thị ${filteredItems.length} sản phẩm chính hãng · Bảo hành 12–24 tháng',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isGridView)
              LayoutBuilder(
                builder: (_, constraints) {
                  final crossAxisCount = constraints.maxWidth >= 340
                      ? (constraints.maxWidth / 205).floor().clamp(2, 4)
                      : 1;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      mainAxisExtent: 312,
                    ),
                    itemCount: filteredItems.length,
                    itemBuilder: (_, index) {
                      final item = filteredItems[index];
                      return ProductCard(
                        item: item,
                        onTap: () => context.push(
                          '/product/${Uri.encodeComponent(item.product.id)}',
                        ),
                        onAddToCart: () => _addToCart(context, ref, item),
                      );
                    },
                  );
                },
              )
            else
              Column(
                children: [
                  for (var i = 0; i < filteredItems.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _ProductListTileCard(
                      item: filteredItems[i],
                      onTap: () => context.push(
                        '/product/${Uri.encodeComponent(filteredItems[i].product.id)}',
                      ),
                      onAddToCart: () =>
                          _addToCart(context, ref, filteredItems[i]),
                    ),
                  ],
                ],
              ),
          ],
        );
      },
    );
  }

  void _addToCart(BuildContext context, WidgetRef ref, CatalogItem item) {
    ref.read(cartProvider.notifier).add(item.product.id);
    AppFeedback.showSnackBar(
      context,
      'Đã thêm ${item.product.name} vào giỏ',
      duration: const Duration(seconds: 2),
    );
  }
}

class _ProductListTileCard extends StatelessWidget {
  const _ProductListTileCard({
    required this.item,
    required this.onTap,
    required this.onAddToCart,
  });

  final CatalogItem item;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context) {
    final p = item.product;
    return CustomerCard(
      radius: 14,
      padding: const EdgeInsets.all(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Row(
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(10),
              ),
              clipBehavior: Clip.antiAlias,
              child: ProductImage(product: p, cacheWidth: 240),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StockChip(stockAvailable: item.stockAvailable),
                      if (p.sku.isNotEmpty)
                        Text(
                          'SKU: ${p.sku}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      Text(
                        formatPrice(p.price),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.flame,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: item.inStock ? onAddToCart : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.surfaceContainer,
                          foregroundColor: AppColors.navyPrimary,
                          disabledBackgroundColor: AppColors.surfaceLow,
                          disabledForegroundColor: AppColors.outline,
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        icon: const Icon(
                          Icons.add_shopping_cart_rounded,
                          size: 15,
                        ),
                        label: Text(
                          item.inStock ? 'Thêm vào giỏ' : 'Hết hàng',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryCommitmentStrip extends StatelessWidget {
  const _CategoryCommitmentStrip();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.verified_outlined, 'Chính hãng 100%', 'Hoá đơn VAT đầy đủ'),
      (Icons.local_shipping_outlined, 'Giao nhanh 2H', 'Nội thành HCM & HN'),
      (Icons.sync_rounded, '1 đổi 1 trong 7 ngày', 'Lỗi kỹ thuật NSX'),
      (Icons.qr_code_2_rounded, 'VietQR & COD', 'Thanh toán an toàn'),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceHigh),
      ),
      child: LayoutBuilder(
        builder: (_, constraints) {
          final isCompact = constraints.maxWidth < 700;
          final cols = isCompact ? 2 : 4;
          final w = (constraints.maxWidth - 12 * (cols - 1)) / cols;
          return Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              for (final (icon, title, sub) in items)
                SizedBox(
                  width: w,
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Icon(icon, size: 18, color: AppColors.navyPrimary),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                            Text(
                              sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
