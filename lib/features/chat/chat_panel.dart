// lib/features/chat/chat_panel.dart
// Khung AI Shopping Assistant dùng chung: khung nổi desktop (380x580) và màn /chat.
// Phong cách Stitch Tech Commerce Minimal (#00288E Navy + #F2F3FF SurfaceLow + #FD651E accent).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/settings_providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_product_image.dart';
import '../../models/chatbot_settings.dart';
import '../../models/product.dart';
import '../cart/cart_controller.dart';
import '../catalog/catalog_providers.dart';
import 'chat_controller.dart';

class ChatPanel extends ConsumerStatefulWidget {
  const ChatPanel({
    super.key,
    this.onClose,
    this.onExpand,
    this.isFullPage = false,
  });

  final VoidCallback? onClose;
  final VoidCallback? onExpand;
  final bool isFullPage;

  @override
  ConsumerState<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends ConsumerState<ChatPanel> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? text]) {
    final msg = text ?? _input.text;
    if (msg.trim().isEmpty) return;
    _input.clear();
    ref.read(chatControllerProvider.notifier).send(msg);
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });

  String _initialsFor(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'KH';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  List<Product> _matchProducts(
    List<Product> catalog,
    List<ChatMessage> messages,
    int index,
  ) {
    if (catalog.isEmpty || index == 0) return const [];
    final m = messages[index];
    if (m.role != ChatRole.bot || m.isError) return const [];

    final prevUser = index > 0 && messages[index - 1].role == ChatRole.user
        ? messages[index - 1].text
        : '';
    final haystack = normalizeSearch('${m.text} $prevUser');
    if (haystack.length < 3) return const [];

    final matched = <Product>[];
    for (final p in catalog) {
      if (!p.isAvailable) continue;
      final normName = normalizeSearch(p.name);
      final tokens = normName
          .split(RegExp(r'[^a-z0-9]+'))
          .where((t) => t.length >= 3)
          .toList();
      final hits = tokens.where(haystack.contains).length;
      if (hits >= 2 || (tokens.isNotEmpty && haystack.contains(normName))) {
        matched.add(p);
        if (matched.length >= 2) break;
      }
    }
    return matched;
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(chatControllerProvider);
    ref.listen(chatControllerProvider, (_, __) => _scrollToEnd());

    final settings =
        ref.watch(chatbotSettingsProvider).value ?? ChatbotSettings.defaults();
    final user = ref.watch(authStateProvider).value;
    final uid = user?.uid ?? '';
    final profile =
        uid.isNotEmpty ? ref.watch(userProfileProvider(uid)).value : null;
    final loyalty = ref.watch(currentCustomerLoyaltyProvider);
    final catalog = ref.watch(allCatalogProductsProvider).value ?? const [];

    final displayName = (profile?.displayName.trim().isNotEmpty == true)
        ? profile!.displayName.trim()
        : (user?.displayName?.trim().isNotEmpty == true
            ? user!.displayName!.trim()
            : 'Khách hàng');
    final initials = _initialsFor(displayName);
    final showSuggestions = chat.messages.length == 1 && !chat.isSending;

    return ColoredBox(
      color: Colors.white,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final compact = !widget.isFullPage || width < 600;
          final tight = constraints.maxHeight < 640;

          return Column(
            children: [
              _header(width: width, compact: compact, tight: tight),
              if (!tight)
                _contextStrip(
                  width: width,
                  compact: compact,
                  isSignedIn: user != null,
                  displayName: displayName,
                  loyalty: loyalty,
                  settings: settings,
                ),
              Expanded(
                child: ColoredBox(
                  color: AppColors.canvas,
                  child: ListView(
                    controller: _scroll,
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 12 : 24,
                      vertical: tight ? 10 : (compact ? 14 : 20),
                    ),
                    children: [
                      if (!tight) ...[
                        const _SessionTimelineChip(),
                        const SizedBox(height: 14),
                      ],
                      for (var i = 0; i < chat.messages.length; i++)
                        _ChatBubble(
                          message: chat.messages[i],
                          index: i,
                          compact: compact,
                          tight: tight,
                          userDisplayName: user != null ? displayName : 'Bạn',
                          userInitials: initials,
                          recommendedProducts:
                              _matchProducts(catalog, chat.messages, i),
                        ),
                      if (chat.isSending) _TypingBubble(compact: compact),
                      if (showSuggestions) ...[
                        SizedBox(height: tight ? 2 : 8),
                        Padding(
                          padding: EdgeInsets.only(left: compact ? 0 : 40),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Gợi ý câu hỏi nhanh',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurfaceVariant,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              SizedBox(height: tight ? 6 : 8),
                              Wrap(
                                spacing: tight ? 6 : 8,
                                runSpacing: tight ? 6 : 8,
                                children: [
                                  for (final s in kChatSuggestions)
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 14,
                                        color: AppColors.navyPrimary,
                                      ),
                                      label: Text(
                                        s,
                                        style: TextStyle(
                                          fontSize: tight ? 12 : 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.onSurface,
                                        ),
                                      ),
                                      padding: tight
                                          ? const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 0,
                                            )
                                          : null,
                                      visualDensity: tight
                                          ? VisualDensity.compact
                                          : VisualDensity.standard,
                                      materialTapTargetSize: tight
                                          ? MaterialTapTargetSize.shrinkWrap
                                          : MaterialTapTargetSize.padded,
                                      backgroundColor: Colors.white,
                                      surfaceTintColor: Colors.transparent,
                                      side: const BorderSide(
                                        color: AppColors.primaryFixed,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      onPressed: () => _send(s),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              _inputBar(chat.isSending, compact: compact, tight: tight),
            ],
          );
        },
      ),
    );
  }

  Widget _header({
    required double width,
    required bool compact,
    required bool tight,
  }) {
    final showEnterpriseBadge = width >= 420;
    final showTextResetBtn = widget.isFullPage && width >= 680;
    final showSupportBtn = widget.isFullPage && width >= 820;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 20,
        vertical: tight ? 7 : (compact ? 10 : 14),
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: compact ? 36 : 42,
                height: compact ? 36 : 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.navyPrimary, AppColors.brand700],
                  ),
                  borderRadius: BorderRadius.circular(compact ? 10 : 12),
                ),
                child: Icon(
                  Icons.smart_toy_rounded,
                  color: Colors.white,
                  size: compact ? 20 : 23,
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: AppColors.flameBright,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'DHHShop AI Shopping Assistant',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w800,
                          fontSize: compact ? 14 : 16,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    if (showEnterpriseBadge) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryFixed,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'ENTERPRISE AI',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyPrimary,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  compact
                      ? 'Trợ Lý Thông Minh · Hỗ trợ 24/7'
                      : 'Trợ Lý Công Nghệ Thông Minh · Hỗ trợ 24/7 · RAG Cloud LLM · Dữ liệu Realtime Firestore',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (showTextResetBtn)
            Tooltip(
              message: 'Cuộc trò chuyện mới',
              child: OutlinedButton.icon(
                onPressed: () =>
                    ref.read(chatControllerProvider.notifier).reset(),
                icon: const Icon(Icons.add_comment_outlined, size: 16),
                label: const Text('Tạo đoạn chat mới'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.onSurface,
                  side: const BorderSide(color: AppColors.line),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Cuộc trò chuyện mới',
              onPressed: () =>
                  ref.read(chatControllerProvider.notifier).reset(),
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.refresh_rounded,
                color: AppColors.navyPrimary,
                size: 20,
              ),
            ),
          if (showSupportBtn) ...[
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () =>
                  GoRouter.maybeOf(context)?.go('/info/contact'),
              icon: const Icon(Icons.support_agent_rounded, size: 16),
              label: const Text('Gặp tư vấn viên'),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.flameSoft,
                foregroundColor: AppColors.onFlameSoft,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
          if (widget.onExpand != null)
            IconButton(
              tooltip: 'Mở rộng',
              onPressed: widget.onExpand!,
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.open_in_full_rounded,
                color: AppColors.onSurfaceVariant,
                size: 18,
              ),
            ),
          if (widget.onClose != null)
            IconButton(
              tooltip: 'Đóng',
              onPressed: widget.onClose!,
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.close_rounded,
                color: AppColors.onSurfaceVariant,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }

  Widget _contextStrip({
    required double width,
    required bool compact,
    required bool isSignedIn,
    required String displayName,
    required CustomerLoyaltyProgress loyalty,
    required ChatbotSettings settings,
  }) {
    final tier = loyalty.currentTier;
    final showRightMeta = width >= 540;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 20,
        vertical: 7,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceLow,
        border: Border(bottom: BorderSide(color: AppColors.surfaceContainer)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 14,
            color: AppColors.flame,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              isSignedIn
                  ? 'Khách hàng: $displayName (${tier.label})${tier.discountPercent > 0 ? ' • Chiết khấu: -${tier.formattedDiscountPercent}' : ''}'
                  : 'DHHShop AI Guard • Tư vấn sản phẩm, so sánh cấu hình & bảo hành',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
          ),
          if (showRightMeta) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.memory_rounded,
                    size: 12,
                    color: AppColors.navyPrimary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Model: ${settings.model}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _inputBar(bool sending, {required bool compact, required bool tight}) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        compact ? 10 : 20,
        tight ? 7 : 10,
        compact ? 10 : 20,
        tight ? 8 : 12,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: compact
                      ? 'Nhập câu hỏi của bạn...'
                      : 'Hỏi về cấu hình, tồn kho, bảo hành hoặc voucher ưu đãi...',
                  hintStyle: const TextStyle(
                    color: AppColors.ink4,
                    fontSize: 13.5,
                  ),
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.surfaceLow,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(
                      color: AppColors.navyPrimary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Gửi',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.navyPrimary,
                foregroundColor: Colors.white,
                minimumSize: const Size(42, 42),
              ),
              onPressed: sending ? null : _send,
              icon: const Icon(Icons.send_rounded, size: 19),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionTimelineChip extends StatelessWidget {
  const _SessionTimelineChip();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.surfaceContainer),
        ),
        child: const Text(
          'Hôm nay • Phiên đối thoại thời gian thực được bảo mật E2E',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _ChatBubble extends ConsumerWidget {
  const _ChatBubble({
    required this.message,
    required this.index,
    required this.compact,
    this.tight = false,
    required this.userDisplayName,
    required this.userInitials,
    required this.recommendedProducts,
  });

  final ChatMessage message;
  final int index;
  final bool compact;
  final bool tight;
  final String userDisplayName;
  final String userInitials;
  final List<Product> recommendedProducts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUser = message.role == ChatRole.user;
    final time =
        '${message.at.hour.toString().padLeft(2, '0')}:${message.at.minute.toString().padLeft(2, '0')}';

    if (isUser) {
      return Padding(
        padding: EdgeInsets.only(bottom: tight ? 8 : 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: compact ? 290 : 540,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          time,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.ink4,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          userDisplayName,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: tight ? 3 : 5),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: tight ? 12 : 14,
                        vertical: tight ? 8 : 10,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.navyPrimary,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(4),
                          bottomLeft: Radius.circular(16),
                          bottomRight: Radius.circular(16),
                        ),
                      ),
                      child: Text(
                        message.text,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!compact) ...[
              const SizedBox(width: 10),
              Container(
                width: 32,
                height: 32,
                margin: const EdgeInsets.only(top: 18),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.navyPrimary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  userInitials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: tight ? 8 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!compact) ...[
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(top: 18),
              decoration: BoxDecoration(
                color: AppColors.navyPrimary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.smart_toy_rounded,
                color: Colors.white,
                size: 17,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: compact ? 310 : 600,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'DHHShop AI Agent',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        time,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.ink4,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Text(
                          index == 0
                              ? 'LLM Guard Active'
                              : 'Vector Search Realtime',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: tight ? 3 : 5),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: tight ? 12 : 14,
                      vertical: tight ? 8 : 11,
                    ),
                    decoration: BoxDecoration(
                      color: message.isError
                          ? AppColors.crimsonBg
                          : AppColors.surfaceLow,
                      border: Border.all(
                        color: message.isError
                            ? AppColors.crimson.withValues(alpha: 0.3)
                            : AppColors.surfaceContainer,
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message.text,
                          style: TextStyle(
                            fontSize: tight ? 13 : 13.5,
                            height: tight ? 1.38 : 1.5,
                            color: message.isError
                                ? AppColors.onCrimsonBg
                                : AppColors.onSurface,
                          ),
                        ),
                        if (recommendedProducts.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          for (final p in recommendedProducts)
                            _RecommendedProductCard(
                              product: p,
                              onAddCart: () {
                                ref.read(cartProvider.notifier).add(p.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Đã thêm ${p.name} vào giỏ hàng',
                                    ),
                                    backgroundColor: AppColors.emerald,
                                  ),
                                );
                              },
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendedProductCard extends StatelessWidget {
  const _RecommendedProductCard({
    required this.product,
    required this.onAddCart,
  });

  final Product product;
  final VoidCallback onAddCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppProductImage(
                image: product.imageData,
                width: 48,
                height: 48,
                borderRadius: BorderRadius.circular(9),
                backgroundColor: AppColors.surfaceLow,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      formatPrice(product.price),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.flame,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      GoRouter.maybeOf(context)?.push('/product/${product.id}'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navyPrimary,
                    side: const BorderSide(color: AppColors.primaryFixed),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Xem chi tiết',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onAddCart,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Thêm giỏ',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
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

class _TypingBubble extends StatelessWidget {
  const _TypingBubble({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(left: compact ? 0 : 42, bottom: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            border: Border.all(color: AppColors.surfaceContainer),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.navyPrimary,
                ),
              ),
              SizedBox(width: 8),
              Text(
                'Trợ lý đang soạn trả lời...',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
