part of 'app_header.dart';

class _SearchBar extends ConsumerStatefulWidget {
  const _SearchBar();

  @override
  ConsumerState<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends ConsumerState<_SearchBar> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _layerLink = LayerLink();
  final _tapGroupId = Object();
  OverlayEntry? _overlayEntry;
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final uri = GoRouterState.of(context).uri;
      if (uri.path == '/category') {
        final q = uri.queryParameters['q'] ?? '';
        final cat = uri.queryParameters['cat'];
        if (!_focusNode.hasFocus && _controller.text != q) {
          _controller.text = q;
        }
        if (_categoryId != cat) _categoryId = cat;
      }
    } catch (_) {}
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus && _controller.text.trim().isNotEmpty) {
      _showOrUpdateOverlay();
    } else if (!_focusNode.hasFocus) {
      _hideOverlay();
    }
  }

  void _onQueryChanged(String value) {
    setState(() {});
    if (value.trim().isNotEmpty && _focusNode.hasFocus) {
      _showOrUpdateOverlay();
    } else {
      _hideOverlay();
    }
  }

  void _showOrUpdateOverlay() {
    if (!mounted) return;
    if (_overlayEntry != null) {
      _overlayEntry!.markNeedsBuild();
      return;
    }
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    _overlayEntry = OverlayEntry(
      builder: (overlayCtx) {
        final renderBox = context.findRenderObject() as RenderBox?;
        final rawWidth = renderBox != null && renderBox.hasSize
            ? renderBox.size.width
            : 440.0;
        final width = rawWidth < 320.0 ? 320.0 : rawWidth;
        return Positioned(
          width: width,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: const Offset(0, 50),
            child: TapRegion(
              groupId: _tapGroupId,
              child: _SearchSuggestionDropdown(
                query: _controller.text.trim(),
                onSelectProduct: (product) {
                  _hideOverlay();
                  _focusNode.unfocus();
                  try {
                    context.go('/product/${product.id}');
                  } catch (_) {}
                },
                onViewAll: _submit,
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_overlayEntry!);
  }

  void _hideOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _clearSearch() {
    _controller.clear();
    _hideOverlay();
    setState(() {});
  }

  void _submit() {
    _hideOverlay();
    _focusNode.unfocus();
    final query = _controller.text.trim();
    final params = <String, String>{};
    if (query.isNotEmpty) params['q'] = query;
    if (_categoryId != null && _categoryId!.isNotEmpty) {
      params['cat'] = _categoryId!;
    }
    try {
      context.go('/category?${Uri(queryParameters: params).query}');
    } catch (_) {}
  }

  @override
  void dispose() {
    _hideOverlay();
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      groupId: _tapGroupId,
      onTapOutside: (_) {
        _hideOverlay();
        _focusNode.unfocus();
      },
      child: CompositedTransformTarget(
        link: _layerLink,
        child: Container(
          width: double.infinity,
          height: 46,
          padding: const EdgeInsets.only(left: 14, right: 5, top: 4, bottom: 4),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.outline,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Theme(
                  data: AppTokens.light(),
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    textInputAction: TextInputAction.search,
                    onChanged: _onQueryChanged,
                    onSubmitted: (_) => _submit(),
                    cursorColor: AppColors.navyPrimary,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: const InputDecoration(
                      hintText:
                          'Bạn cần tìm gì hôm nay? (Acer, iPhone, MacBook...)',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: AppColors.outline,
                        fontWeight: FontWeight.w400,
                      ),
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ),
              if (_controller.text.isNotEmpty)
                IconButton(
                  tooltip: 'Xóa từ khóa',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: AppColors.outline,
                  ),
                  onPressed: _clearSearch,
                ),
              const SizedBox(width: 6),
              Material(
                color: AppColors.navyPrimary,
                borderRadius: BorderRadius.circular(9),
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: _submit,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    child: Text(
                      'Tìm kiếm',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchSuggestionDropdown extends ConsumerWidget {
  const _SearchSuggestionDropdown({
    required this.query,
    required this.onSelectProduct,
    required this.onViewAll,
  });

  final String query;
  final void Function(Product product) onSelectProduct;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(allCatalogProductsProvider);
    final stocks = ref.watch(inventoryStreamProvider).value ??
        const <String, InventoryStock>{};

    return Material(
      elevation: 10,
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      shadowColor: Colors.black.withValues(alpha: 0.14),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 400),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: productsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Đang tìm sản phẩm...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          error: (_, _) => InkWell(
            onTap: onViewAll,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Text(
                'Nhấn Enter để tìm "$query"',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navyPrimary,
                ),
              ),
            ),
          ),
          data: (allProducts) {
            final matches = CatalogRepository.filterProducts(allProducts, query);
            if (matches.isEmpty) {
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_off_rounded,
                      size: 18,
                      color: AppColors.outline,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Không tìm thấy sản phẩm nào khớp "$query"',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            final visible = matches.take(7).toList();
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.surfaceLow,
                    ),
                    itemBuilder: (_, idx) {
                      final p = visible[idx];
                      final avail = stocks[p.id]?.stockAvailable;
                      return InkWell(
                        onTap: () => onSelectProduct(p),
                        hoverColor: AppColors.surfaceLow,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  color: AppColors.surfaceLow,
                                  child: ProductImage(
                                    product: p,
                                    cacheWidth: 120,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      p.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Text(
                                          formatPrice(p.price),
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.flame,
                                          ),
                                        ),
                                        if (avail != null) ...[
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              avail > 0
                                                  ? '• Còn $avail SP'
                                                  : '• Hết hàng',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: avail > 0
                                                    ? AppColors.emerald
                                                    : AppColors.crimson,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.north_west_rounded,
                                size: 15,
                                color: AppColors.outline,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Divider(height: 1, thickness: 1, color: AppColors.line),
                InkWell(
                  onTap: onViewAll,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            'Xem tất cả ${matches.length} kết quả cho "$query"',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 15,
                          color: AppColors.navyPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
