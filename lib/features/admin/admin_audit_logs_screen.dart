// lib/features/admin/admin_audit_logs_screen.dart
// Màn hình Tra cứu & Giám sát Nhật ký Kiểm toán Toàn hệ thống (Stitch Screen 20 UC-26).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/csv_exporter.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/audit_log_entry.dart';
import '../../repositories/admin_repository.dart';
import 'widgets/admin_ui_helpers.dart';

final adminAuditLogsProvider = StreamProvider<List<AuditLogEntry>>((ref) {
  return ref.watch(adminRepositoryProvider).auditLogsStream(limit: 200);
});

class AdminAuditLogsScreen extends ConsumerWidget {
  const AdminAuditLogsScreen({super.key});

  Future<void> _exportAuditCsv(
    BuildContext context,
    List<AuditLogEntry> logs,
  ) async {
    const headers = [
      'ID Log',
      'Thời gian',
      'Hành động',
      'Loại đối tượng',
      'ID đối tượng',
      'Người thực hiện',
      'Chi tiết',
      'Lý do',
    ];
    final rows = logs
        .map((l) => [
              l.id,
              l.createdAt != null ? formatDateTime(l.createdAt!) : '',
              l.action,
              l.targetType,
              l.targetId,
              l.actorEmail ?? l.userId,
              l.details ?? '',
              l.reason ?? '',
            ])
        .toList();
    final downloaded = await CsvExporter.exportCsv(
      filename: 'dhhshop_audit_logs_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );
    if (!context.mounted) return;
    AppFeedback.showSnackBar(
      context,
      downloaded
          ? 'Đã xuất file CSV ${logs.length} dòng nhật ký kiểm toán.'
          : 'Đã sao chép bảng CSV Audit Logs vào bộ nhớ tạm.',
      backgroundColor: AppColors.emerald,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(adminAuditLogsProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: logsAsync.when(
        loading: () => const AppLoadingState(
          message: 'Đang tải nhật ký kiểm toán hệ thống...',
        ),
        error: (err, _) => AppErrorState(
          message: 'Lỗi tải nhật ký kiểm toán: $err',
          onRetry: () => ref.invalidate(adminAuditLogsProvider),
        ),
        data: (allLogs) => ListView(
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width < 600 ? 14 : 24,
          ),
          children: [
            AdminAuditLogPanel(
              logs: allLogs,
              showStats: true,
              headerBuilder: (ctx, filtered) => _buildHeader(ctx, filtered),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, List<AuditLogEntry> filteredLogs) {
    return AdminPageHeader(
      breadcrumbs: const [
        'HỆ THỐNG QUẢN TRỊ',
        'PHÂN HỆ ADMIN (UC-26)',
        'NHẬT KÝ KIỂM TOÁN',
      ],
      title: 'Nhật Ký Kiểm Toán (Audit Logs)',
      leadingIcon: Icons.history_edu_rounded,
      leadingIconColor: AppColors.navyPrimary,
      leadingIconBg: AppColors.surfaceLow,
      subtitle:
          'Ghi nhận bất biến toàn bộ hành vi nhạy cảm: can thiệp dữ liệu ngoại lệ, phân quyền tài khoản, thay đổi kho, danh mục, hoá đơn VAT và cấu hình.',
      actions: [
        ElevatedButton.icon(
          onPressed: filteredLogs.isEmpty
              ? null
              : () => _exportAuditCsv(context, filteredLogs),
          icon: const Icon(Icons.file_download_outlined, size: 18),
          label: const Text(
            'Xuất CSV Audit Logs',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          style: adminPrimaryButtonStyle(),
        ),
      ],
    );
  }
}

/// Widget tra cứu & lọc Audit Logs dùng chung cho [AdminAuditLogsScreen] và [AdminSettingsScreen].
class AdminAuditLogPanel extends StatefulWidget {
  const AdminAuditLogPanel({
    super.key,
    required this.logs,
    this.showStats = false,
    this.compact = false,
    this.headerBuilder,
  });

  final List<AuditLogEntry> logs;
  final bool showStats;
  final bool compact;
  final Widget Function(BuildContext, List<AuditLogEntry> filtered)? headerBuilder;

  @override
  State<AdminAuditLogPanel> createState() => _AdminAuditLogPanelState();
}

class _AdminAuditLogPanelState extends State<AdminAuditLogPanel> {
  String _categoryFilter = 'all';
  String _searchQuery = '';
  bool _sortNewestFirst = true;

  static const _filterOptions = <(String, String, Color?)>[
    ('all', 'Tất cả', null),
    ('break_glass', 'Break-Glass', AppColors.crimson),
    ('user', 'Users & RBAC', AppColors.navyPrimary),
    ('store', 'Cửa hàng', AppColors.emerald),
    ('settings', 'Cấu hình & VietQR', null),
    ('inventory', 'Kho hàng', AppColors.amberWarn),
    ('category', 'Danh mục', null),
    ('order', 'VAT & Đơn hàng', AppColors.flame),
  ];

  bool _matchesCategory(AuditLogEntry log) {
    switch (_categoryFilter) {
      case 'break_glass':
        return log.action.startsWith('break_glass.');
      case 'user':
        return log.action.startsWith('user.');
      case 'store':
        return log.action.startsWith('store.');
      case 'settings':
        return log.action.startsWith('settings.');
      case 'inventory':
        return log.action.startsWith('inventory.') ||
            log.action.startsWith('stock.');
      case 'category':
        return log.action.startsWith('category.');
      case 'order':
        return log.action.startsWith('order.');
      default:
        return true;
    }
  }

  List<AuditLogEntry> _applyFilter() {
    final q = _searchQuery.toLowerCase().trim();
    var filtered = widget.logs.where((log) {
      if (q.isNotEmpty) {
        final haystack = [
          log.action,
          log.targetId,
          log.targetType,
          log.reason ?? '',
          log.details ?? '',
          log.actorEmail ?? '',
          log.userId,
        ];
        if (!haystack.any((s) => s.toLowerCase().contains(q))) return false;
      }
      return _matchesCategory(log);
    }).toList();
    if (!_sortNewestFirst) filtered = filtered.reversed.toList();
    return filtered;
  }

  static (Color color, Color bg, IconData icon) _metaForAction(String action) {
    if (action.startsWith('break_glass.')) {
      return (AppColors.crimson, AppColors.crimsonBg, Icons.gavel_rounded);
    }
    if (action.startsWith('user.')) {
      return (
        AppColors.navyPrimary,
        AppColors.primaryFixed,
        Icons.person_rounded,
      );
    }
    if (action.startsWith('store.')) {
      return (AppColors.emerald, AppColors.emeraldBg, Icons.store_rounded);
    }
    if (action.startsWith('category.')) {
      return (AppColors.amberWarn, AppColors.amberBg, Icons.category_rounded);
    }
    if (action.startsWith('order.')) {
      return (AppColors.flame, AppColors.flameSoft, Icons.receipt_long_rounded);
    }
    return (AppColors.emerald, AppColors.emeraldBg, Icons.tune_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _applyFilter();
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.headerBuilder != null) ...[
          widget.headerBuilder!(context, filtered),
          const SizedBox(height: 18),
        ],
        if (widget.showStats) ...[
          _buildStatBadges(widget.logs),
          const SizedBox(height: 16),
        ],
        _buildImmutableBanner(),
        const SizedBox(height: 16),
        _buildFilterBar(isMobile),
        SizedBox(height: widget.compact ? 14 : 16),
        _buildLogList(filtered),
      ],
    );

    if (!widget.compact) return body;
    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 20),
      decoration: adminCardDecoration(radius: 14),
      child: body,
    );
  }

  Widget _buildImmutableBanner() {
    return AdminLeftAccentCard(
      accentColor: AppColors.navyPrimary,
      accentWidth: 3,
      backgroundColor: AppColors.surfaceLow,
      borderColor: AppColors.primaryFixed,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      shadow: false,
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 18,
                color: AppColors.navyPrimary,
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Cơ chế lưu trữ bất biến theo Firestore Security Rules: không thể sửa hoặc xoá bản ghi đã ghi nhận.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          adminPillBadge(
            'Immutable / Append-only',
            fg: AppColors.navyPrimary,
            bg: Colors.white,
            borderColor: AppColors.primaryFixed,
            icon: Icons.lock_outline_rounded,
            fontSize: 11,
          ),
        ],
      ),
    );
  }

  Widget _buildStatBadges(List<AuditLogEntry> allLogs) {
    final stats = [
      (
        label: 'TỔNG NHẬT KÝ',
        count: '${allLogs.length}',
        sub: 'Bản ghi gần nhất',
        icon: Icons.list_alt_rounded,
        color: AppColors.navyPrimary,
        bg: AppColors.surfaceLow,
      ),
      (
        label: 'CAN THIỆP BREAK-GLASS',
        count:
            '${allLogs.where((l) => l.action.startsWith('break_glass.')).length}',
        sub: 'Thao tác khẩn cấp',
        icon: Icons.gavel_rounded,
        color: AppColors.crimson,
        bg: AppColors.crimsonBg,
      ),
      (
        label: 'PHÂN QUYỀN & TÀI KHOẢN',
        count: '${allLogs.where((l) => l.action.startsWith('user.')).length}',
        sub: 'RBAC & Khoá/Mở',
        icon: Icons.manage_accounts_rounded,
        color: AppColors.tertiary,
        bg: AppColors.primaryFixed,
      ),
      (
        label: 'CẤU HÌNH & CHI NHÁNH',
        count:
            '${allLogs.where((l) => l.action.startsWith('settings.') || l.action.startsWith('store.')).length}',
        sub: 'VietQR, Ops & Hubs',
        icon: Icons.settings_suggest_rounded,
        color: AppColors.emerald,
        bg: AppColors.emeraldBg,
      ),
    ];

    return LayoutBuilder(
      builder: (_, constraints) {
        final isNarrow = constraints.maxWidth < 760;
        final itemWidth = isNarrow
            ? (constraints.maxWidth - 12) / 2
            : (constraints.maxWidth - 36) / 4;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in stats)
              AppMetricCard(
                title: item.label,
                value: item.count,
                subtitle: item.sub,
                icon: item.icon,
                color: item.color,
                iconBgColor: item.bg,
                width: itemWidth,
                iconOnRight: true,
              ),
          ],
        );
      },
    );
  }

  Widget _buildFilterBar(bool isMobile) {
    final searchField = TextField(
      decoration: adminInputDecoration(
        hint: 'Tìm theo hành động, ID, lý do, email...',
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        isDense: true,
      ),
      onChanged: (val) => setState(() => _searchQuery = val),
    );

    final sortButton = Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Sắp xếp:',
          style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
        ),
        InkWell(
          onTap: () => setState(() => _sortNewestFirst = !_sortNewestFirst),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _sortNewestFirst
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  size: 16,
                  color: AppColors.navyPrimary,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    _sortNewestFirst ? 'Mới nhất trước' : 'Cũ nhất trước',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isMobile) ...[
          searchField,
          const SizedBox(height: 10),
          sortButton,
        ] else
          Row(
            children: [
              Expanded(child: searchField),
              const SizedBox(width: 14),
              sortButton,
            ],
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (key, label, accent) in _filterOptions)
              AppFilterChip(
                label: label,
                isSelected: _categoryFilter == key,
                selectedColor: accent,
                onTap: () => setState(() => _categoryFilter = key),
              ),
          ],
        ),
      ],
    );

    if (widget.compact) return content;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: adminCardDecoration(radius: 14),
      child: content,
    );
  }

  Widget _buildLogList(List<AuditLogEntry> logs) {
    if (logs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        alignment: Alignment.center,
        decoration: adminCardDecoration(radius: 14),
        child: const Column(
          children: [
            Icon(Icons.inbox_rounded, size: 48, color: AppColors.outline),
            SizedBox(height: 12),
            Text(
              'Không tìm thấy bản ghi nhật ký kiểm toán phù hợp.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (_, constraints) {
        final useTable = !widget.compact && constraints.maxWidth >= 860;
        final child = useTable
            ? Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.canvas,
                      border: Border(bottom: BorderSide(color: AppColors.line)),
                    ),
                    child: const Row(
                      children: [
                        Expanded(flex: 2, child: Text('THỜI GIAN', style: _colStyle)),
                        Expanded(flex: 2, child: Text('HÀNH ĐỘNG', style: _colStyle)),
                        Expanded(flex: 2, child: Text('ĐỐI TƯỢNG', style: _colStyle)),
                        Expanded(flex: 2, child: Text('NGƯỜI THỰC HIỆN', style: _colStyle)),
                        Expanded(flex: 3, child: Text('CHI TIẾT & LÝ DO', style: _colStyle)),
                        SizedBox(
                          width: 90,
                          child: Text(
                            'TRA CỨU',
                            style: _colStyle,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (var i = 0; i < logs.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _AuditLogTableRow(
                      log: logs[i],
                      meta: _metaForAction(logs[i].action),
                      onShowDetails: () => _showDetailDialog(context, logs[i]),
                    ),
                  ],
                ],
              )
            : ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: logs.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, idx) => _AuditLogRowItem(
                  log: logs[idx],
                  meta: _metaForAction(logs[idx].action),
                  onShowDetails: () => _showDetailDialog(context, logs[idx]),
                ),
              );

        if (widget.compact) return child;
        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: adminCardDecoration(radius: 14),
          child: child,
        );
      },
    );
  }

  static const _colStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w800,
    color: AppColors.onSurfaceVariant,
    letterSpacing: 0.4,
  );

  void _showDetailDialog(BuildContext context, AuditLogEntry log) {
    final fields = [
      (label: 'Mã Bản Ghi (ID):', value: log.id, copyable: true),
      (label: 'Hành Động (Action):', value: log.action.toUpperCase(), copyable: false),
      (
        label: 'Đối Tượng (Target):',
        value: '[${log.targetType.toUpperCase()}] ${log.targetId}',
        copyable: false,
      ),
      (
        label: 'Người Thực Hiện:',
        value: '${log.actorEmail ?? log.userId} (UID: ${log.userId})',
        copyable: false,
      ),
      (
        label: 'Thời Điểm (UTC/Local):',
        value: log.createdAt != null ? formatDateTime(log.createdAt!) : 'Vừa xong',
        copyable: false,
      ),
      (label: 'Lý Do Bắt Buộc:', value: log.reason ?? 'Không có', copyable: false),
      (label: 'Chi Tiết Tác Động:', value: log.details ?? 'Không có', copyable: false),
    ];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: adminDialogTitle(
          Icons.verified_user_rounded,
          AppColors.navyPrimary,
          'Chi Tiết Bản Ghi Kiểm Toán',
          iconSize: 22,
        ),
        content: adminDialogBody(
          maxWidth: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < fields.length; i++) ...[
                if (i > 0) const Divider(height: 16),
                _dialogRow(
                  fields[i].label,
                  fields[i].value,
                  copyable: fields[i].copyable,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  Widget _dialogRow(String label, String value, {bool copyable = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            if (copyable)
              IconButton(
                icon: const Icon(Icons.copy_rounded, size: 16),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: 'Sao chép ID',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: value));
                  AppFeedback.showSnackBar(
                    context,
                    'Đã sao chép mã log vào clipboard',
                    duration: const Duration(seconds: 1),
                  );
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _AuditLogTableRow extends StatelessWidget {
  const _AuditLogTableRow({
    required this.log,
    required this.meta,
    required this.onShowDetails,
  });

  final AuditLogEntry log;
  final (Color color, Color bg, IconData icon) meta;
  final VoidCallback onShowDetails;

  @override
  Widget build(BuildContext context) {
    final (badgeColor, badgeBg, icon) = meta;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              log.createdAt != null ? formatDateTime(log.createdAt!) : 'Vừa xong',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: adminPillBadge(
                log.action.toUpperCase(),
                fg: badgeColor,
                bg: badgeBg,
                borderColor: Colors.transparent,
                icon: icon,
                fontSize: 10.5,
                radius: 6,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '[${log.targetType.toUpperCase()}] ${log.targetId}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              log.actorEmail ?? log.userId,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (log.details != null && log.details!.isNotEmpty)
                  Text(
                    log.details!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                if (log.reason != null && log.reason!.isNotEmpty)
                  Text(
                    'Lý do: "${log.reason}"',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontStyle: FontStyle.italic,
                      color: AppColors.outline,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 90,
            child: Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: onShowDetails,
                borderRadius: BorderRadius.circular(6),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Text(
                    'Chi tiết →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditLogRowItem extends StatelessWidget {
  const _AuditLogRowItem({
    required this.log,
    required this.meta,
    required this.onShowDetails,
  });

  final AuditLogEntry log;
  final (Color color, Color bg, IconData icon) meta;
  final VoidCallback onShowDetails;

  @override
  Widget build(BuildContext context) {
    final (badgeColor, badgeBg, icon) = meta;
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 20,
        vertical: 14,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: badgeColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        log.action.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: badgeColor,
                        ),
                      ),
                    ),
                    Text(
                      'Target: [${log.targetType.toUpperCase()}] ${log.targetId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      log.createdAt != null
                          ? formatDateTime(log.createdAt!)
                          : 'Vừa xong',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.outline,
                      ),
                    ),
                  ],
                ),
                if (log.details != null && log.details!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    log.details!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
                if (log.reason != null && log.reason!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Lý do: "${log.reason}"',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Thực hiện: ${log.actorEmail ?? log.userId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.outline,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onShowDetails,
                      borderRadius: BorderRadius.circular(6),
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Text(
                          'Chi tiết →',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyPrimary,
                          ),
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
    );
  }
}
