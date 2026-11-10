// lib/features/info/info_screen.dart
// Màn hình 7 chủ đề thông tin tĩnh — prototype §15 (15-info.js).
// Bố cục 2 cột Web + Responsive Mobile, Breadcrumb, danh mục nội dung khác và CTA.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../models/career_item.dart';
import '../../models/info_topic.dart';
import '../../repositories/admin_repository.dart';
import '../catalog/catalog_providers.dart';
import '../shell/web_footer.dart';

class InfoScreen extends ConsumerStatefulWidget {
  const InfoScreen({required this.topicId, super.key});

  final String topicId;

  @override
  ConsumerState<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends ConsumerState<InfoScreen> {
  late final TextEditingController _trackController;
  late final ScrollController _scrollController;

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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      });
    }
  }

  @override
  void dispose() {
    _trackController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  InfoTopicData get _currentTopic {
    return kInfoTopics[widget.topicId] ?? kInfoTopics['about']!;
  }

  void _handleCta(InfoTopicData data) {
    switch (data.ctaAction) {
      case 'category':
        context.go('/category');
      case 'home':
        context.go('/');
      case 'orders':
        context.go('/orders');
      case 'chat':
        context.go('/chat');
      case 'call':
        _showCallDialog();
      case 'apply':
        _showApplyDialog();
      default:
        context.go('/');
    }
  }

  void _showCallDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Row(
          children: [
            Text('📞 Hotline DHHShop'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hotline hỗ trợ và tiếp nhận yêu cầu:',
              style: TextStyle(fontSize: 14, color: AppColors.ink2),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.brand50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.brand200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '088.697.6868',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.brand700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 20, color: AppColors.brand700),
                    tooltip: 'Sao chép số điện thoại',
                    onPressed: () {
                      Clipboard.setData(const ClipboardData(text: '0886976868'));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Đã sao chép hotline: 088 697 6868'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                      Navigator.pop(ctx);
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  void _showApplyDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Row(
          children: [
            Text('💼 Ứng tuyển tại DHHShop'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Chúng tôi luôn chào đón các bạn gia nhập đội ngũ DHHShop!',
              style: TextStyle(fontSize: 14, color: AppColors.ink2),
            ),
            SizedBox(height: 12),
            Text(
              '• Gửi CV/thông tin ứng tuyển qua Email:\n  cuaHangDHH@gmail.com\n\n'
              '• Hoặc liên hệ trực tiếp hotline:\n  088.697.6868 (gặp quản lý)\n\n'
              '• Phỏng vấn trực tiếp tại:\n  83–85 Thái Hà, Đống Đa, Hà Nội.',
              style: TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.ink1),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đã hiểu'),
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

    return Scaffold(
      backgroundColor: AppColors.bg,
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
                    horizontal: isDesktop ? 24 : 16,
                    vertical: 18,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Breadcrumb
                      _buildBreadcrumb(data),
                      const SizedBox(height: 16),

                      if (!isDesktop) ...[
                        // Mobile: Thanh chọn chủ đề cuộn ngang
                        _buildMobileTopicSelector(data),
                        const SizedBox(height: 16),
                      ],

                      if (isDesktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildMainContent(data)),
                            const SizedBox(width: 24),
                            SizedBox(
                              width: 320,
                              child: _buildSidebar(data),
                            ),
                          ],
                        )
                      else ...[
                        _buildMainContent(data),
                        const SizedBox(height: 20),
                        _buildSidebar(data),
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => context.go('/'),
          borderRadius: BorderRadius.circular(4),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('🏠', style: TextStyle(fontSize: 13)),
                SizedBox(width: 4),
                Text(
                  'Trang chủ',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.brand600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Text('›', style: TextStyle(color: AppColors.ink4, fontSize: 14)),
        ),
        Text(
          '${data.icon} ${data.title}',
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.ink2,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildMobileTopicSelector(InfoTopicData current) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kInfoTopicOrder.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final id = kInfoTopicOrder[index];
          final topic = kInfoTopics[id]!;
          final isSelected = topic.id == current.id;

          return InkWell(
            onTap: () {
              if (_scrollController.hasClients) {
                _scrollController.jumpTo(0);
              }
              context.go('/info/$id');
            },
            borderRadius: BorderRadius.circular(19),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.brand600 : Colors.white,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                  color: isSelected ? AppColors.brand600 : AppColors.line,
                ),
              ),
              child: Text(
                '${topic.icon} ${topic.title}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.ink1,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMainContent(InfoTopicData data) {
    final storeSettings = ref.watch(storeSettingsProvider).value;
    final careersAsync = ref.watch(careersStreamProvider);
    final dynamicJobs = careersAsync.value;
    final hasDynamicJobs = dynamicJobs != null && dynamicJobs.isNotEmpty;

    final leadText = (data.id == 'about' &&
            storeSettings != null &&
            storeSettings.aboutIntro.isNotEmpty)
        ? storeSettings.aboutIntro
        : data.lead;

    final List<InfoBlock>? effectiveBlocks;
    if (data.id == 'about' &&
        storeSettings != null &&
        storeSettings.commitments.isNotEmpty) {
      effectiveBlocks = [
        InfoBlock(header: 'Cam kết của chúng tôi', items: storeSettings.commitments),
      ];
    } else {
      effectiveBlocks = data.blocks;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Khối tiêu đề + dẫn nhập
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(data.icon, style: const TextStyle(fontSize: 26)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      data.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink1,
                        letterSpacing: -0.3,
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
                  color: AppColors.ink2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Các khối cam kết (Giới thiệu)
        if (effectiveBlocks != null)
          for (final block in effectiveBlocks) ...[
            _buildCard(
              title: block.header,
              child: Column(
                children: [
                  for (final item in block.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('✓ ',
                              style: TextStyle(
                                  color: AppColors.ok,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15)),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(
                                  fontSize: 13.5, height: 1.45, color: AppColors.ink1),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

        // Tuyển dụng (Jobs) — Firestore dynamic hoặc fallback tĩnh
        if (data.id == 'careers') ...[
          if (hasDynamicJobs)
            for (final job in dynamicJobs) ...[
              _buildCard(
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
                              Text(
                                job.title,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink1,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: job.isActive
                                      ? AppColors.okLight
                                      : const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: job.isActive
                                        ? AppColors.ok.withValues(alpha: 0.3)
                                        : const Color(0xFFFDE68A),
                                  ),
                                ),
                                child: Text(
                                  job.isActive
                                      ? 'Đang nhận hồ sơ'
                                      : 'Tạm dừng nhận hồ sơ',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: job.isActive
                                        ? AppColors.okDark
                                        : const Color(0xFFB45309),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.okLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            job.pay,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.okDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (job.description.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        job.description,
                        style: const TextStyle(
                            fontSize: 13.5, color: AppColors.ink3, height: 1.4),
                      ),
                    ],
                    if (job.requirements.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'YÊU CẦU',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink4,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final rawReq in job.requirements) ...[
                        () {
                          final req = CareerRequirement.parse(rawReq);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  req.isPositive ? '✓ ' : '✗ ',
                                  style: TextStyle(
                                    color: req.isPositive ? AppColors.ok : AppColors.err,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    req.text,
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.4,
                                      color: req.isPositive ? AppColors.ink2 : const Color(0xFF991B1B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }(),
                      ],
                    ],
                    const SizedBox(height: 12),
                    if (job.isActive)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _showApplyDialog,
                          icon: const Icon(Icons.send_rounded, size: 16),
                          label: const Text('Ứng tuyển vị trí này'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.brand600,
                            side: const BorderSide(color: AppColors.brand600),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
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
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ]
          else if (data.jobs != null)
            for (final job in data.jobs!) ...[
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            job.title,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink1,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.okLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            job.pay,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.okDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      job.description,
                      style: const TextStyle(
                          fontSize: 13.5, color: AppColors.ink3, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'YÊU CẦU',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink4,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final rawReq in job.requirements) ...[
                      () {
                        final req = CareerRequirement.parse(rawReq);
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.isPositive ? '✓ ' : '✗ ',
                                style: TextStyle(
                                  color: req.isPositive ? AppColors.ok : AppColors.err,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  req.text,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.4,
                                    color: req.isPositive ? AppColors.ink2 : const Color(0xFF991B1B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }(),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
        ],

        // Liên hệ (Contact Rows)
        if (data.contactRows != null) ...[
          _buildCard(
            title: 'Thông tin liên hệ',
            child: Column(
              children: [
                for (final row in data.contactRows!)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          row.key,
                          style: const TextStyle(
                              fontSize: 13.5, color: AppColors.ink3),
                        ),
                        const SizedBox(width: 16),
                        Flexible(
                          child: Text(
                            row.value,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Bảng bảo hành (Warranty Table)
        if (data.tableHead != null && data.tableRows != null) ...[
          _buildCard(
            title: 'Thời hạn bảo hành theo nhóm hàng',
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(AppColors.bg),
                  columnSpacing: 24,
                  columns: [
                    for (final head in data.tableHead!)
                      DataColumn(
                        label: Text(
                          head,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink2,
                          ),
                        ),
                      ),
                  ],
                  rows: [
                    for (final row in data.tableRows!)
                      DataRow(
                        cells: [
                          DataCell(Text(row[0],
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600))),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.okLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                row[1],
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.okDark,
                                ),
                              ),
                            ),
                          ),
                          DataCell(Text(row[2],
                              style: const TextStyle(
                                  fontSize: 12.5, color: AppColors.ink3))),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Điều kiện đổi trả (Return Conditions)
        if (data.okConditions != null || data.noConditions != null) ...[
          if (data.okConditions != null)
            _buildCard(
              title: '✅ Được đổi trả khi',
              child: Column(
                children: [
                  for (final item in data.okConditions!)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('✓ ',
                              style: TextStyle(
                                  color: AppColors.ok,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15)),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(
                                  fontSize: 13.5, height: 1.45, color: AppColors.ink1),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          if (data.noConditions != null)
            _buildCard(
              title: '⛔ Không áp dụng khi',
              child: Column(
                children: [
                  for (final item in data.noConditions!)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('✗ ',
                              style: TextStyle(
                                  color: AppColors.err,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15)),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(
                                  fontSize: 13.5, height: 1.45, color: AppColors.ink1),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 16),
        ],

        // Hình thức thanh toán (Pay Methods & Bank Info)
        if (data.payMethods != null) ...[
          _buildCard(
            title: 'Hai hình thức thanh toán',
            child: Column(
              children: [
                for (final p in data.payMethods!)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.ink3,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        if (data.bankRows != null) ...[
          _buildCard(
            title: 'Thông tin tài khoản thụ hưởng',
            child: Column(
              children: [
                for (final row in data.bankRows!)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.key,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.ink3)),
                        const SizedBox(width: 16),
                        Flexible(
                          child: Text(
                            row.value,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Tra cứu đơn hàng (Track Input Form)
        if (data.id == 'track') ...[
          _buildCard(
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
                          hintStyle: const TextStyle(
                              fontSize: 13.5, color: AppColors.ink4),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: AppColors.line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: AppColors.line),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: AppColors.brand600, width: 1.5),
                          ),
                        ),
                        onSubmitted: (val) {
                          if (val.trim().isNotEmpty) {
                            context.go('/orders?q=${Uri.encodeComponent(val.trim())}');
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brand600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () {
                        final code = _trackController.text.trim();
                        if (code.isNotEmpty) {
                          context.go('/orders?q=${Uri.encodeComponent(code)}');
                        } else {
                          context.go('/orders');
                        }
                      },
                      icon: const Icon(Icons.search, size: 18),
                      label: const Text('Tra cứu',
                          style: TextStyle(fontWeight: FontWeight.w700)),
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
          ),
          const SizedBox(height: 16),
        ],

        // Trạng thái đơn hàng (Order Statuses)
        if (data.orderStatuses != null) ...[
          _buildCard(
            title: 'Các giai đoạn của đơn hàng',
            child: Column(
              children: [
                for (final (i, st) in data.orderStatuses!.indexed)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.brand50,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.brand200),
                        ),
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.brand700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  st.label,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink1,
                                  ),
                                ),
                                const SizedBox(width: 6),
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
                                  color: AppColors.ink3,
                                  height: 1.4),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Quy trình các bước (Steps)
        if (data.steps != null && data.orderStatuses == null) ...[
          _buildCard(
            title: 'Quy trình thực hiện',
            child: Column(
              children: [
                for (var i = 0; i < data.steps!.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.brand50,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.brand600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            data.steps![i],
                            style: const TextStyle(
                                fontSize: 13.5, height: 1.45, color: AppColors.ink1),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildSidebar(InfoTopicData current) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'NỘI DUNG KHÁC',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.ink4,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
          for (final topic in kInfoTopicOrder
              .where((id) => id != current.id)
              .map((id) => kInfoTopics[id]!)) ...[
            InkWell(
              onTap: () {
                if (_scrollController.hasClients) {
                  _scrollController.jumpTo(0);
                }
                context.go('/info/${topic.id}');
              },
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                child: Row(
                  children: [
                    Text(topic.icon, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        topic.title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink2,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios,
                        size: 11, color: AppColors.ink4),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, thickness: 0.5, color: AppColors.line),
          ],
          const SizedBox(height: 16),

          // Nút CTA
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brand600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              elevation: 0,
            ),
            onPressed: () => _handleCta(current),
            child: Text(
              current.ctaLabel,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),

          // Ghi chú (Note)
          if (current.note != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.brand50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.brand200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ℹ️ ', style: TextStyle(fontSize: 13)),
                  Expanded(
                    child: Text(
                      current.note!,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: AppColors.brand700,
                      ),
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

  Widget _buildCard({
    String? title,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(18),
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink1,
                ),
              ),
            ),
            const Divider(height: 1, thickness: 0.8, color: AppColors.line),
          ],
          Padding(
            padding: padding,
            child: child,
          ),
        ],
      ),
    );
  }
}
