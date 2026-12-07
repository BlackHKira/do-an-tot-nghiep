part of 'product_detail_screen.dart';

void showFullSpecsDialog(
  BuildContext context, {
  required Product product,
  required List<ProductSpec> specs,
}) {
  final grouped = <String, List<ProductSpec>>{};
  for (final spec in specs) {
    final group = specGroupTitle(spec.key);
    grouped.putIfAbsent(group, () => <ProductSpec>[]).add(spec);
  }

  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                border: Border(bottom: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: AppColors.navyPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Thông số kỹ thuật — ${product.name}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final group in specGroupOrder)
                      if (grouped[group]?.isNotEmpty ?? false) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8, top: 6),
                          child: Text(
                            group,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.line),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (var i = 0; i < grouped[group]!.length; i++)
                                Container(
                                  color: i.isEven
                                      ? AppColors.surfaceLow
                                      : Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 38,
                                        child: Text(
                                          specKeyLabels[grouped[group]![i].key] ??
                                              grouped[group]![i].key,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        flex: 62,
                                        child: SelectableText(
                                          grouped[group]![i].value,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.onSurface,
                                            height: 1.35,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CompanionAddonsSection extends ConsumerWidget {
  const _CompanionAddonsSection({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addons = ref
            .watch(companionAddonsProvider((
              categoryId: product.categoryId,
              excludeId: product.id,
            )))
            .value ??
        const <CatalogItem>[];
    if (addons.isEmpty) return const SizedBox.shrink();

    final targetCat = companionAddonCategory(product.categoryId);

    return CustomerCard(
      radius: 14,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.add_shopping_cart_rounded,
                size: 18,
                color: AppColors.flame,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Phụ kiện mua cùng',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              InkWell(
                onTap: () => context.go('/category?cat=$targetCat'),
                child: const Text(
                  'Xem thêm >',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 430;
              if (!twoCols) {
                return Column(
                  children: [
                    for (var i = 0; i < addons.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _CompanionAddonCard(item: addons[i]),
                    ],
                  ],
                );
              }
              return Column(
                children: [
                  for (var row = 0; row < addons.length; row += 2) ...[
                    if (row > 0) const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _CompanionAddonCard(item: addons[row])),
                        const SizedBox(width: 10),
                        Expanded(
                          child: row + 1 < addons.length
                              ? _CompanionAddonCard(item: addons[row + 1])
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CompanionAddonCard extends ConsumerWidget {
  const _CompanionAddonCard({required this.item});

  final CatalogItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = item.product;
    final avail = item.stockAvailable;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => context.go('/product/${p.id}'),
            borderRadius: BorderRadius.circular(8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 52,
                height: 52,
                color: Colors.white,
                child: ProductImage(product: p, cacheWidth: 160),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => context.go('/product/${p.id}'),
                  child: Text(
                    p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatPrice(p.price),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.flame,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 30,
                  child: OutlinedButton.icon(
                    onPressed: avail <= 0
                        ? null
                        : () {
                            final cartKey = buildCartKey(
                              p.id,
                              const <String, String>{},
                            );
                            final currentQty =
                                ref.read(cartProvider)[cartKey] ?? 0;
                            final nextQty = currentQty + 1;
                            final finalQty =
                                nextQty > avail ? avail : nextQty;
                            ref
                                .read(cartProvider.notifier)
                                .setQuantity(cartKey, finalQty);
                            AppFeedback.showSnackBar(
                              context,
                              'Đã thêm ${p.name} vào giỏ',
                              duration: const Duration(seconds: 2),
                            );
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.navyPrimary,
                      side: const BorderSide(color: AppColors.primaryFixed),
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 15),
                    label: const Text(
                      'Thêm vào giỏ',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductReviewsSection extends ConsumerStatefulWidget {
  const _ProductReviewsSection({required this.product});

  final Product product;

  @override
  ConsumerState<_ProductReviewsSection> createState() =>
      _ProductReviewsSectionState();
}

class _ProductReviewsSectionState
    extends ConsumerState<_ProductReviewsSection> {
  int _selectedRating = 5;
  final _commentCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitReview(String uid, String displayName) async {
    final comment = _commentCtrl.text.trim();
    if (comment.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Vui lòng nhập nội dung đánh giá trước khi gửi.',
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(catalogRepositoryProvider).addProductReview(
            productId: widget.product.id,
            userId: uid,
            userName: displayName,
            rating: _selectedRating,
            comment: comment,
          );
      _commentCtrl.clear();
      if (mounted) {
        setState(() => _selectedRating = 5);
        AppFeedback.showSnackBar(
          context,
          'Cảm ơn bạn đã gửi đánh giá sản phẩm!',
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Không thể gửi đánh giá lúc này: $e',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _formatReviewDate(DateTime? dt) {
    if (dt == null) return 'Vừa xong';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m/${dt.year}';
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'KH';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final reviewsAsync = ref.watch(productReviewsProvider(widget.product.id));
    final reviews = reviewsAsync.value ?? const <ProductReview>[];
    final authUser = ref.watch(authStateProvider).value;
    final profile = authUser != null
        ? ref.watch(userProfileProvider(authUser.uid)).value
        : null;
    final isAdmin = profile?.role == UserRole.admin;
    final userName = (profile?.displayName.trim().isNotEmpty == true)
        ? profile!.displayName.trim()
        : (authUser?.email?.split('@').first ?? 'Khách hàng');

    final total = reviews.length;
    final avg = total == 0
        ? 0.0
        : reviews.fold<int>(0, (sum, r) => sum + r.rating) / total;

    return _Section(
      title: 'Đánh giá & Nhận xét ($total)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 520;
                final summaryBlock = Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      total == 0 ? '0.0 / 5' : '${avg.toStringAsFixed(1)} / 5',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var s = 1; s <= 5; s++)
                          Icon(
                            s <= avg.round() && total > 0
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 18,
                            color: AppColors.warn,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      total == 0
                          ? 'Chưa có đánh giá'
                          : '$total đánh giá thực tế',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                );

                final barsBlock = Column(
                  children: [
                    for (var star = 5; star >= 1; star--) ...[
                      Builder(
                        builder: (_) {
                          final count =
                              reviews.where((r) => r.rating == star).length;
                          final ratio = total == 0 ? 0.0 : count / total;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 28,
                                  child: Text(
                                    '$star ★',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      minHeight: 7,
                                      backgroundColor: Colors.white,
                                      valueColor: const AlwaysStoppedAnimation(
                                        AppColors.warn,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 28,
                                  child: Text(
                                    '$count',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                );

                if (wide) {
                  return Row(
                    children: [
                      SizedBox(width: 150, child: summaryBlock),
                      const SizedBox(width: 16),
                      Expanded(child: barsBlock),
                    ],
                  );
                }
                return Column(
                  children: [
                    summaryBlock,
                    const SizedBox(height: 12),
                    barsBlock,
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (authUser == null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Bạn cần đăng nhập để gửi đánh giá cho sản phẩm này.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: () => context.push('/login'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navyPrimary,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    child: const Text('Đăng nhập'),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      const Text(
                        'Đánh giá của bạn:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(width: 4),
                      for (var s = 1; s <= 5; s++)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 30,
                          ),
                          icon: Icon(
                            s <= _selectedRating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: AppColors.warn,
                            size: 24,
                          ),
                          onPressed: () => setState(() => _selectedRating = s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _commentCtrl,
                    maxLines: 3,
                    maxLength: 1000,
                    decoration: InputDecoration(
                      hintText:
                          'Chia sẻ cảm nhận thực tế về ${widget.product.name}...',
                      hintStyle: const TextStyle(fontSize: 13),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: _submitting
                          ? null
                          : () => _submitReview(authUser.uid, userName),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      icon: _submitting
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 16),
                      label: const Text('Gửi đánh giá'),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          if (reviewsAsync.isLoading && reviews.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (reviews.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Chưa có đánh giá nào cho sản phẩm này. Hãy là người đầu tiên chia sẻ trải nghiệm!',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < reviews.length; i++) ...[
                  if (i > 0) const Divider(height: 18, color: AppColors.line),
                  _ReviewTile(
                    review: reviews[i],
                    dateText: _formatReviewDate(reviews[i].createdAt),
                    initials: _initials(reviews[i].userName),
                    canDelete: authUser != null &&
                        (authUser.uid == reviews[i].userId || isAdmin),
                    onDelete: () => ref
                        .read(catalogRepositoryProvider)
                        .deleteProductReview(
                          productId: widget.product.id,
                          reviewId: reviews[i].id,
                        ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({
    required this.review,
    required this.dateText,
    required this.initials,
    required this.canDelete,
    required this.onDelete,
  });

  final ProductReview review;
  final String dateText;
  final String initials;
  final bool canDelete;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: AppColors.surfaceContainer,
          child: Text(
            initials,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.navyPrimary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      review.userName,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    dateText,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  if (canDelete) ...[
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: onDelete,
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        size: 16,
                        color: AppColors.crimson,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  for (var s = 1; s <= 5; s++)
                    Icon(
                      s <= review.rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 15,
                      color: AppColors.warn,
                    ),
                ],
              ),
              const SizedBox(height: 5),
              SelectableText(
                review.comment,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
