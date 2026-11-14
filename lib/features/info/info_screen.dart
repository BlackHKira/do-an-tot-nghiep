// lib/features/info/info_screen.dart
// Màn hình 7 chủ đề thông tin tĩnh — prototype §15 (15-info.js).
// Bố cục 2 cột Web + Responsive Mobile, Breadcrumb, danh mục nội dung khác và CTA.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/career_item.dart';
import '../../models/info_topic.dart';
import '../../repositories/admin_repository.dart';
import '../catalog/catalog_providers.dart';
import '../shell/customer_ui.dart';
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
    context.go('/info/$id');
  }

  InfoTopicData get _currentTopic =>
      kInfoTopics[widget.topicId] ?? kInfoTopics['about']!;

  void _handleCta(InfoTopicData data) {
    switch (data.ctaAction) {
      case 'category':
        context.go('/category');
      case 'orders':
        context.go('/orders');
      case 'chat':
        context.go('/chat');
      case 'call':
        _showCallDialog();
      case 'apply':
        _showApplyDialog();
      case 'home':
      default:
        context.go('/');
    }
  }

  void _showSimpleDialog({
    required String title,
    required Widget content,
    required String closeLabel,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(title),
        content: content,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(closeLabel),
          ),
        ],
      ),
    );
  }

  void _showCallDialog() {
    _showSimpleDialog(
      title: '📞 Hotline DHHShop',
      closeLabel: 'Đóng',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hotline hỗ trợ và tiếp nhận yêu cầu:',
            style: TextStyle(fontSize: 14, color: AppColors.ink2),
          ),
          const SizedBox(height: 10),
          CustomerBanner(
            bgColor: AppColors.brand50,
            borderColor: AppColors.brand200,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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

  void _showApplyDialog() {
    _showSimpleDialog(
      title: '💼 Ứng tuyển tại DHHShop',
      closeLabel: 'Đã hiểu',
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _currentTopic;
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    final main = _buildMainContent(data);
    final sidebar = _buildSidebar(data);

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
                      _buildBreadcrumb(data),
                      const SizedBox(height: 16),
                      if (!isDesktop) ...[
                        _buildMobileTopicSelector(data),
                        const SizedBox(height: 16),
                      ],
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
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final id = kInfoTopicOrder[index];
          final topic = kInfoTopics[id]!;
          final isSelected = topic.id == current.id;

          return InkWell(
            onTap: () => _goToTopic(id),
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
    final dynamicJobs = ref.watch(careersStreamProvider).value;
    final hasDynamicJobs = dynamicJobs != null && dynamicJobs.isNotEmpty;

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomerCard(
          padding: const EdgeInsets.all(22),
          boxShadow: const [],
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
        ],
        if (data.contactRows != null)
          _buildKeyValueSection(
            title: 'Thông tin liên hệ',
            rows: data.contactRows!,
            keyFontSize: 13.5,
            verticalPadding: 8,
          ),
        if (data.tableHead != null && data.tableRows != null)
          _buildSectionCard(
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
                          DataCell(Text(
                            row[0],
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600),
                          )),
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
                          DataCell(Text(
                            row[2],
                            style: const TextStyle(
                                fontSize: 12.5, color: AppColors.ink3),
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
                    textColor: AppColors.ink1,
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
        if (data.bankRows != null)
          _buildKeyValueSection(
            title: 'Thông tin tài khoản thụ hưởng',
            rows: data.bankRows!,
            keyFontSize: 13,
            verticalPadding: 6,
          ),
        if (data.id == 'track') _buildTrackOrderCard(),
        if (data.orderStatuses != null) _buildOrderStatusesCard(data.orderStatuses!),
        if (data.steps != null && data.orderStatuses == null)
          _buildStepsCard(data.steps!),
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
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink1,
                      ),
                    ),
                    if (isDynamic) ...[
                      const SizedBox(height: 6),
                      CustomerBadge(
                        label: isActive
                            ? 'Đang nhận hồ sơ'
                            : 'Tạm dừng nhận hồ sơ',
                        bgColor:
                            isActive ? AppColors.okLight : AppColors.warnLight,
                        borderColor: isActive
                            ? AppColors.ok.withValues(alpha: 0.3)
                            : const Color(0xFFFDE68A),
                        fgColor: isActive
                            ? AppColors.okDark
                            : const Color(0xFFB45309),
                        fontSize: 11.5,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                      ),
                    ],
                  ],
                ),
              ),
              CustomerBadge(
                label: pay,
                bgColor: AppColors.okLight,
                fgColor: AppColors.okDark,
                fontSize: 12,
                radius: 12,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            SizedBox(height: isDynamic ? 10 : 8),
            Text(
              description,
              style: const TextStyle(
                  fontSize: 13.5, color: AppColors.ink3, height: 1.4),
            ),
          ],
          if (requirements.isNotEmpty) ...[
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
            for (final rawReq in requirements)
              _buildRequirementRow(CareerRequirement.parse(rawReq)),
          ],
          if (isDynamic) ...[
            const SizedBox(height: 12),
            if (isActive)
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
                  color: AppColors.ink4,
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
      textColor: req.isPositive ? AppColors.ink2 : const Color(0xFF991B1B),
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
          for (final row in rows)
            CustomerKVRow(
              label: row.key,
              value: row.value,
              labelStyle: TextStyle(fontSize: keyFontSize, color: AppColors.ink3),
              valueStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink1,
              ),
              padding: EdgeInsets.symmetric(vertical: verticalPadding),
            ),
        ],
      ),
    );
  }

  Widget _buildTrackOrderCard() {
    void submit(String raw) {
      final code = raw.trim();
      context.go(
        code.isNotEmpty
            ? '/orders?q=${Uri.encodeComponent(code)}'
            : '/orders',
      );
    }

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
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
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: border,
                    enabledBorder: border,
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                          color: AppColors.brand600, width: 1.5),
                    ),
                  ),
                  onSubmitted: (val) {
                    if (val.trim().isNotEmpty) submit(val);
                  },
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand600,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => submit(_trackController.text),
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
                          height: 1.4,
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
                        color: AppColors.ink1,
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
    return CustomerCard(
      padding: const EdgeInsets.all(18),
      boxShadow: const [],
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
              onTap: () => _goToTopic(topic.id),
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
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brand600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              elevation: 0,
            ),
            onPressed: () => _handleCta(current),
            child: Text(
              current.ctaLabel,
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
          if (current.note != null) ...[
            const SizedBox(height: 14),
            CustomerBanner(
              bgColor: AppColors.brand50,
              borderColor: AppColors.brand200,
              padding: const EdgeInsets.all(12),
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

  Widget _buildSectionCard({
    String? title,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(18),
  }) {
    return CustomerCard(
      title: title,
      margin: const EdgeInsets.only(top: 16),
      padding: padding,
      boxShadow: const [],
      child: child,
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
    this.textColor = AppColors.ink1,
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
              color: isPositive ? AppColors.ok : AppColors.err,
              fontWeight: FontWeight.bold,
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
        color: AppColors.brand50,
        shape: BoxShape.circle,
        border: bordered ? Border.all(color: AppColors.brand200) : null,
      ),
      child: Text(
        '$number',
        style: TextStyle(
          fontSize: bordered ? 12.5 : 12,
          fontWeight: FontWeight.w800,
          color: bordered ? AppColors.brand700 : AppColors.brand600,
        ),
      ),
    );
  }
}
