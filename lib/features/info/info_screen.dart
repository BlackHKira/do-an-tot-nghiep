// lib/features/info/info_screen.dart
// Cổng Thông Tin, Chính Sách & Tuyển Dụng DHHShop — Stitch Tech Commerce Minimal.
// Bố cục 2 cột Web + Responsive Mobile, sub-nav pill strip, hero card,
// danh sách vị trí tuyển dụng đồng bộ Firestore, quy trình 3 bước, FAQ & WebFooter.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/career_item.dart';
import '../../models/info_topic.dart';
import '../../models/store_item.dart';
import '../../repositories/admin_repository.dart';
import '../catalog/catalog_providers.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';

part 'info_screen_careers.dart';
part 'info_screen_sections.dart';

final _infoStoresStreamProvider = StreamProvider<List<StoreItem>>((ref) {
  return ref.watch(adminRepositoryProvider).allStoresStream();
});

class InfoScreen extends ConsumerStatefulWidget {
  const InfoScreen({required this.topicId, super.key});

  final String topicId;

  @override
  ConsumerState<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends ConsumerState<InfoScreen> {
  late final TextEditingController _trackController;
  late final ScrollController _scrollController;

  static const _pillMeta = <String, (String label, IconData icon)>{
    'about': ('Về DHHShop', Icons.storefront_outlined),
    'careers': ('Tuyển Dụng', Icons.work_outline_rounded),
    'contact': ('Hệ Thống Cửa Hàng', Icons.location_on_outlined),
    'warranty': ('Chính Sách Bảo Hành', Icons.verified_user_outlined),
    'return7': ('Đổi Trả 7 Ngày', Icons.assignment_return_outlined),
    'payguide': ('Hướng Dẫn Thanh Toán', Icons.credit_card_outlined),
    'track': ('Tra Cứu Đơn Hàng', Icons.local_shipping_outlined),
  };

  @override
  void initState() {
    super.initState();
    _trackController = TextEditingController();
    _scrollController = ScrollController();
  }

  @override
  void didUpdateWidget(InfoScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.topicId != widget.topicId) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTop());
    }
  }

  @override
  void dispose() {
    _trackController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _goToTopic(String id) {
    _scrollToTop();
    GoRouter.maybeOf(context)?.go('/info/$id');
  }

  InfoTopicData get _currentTopic =>
      kInfoTopics[widget.topicId] ?? kInfoTopics['about']!;

  void _handleCta(InfoTopicData data) {
    switch (data.ctaAction) {
      case 'category':
        GoRouter.maybeOf(context)?.go('/category');
      case 'orders':
        GoRouter.maybeOf(context)?.go('/orders');
      case 'chat':
        GoRouter.maybeOf(context)?.go('/chat');
      case 'call':
        _showCallDialog();
      case 'apply':
        _showApplyDialog();
      case 'home':
      default:
        GoRouter.maybeOf(context)?.go('/');
    }
  }

  void _showSimpleDialog({
    required String title,
    required Widget content,
    required String closeLabel,
    IconData icon = Icons.info_outline_rounded,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.line),
        ),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.navyPrimary, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: content,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navyPrimary,
              minimumSize: const Size(96, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(closeLabel),
          ),
        ],
      ),
    );
  }

  void _showCallDialog() {
    _showSimpleDialog(
      title: 'Hotline DHHShop',
      icon: Icons.support_agent_rounded,
      closeLabel: 'Đóng',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hotline hỗ trợ và tiếp nhận yêu cầu trực tiếp:',
            style: TextStyle(fontSize: 13.5, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryFixed),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '088.697.6868',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                    letterSpacing: 0.4,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.copy_rounded,
                    size: 19,
                    color: AppColors.navyPrimary,
                  ),
                  tooltip: 'Sao chép số điện thoại',
                  onPressed: () {
                    Clipboard.setData(const ClipboardData(text: '0886976868'));
                    AppFeedback.showSnackBar(
                      context,
                      'Đã sao chép hotline: 088 697 6868',
                      duration: const Duration(seconds: 2),
                    );
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Thời gian làm việc: 08:00 – 20:00 (Cả 7 ngày trong tuần).',
            style: TextStyle(fontSize: 12.5, color: AppColors.ink3),
          ),
        ],
      ),
    );
  }

  void _showApplyDialog({String? jobTitle}) {
    _showSimpleDialog(
      title: jobTitle == null
          ? 'Ứng tuyển tại DHHShop'
          : 'Ứng tuyển: $jobTitle',
      icon: Icons.work_outline_rounded,
      closeLabel: 'Đã hiểu',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            jobTitle == null
                ? 'Chúng tôi luôn chào đón các bạn gia nhập đội ngũ DHHShop!'
                : 'Nộp hồ sơ nhanh cho vị trí "$jobTitle" và nhận kết quả sơ loại trong 24 giờ làm việc:',
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.surfaceContainer),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ApplyInfoRow(
                  icon: Icons.mail_outline_rounded,
                  label: 'Email nhận CV',
                  value: 'cuaHangDHH@gmail.com',
                ),
                SizedBox(height: 10),
                _ApplyInfoRow(
                  icon: Icons.phone_in_talk_rounded,
                  label: 'Hotline tuyển dụng',
                  value: '088.697.6868 (gặp quản lý)',
                ),
                SizedBox(height: 10),
                _ApplyInfoRow(
                  icon: Icons.location_on_outlined,
                  label: 'Phỏng vấn trực tiếp',
                  value: '83–85 Thái Hà, Đống Đa, Hà Nội',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _currentTopic;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 900;
    final main = _buildMainContent(data, isDesktop: isDesktop);
    final sidebar = _buildSidebar(data);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 24 : 14,
                    vertical: 18,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBreadcrumb(data),
                      const SizedBox(height: 14),
                      _buildSubNavPillStrip(data, isDesktop: isDesktop),
                      const SizedBox(height: 18),
                      if (isDesktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: main),
                            const SizedBox(width: 24),
                            SizedBox(width: 320, child: sidebar),
                          ],
                        )
                      else ...[
                        main,
                        const SizedBox(height: 20),
                        sidebar,
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const WebFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildBreadcrumb(InfoTopicData data) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 4,
      children: [
        GestureDetector(
          onTap: () => GoRouter.maybeOf(context)?.go('/'),
          child: const MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 3, horizontal: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.home_outlined,
                    size: 15,
                    color: AppColors.navyPrimary,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Trang chủ',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.navyPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Icon(
          Icons.chevron_right_rounded,
          size: 16,
          color: AppColors.ink4,
        ),
        Text(
          '${data.icon} ${data.title}',
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  /// Dải pill điều hướng 7 chủ đề chuẩn Stitch — dùng `GestureDetector` + `Wrap`
  /// để không trùng lặp `InkWell` sidebar hay `Scrollable.first` trong widget test.
  Widget _buildSubNavPillStrip(InfoTopicData current, {required bool isDesktop}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isDesktop ? 10 : 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final id in kInfoTopicOrder)
                  _buildTopicPill(
                    id: id,
                    selected: id == current.id,
                  ),
              ],
            ),
          ),
          if (isDesktop) ...[
            const SizedBox(width: 10),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _showCallDialog,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.primaryFixed),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.circle,
                        size: 7,
                        color: AppColors.flameBright,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'HR Hotline: ',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '088.697.6868',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTopicPill({required String id, required bool selected}) {
    final meta = _pillMeta[id]!;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => _goToTopic(id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.navyPrimary : AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                meta.$2,
                size: 14,
                color: selected ? Colors.white : AppColors.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                meta.$1,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? Colors.white : AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard(
    InfoTopicData data, {
    required String leadText,
    required bool isDesktop,
  }) {
    final badgeLabel =
        data.id == 'careers' ? 'ĐỒNG BỘ UC-25' : 'THÔNG TIN CHÍNH THỨC';

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 3,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.navyPrimary, AppColors.flameBright],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isDesktop ? 24 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryFixed,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeLabel,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyPrimary,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: AppColors.flameBright,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Cập nhật tức thì',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        data.icon,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        data.title,
                        style: TextStyle(
                          fontSize: isDesktop ? 25 : 21,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurface,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  leadText,
                  style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.6,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildSectionCard({
    String? title,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(18),
  }) {
    return CustomerCard(
      title: title,
      margin: const EdgeInsets.only(top: 16),
      padding: padding,
      radius: 16,
      child: child,
    );
  }
}
