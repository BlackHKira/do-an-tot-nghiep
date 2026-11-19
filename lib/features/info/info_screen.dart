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

  Widget _buildMainContent(InfoTopicData data, {required bool isDesktop}) {
    final storeSettings = ref.watch(storeSettingsProvider).value;
    final dynamicJobs = ref.watch(careersStreamProvider).value;
    final hasDynamicJobs = dynamicJobs != null && dynamicJobs.isNotEmpty;
    final stores = ref.watch(_infoStoresStreamProvider).value;

    final leadText = (data.id == 'about' &&
            storeSettings != null &&
            storeSettings.aboutIntro.isNotEmpty)
        ? storeSettings.aboutIntro
        : data.lead;

    final effectiveBlocks = (data.id == 'about' &&
            storeSettings != null &&
            storeSettings.commitments.isNotEmpty)
        ? [
            InfoBlock(
              header: 'Cam kết của chúng tôi',
              items: storeSettings.commitments,
            ),
          ]
        : data.blocks;

    final totalJobCount =
        hasDynamicJobs ? dynamicJobs.length : (data.jobs?.length ?? 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeroCard(data, leadText: leadText, isDesktop: isDesktop),
        if (data.id == 'careers') ...[
          const SizedBox(height: 16),
          _buildCareerPerksStrip(isDesktop: isDesktop),
        ],
        if (effectiveBlocks != null)
          for (final block in effectiveBlocks)
            _buildSectionCard(
              title: block.header,
              child: Column(
                children: [
                  for (final item in block.items)
                    _CheckRow(text: item, isPositive: true, verticalPadding: 6),
                ],
              ),
            ),
        if (data.id == 'careers') ...[
          const SizedBox(height: 20),
          _buildCareersSectionHeader(totalJobCount),
          if (hasDynamicJobs)
            for (final job in dynamicJobs)
              _buildJobCard(
                title: job.title,
                pay: job.pay,
                description: job.description,
                requirements: job.requirements,
                isDynamic: true,
                isActive: job.isActive,
              )
          else if (data.jobs != null)
            for (final job in data.jobs!)
              _buildJobCard(
                title: job.title,
                pay: job.pay,
                description: job.description,
                requirements: job.requirements,
              ),
          _buildHiringProcessCard(isDesktop: isDesktop),
          _buildCareersFaqCard(),
        ],
        if (data.contactRows != null)
          _buildKeyValueSection(
            title: 'Thông tin liên hệ',
            rows: data.contactRows!,
            keyFontSize: 13.5,
            verticalPadding: 8,
          ),
        if (data.id == 'contact' && stores != null) ...[
          Builder(
            builder: (_) {
              final activeStores =
                  stores.where((s) => !s.isDeleted && s.isActive).toList();
              if (activeStores.isEmpty) return const SizedBox.shrink();
              return _buildStoresDirectoryCard(activeStores);
            },
          ),
        ],
        if (data.tableHead != null && data.tableRows != null)
          _buildSectionCard(
            title: 'Thời hạn bảo hành theo nhóm hàng',
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(12),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor:
                      WidgetStateProperty.all(AppColors.surfaceLow),
                  columnSpacing: 26,
                  columns: [
                    for (final head in data.tableHead!)
                      DataColumn(
                        label: Text(
                          head,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                  ],
                  rows: [
                    for (final row in data.tableRows!)
                      DataRow(
                        cells: [
                          DataCell(Text(
                            row[0],
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          )),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.emeraldBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                row[1],
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ),
                          ),
                          DataCell(Text(
                            row[2],
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.onSurfaceVariant,
                            ),
                          )),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        if (data.okConditions != null)
          _buildSectionCard(
            title: '✅ Được đổi trả khi',
            child: Column(
              children: [
                for (final item in data.okConditions!)
                  _CheckRow(text: item, isPositive: true, verticalPadding: 5),
              ],
            ),
          ),
        if (data.noConditions != null)
          _buildSectionCard(
            title: '⛔ Không áp dụng khi',
            child: Column(
              children: [
                for (final item in data.noConditions!)
                  _CheckRow(
                    text: item,
                    isPositive: false,
                    textColor: AppColors.onSurface,
                    verticalPadding: 5,
                  ),
              ],
            ),
          ),
        if (data.payMethods != null)
          _buildSectionCard(
            title: 'Hai hình thức thanh toán',
            child: Column(
              children: [
                for (final p in data.payMethods!)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.surfaceContainer),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (data.bankRows != null)
          _buildKeyValueSection(
            title: 'Thông tin tài khoản thụ hưởng',
            rows: data.bankRows!,
            keyFontSize: 13,
            verticalPadding: 7,
          ),
        if (data.id == 'track') _buildTrackOrderCard(),
        if (data.orderStatuses != null)
          _buildOrderStatusesCard(data.orderStatuses!),
        if (data.steps != null && data.orderStatuses == null)
          _buildStepsCard(data.steps!),
      ],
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

  Widget _buildCareerPerksStrip({required bool isDesktop}) {
    const perks = [
      (
        Icons.payments_outlined,
        AppColors.flameSoft,
        AppColors.flame,
        'Thu nhập cạnh tranh',
        'Thưởng KPI minh bạch theo năng lực & doanh số',
      ),
      (
        Icons.verified_user_outlined,
        AppColors.primaryFixed,
        AppColors.navyPrimary,
        '100% Đóng bảo hiểm',
        'Đào tạo chuẩn Apple AASP & chứng chỉ toàn cầu',
      ),
      (
        Icons.laptop_mac_rounded,
        AppColors.flameSoft,
        AppColors.flame,
        'Môi trường hiện đại',
        'Trang bị thiết bị làm việc, văn hóa trẻ trung',
      ),
      (
        Icons.celebration_outlined,
        AppColors.surfaceContainer,
        AppColors.navyPrimary,
        'Thưởng lễ & Tháng 13',
        'Review lương định kỳ & du lịch team hằng năm',
      ),
    ];

    if (isDesktop) {
      return Row(
        children: [
          for (var i = 0; i < perks.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: _perkTile(perks[i])),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _perkTile(perks[0])),
            const SizedBox(width: 10),
            Expanded(child: _perkTile(perks[1])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _perkTile(perks[2])),
            const SizedBox(width: 10),
            Expanded(child: _perkTile(perks[3])),
          ],
        ),
      ],
    );
  }

  Widget _perkTile(
    (IconData icon, Color bg, Color fg, String title, String desc) perk,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceContainer),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: perk.$2,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(perk.$1, size: 17, color: perk.$3),
          ),
          const SizedBox(height: 8),
          Text(
            perk.$4,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            perk.$5,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCareersSectionHeader(int totalCount) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Vị Trí Đang Mở Tuyển Dụng',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
              letterSpacing: -0.3,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primaryFixed,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            'Tất cả ($totalCount)',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.navyPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildJobCard({
    required String title,
    required String pay,
    required String description,
    required List<String> requirements,
    bool isDynamic = false,
    bool isActive = true,
  }) {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isDynamic) ...[
                      CustomerBadge(
                        label: isActive
                            ? 'Đang nhận hồ sơ'
                            : 'Tạm dừng nhận hồ sơ',
                        bgColor: isActive
                            ? AppColors.emeraldBg
                            : AppColors.amberBg,
                        borderColor: isActive
                            ? AppColors.emerald.withValues(alpha: 0.25)
                            : AppColors.amberWarn.withValues(alpha: 0.3),
                        fgColor: isActive
                            ? AppColors.emerald
                            : AppColors.amberWarn,
                        fontSize: 11,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              CustomerBadge(
                label: pay,
                bgColor: AppColors.flameSoft,
                fgColor: AppColors.flame,
                fontSize: 12,
                radius: 999,
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
          if (requirements.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'YÊU CẦU',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink3,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final rawReq in requirements)
                    _buildRequirementRow(CareerRequirement.parse(rawReq)),
                ],
              ),
            ),
          ],
          if (isDynamic) ...[
            const SizedBox(height: 12),
            if (isActive)
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: () => _showApplyDialog(jobTitle: title),
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Ứng tuyển vị trí này'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              )
            else
              const Text(
                '(Vị trí này tạm ngưng nhận hồ sơ hoặc đã tuyển đủ)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                  color: AppColors.ink3,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildRequirementRow(CareerRequirement req) {
    return _CheckRow(
      text: req.text,
      isPositive: req.isPositive,
      verticalPadding: 3,
      iconSize: 14,
      textSize: 13,
      lineHeight: 1.4,
      textColor: req.isPositive ? AppColors.onSurface : AppColors.crimson,
    );
  }

  Widget _buildHiringProcessCard({required bool isDesktop}) {
    const flowSteps = [
      ('01', 'Nộp hồ sơ nhanh', 'Gửi CV qua email hoặc gọi trực tiếp hotline'),
      ('02', 'Phỏng vấn 1:1', 'Trao đổi trực tiếp tại cửa hàng trong 24–48h'),
      ('03', 'Nhận việc & Đào tạo', 'Onboarding bài bản, hưởng lương ngay từ ngày 1'),
    ];

    return _buildSectionCard(
      title: 'Quy trình ứng tuyển 3 bước',
      child: isDesktop
          ? Row(
              children: [
                for (var i = 0; i < flowSteps.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: _hiringStepTile(flowSteps[i])),
                ],
              ],
            )
          : Column(
              children: [
                for (var i = 0; i < flowSteps.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _hiringStepTile(flowSteps[i]),
                ],
              ],
            ),
    );
  }

  Widget _hiringStepTile((String num, String title, String desc) step) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceContainer),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.navyPrimary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'BƯỚC ${step.$1}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            step.$2,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            step.$3,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCareersFaqCard() {
    const faqs = [
      (
        'Thời gian phản hồi kết quả hồ sơ là bao lâu?',
        'Bộ phận nhân sự xem xét hồ sơ hằng ngày và liên hệ hẹn phỏng vấn trong vòng 24 giờ làm việc.',
      ),
      (
        'Chưa có kinh nghiệm bán lẻ công nghệ có ứng tuyển được không?',
        'Hoàn toàn được! DHHShop có lộ trình đào tạo kiến thức sản phẩm & kỹ năng tư vấn từ cơ bản đến nâng cao.',
      ),
      (
        'Ứng viên cần chuẩn bị gì khi tới phỏng vấn trực tiếp?',
        'Bạn chỉ cần mang theo CCCD bản gốc để đối chiếu thông tin và tinh thần cầu tiến, nhiệt huyết.',
      ),
    ];

    return _buildSectionCard(
      title: 'Câu hỏi thường gặp (FAQ)',
      child: Material(
        color: Colors.white,
        child: Column(
          children: [
            for (var i = 0; i < faqs.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: AppColors.line),
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 10),
                  title: Text(
                    faqs[i].$1,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        faqs[i].$2,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStoresDirectoryCard(List<StoreItem> stores) {
    return _buildSectionCard(
      title: 'Hệ thống cửa hàng & chi nhánh',
      child: Column(
        children: [
          for (var i = 0; i < stores.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.surfaceContainer),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (stores[i].code.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.navyPrimary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            stores[i].code,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          stores[i].name,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Đang mở cửa',
                          style: TextStyle(
                            color: AppColors.emerald,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (stores[i].address.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '📍 ${stores[i].address}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      if (stores[i].phone.isNotEmpty)
                        Text(
                          '📞 ${stores[i].phone}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      if (stores[i].openingHours.isNotEmpty)
                        Text(
                          '🕒 ${stores[i].openingHours}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildKeyValueSection({
    required String title,
    required List<InfoKeyValue> rows,
    required double keyFontSize,
    required double verticalPadding,
  }) {
    return _buildSectionCard(
      title: title,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.surfaceLow),
            CustomerKVRow(
              label: rows[i].key,
              value: rows[i].value,
              labelStyle: TextStyle(
                fontSize: keyFontSize,
                color: AppColors.onSurfaceVariant,
              ),
              valueStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
              padding: EdgeInsets.symmetric(vertical: verticalPadding),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrackOrderCard() {
    void submit(String raw) {
      final code = raw.trim();
      GoRouter.maybeOf(context)?.go(
        code.isNotEmpty
            ? '/orders?q=${Uri.encodeComponent(code)}'
            : '/orders',
      );
    }

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: AppColors.line),
    );

    return _buildSectionCard(
      title: 'Nhập mã đơn hàng để tra cứu',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _trackController,
                  decoration: InputDecoration(
                    hintText: 'Ví dụ: DH2405',
                    hintStyle:
                        const TextStyle(fontSize: 13.5, color: AppColors.ink4),
                    filled: true,
                    fillColor: AppColors.surfaceLow,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: border,
                    enabledBorder: border,
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(
                        color: AppColors.navyPrimary,
                        width: 1.5,
                      ),
                    ),
                  ),
                  onSubmitted: (val) {
                    if (val.trim().isNotEmpty) submit(val);
                  },
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(120, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                onPressed: () => submit(_trackController.text),
                icon: const Icon(Icons.search_rounded, size: 18),
                label: const Text(
                  'Tra cứu',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Mã đơn hàng được hiển thị trong mục "Tài khoản ➔ Đơn hàng của tôi".',
            style: TextStyle(fontSize: 12, color: AppColors.ink3),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderStatusesCard(List<InfoOrderStatus> statuses) {
    return _buildSectionCard(
      title: 'Các giai đoạn của đơn hàng',
      child: Column(
        children: [
          for (final (i, st) in statuses.indexed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StepBadge(number: i + 1, size: 28, bordered: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            st.label,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            '(${st.code})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontFamily: 'monospace',
                              color: AppColors.ink4,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        st.description,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStepsCard(List<String> steps) {
    return _buildSectionCard(
      title: 'Quy trình thực hiện',
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StepBadge(number: i + 1, size: 24, bordered: false),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: AppColors.onSurface,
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

  Widget _buildSidebar(InfoTopicData current) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomerCard(
          padding: const EdgeInsets.all(18),
          radius: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'NỘI DUNG KHÁC',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink3,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 10),
              for (final topic in kInfoTopicOrder
                  .where((id) => id != current.id)
                  .map((id) => kInfoTopics[id]!)) ...[
                InkWell(
                  onTap: () => _goToTopic(topic.id),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 9,
                      horizontal: 6,
                    ),
                    child: Row(
                      children: [
                        Text(topic.icon, style: const TextStyle(fontSize: 16)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            topic.title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: AppColors.ink4,
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, thickness: 0.6, color: AppColors.line),
              ],
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(46),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  elevation: 0,
                ),
                onPressed: () => _handleCta(current),
                child: Text(
                  current.ctaLabel,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (current.note != null) ...[
                const SizedBox(height: 14),
                CustomerBanner(
                  bgColor: AppColors.surfaceLow,
                  borderColor: AppColors.primaryFixed,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: AppColors.navyPrimary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          current.note!,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.navyPrimary, AppColors.brand700],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.smart_toy_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Trợ lý AI 24/7',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Cần tư vấn sản phẩm, bảo hành hoặc kiểm tra tồn kho tức thì?',
                style: TextStyle(
                  color: Color(0xFFDDE1FF),
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => GoRouter.maybeOf(context)?.go('/chat'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.navyPrimary,
                    minimumSize: const Size.fromHeight(40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Mở AI Assistant',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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

class _ApplyInfoRow extends StatelessWidget {
  const _ApplyInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.navyPrimary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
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

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.text,
    required this.isPositive,
    required this.verticalPadding,
    this.iconSize = 15,
    this.textSize = 13.5,
    this.lineHeight = 1.45,
    this.textColor = AppColors.onSurface,
  });

  final String text;
  final bool isPositive;
  final double verticalPadding;
  final double iconSize;
  final double textSize;
  final double lineHeight;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isPositive ? '✓ ' : '✗ ',
            style: TextStyle(
              color: isPositive ? AppColors.emerald : AppColors.crimson,
              fontWeight: FontWeight.w800,
              fontSize: iconSize,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: textSize,
                height: lineHeight,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({
    required this.number,
    required this.size,
    required this.bordered,
  });

  final int number;
  final double size;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryFixed,
        shape: BoxShape.circle,
        border: bordered ? Border.all(color: AppColors.navyPrimary) : null,
      ),
      child: Text(
        '$number',
        style: TextStyle(
          fontSize: bordered ? 12.5 : 12,
          fontWeight: FontWeight.w800,
          color: AppColors.navyPrimary,
        ),
      ),
    );
  }
}
