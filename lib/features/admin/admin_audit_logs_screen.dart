// lib/features/admin/admin_audit_logs_screen.dart
// Màn hình Tra cứu & Giám sát Nhật ký Kiểm toán Toàn hệ thống (Audit Logs)
// Phục vụ đặc tả §6.1 (Quyền 6) & §12.6, Checklist GĐ 2.4:
// - Lưu trữ và hiển thị bằng chứng mọi can thiệp ngoại lệ, phân quyền, sửa giá, kho, huỷ đơn
// - Bất biến: Không sửa, không xoá được bởi bất kỳ ai theo Security Rules

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/csv_exporter.dart';
import '../../core/format.dart';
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
      backgroundColor: const Color(0xFF10B981),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(adminAuditLogsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: logsAsync.when(
        loading: () => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text(
                'Đang tải nhật ký kiểm toán hệ thống...',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: Text('Lỗi tải nhật ký kiểm toán: $err',
              style: const TextStyle(color: Colors.red)),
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
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.history_edu_rounded,
                      color: Color(0xFF0F172A), size: 24),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Nhật Ký Kiểm Toán (Audit Logs)',
                    style: TextStyle(
                      fontSize: isMobile ? 20 : 24,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Ghi nhận bất biến toàn bộ hành vi nhạy cảm: can thiệp dữ liệu ngoại lệ, phân quyền tài khoản, thay đổi kho, danh mục, hoá đơn VAT và cấu hình.',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
            ),
          ],
        ),
        ElevatedButton.icon(
          onPressed: filteredLogs.isEmpty
              ? null
              : () => _exportAuditCsv(context, filteredLogs),
          icon: const Icon(Icons.file_download_outlined, size: 18),
          label: const Text('Xuất CSV Audit Logs',
              style: TextStyle(fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F172A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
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

  static const _filterOptions = <(String, String)>[
    ('all', 'Tất cả nhóm hành động'),
    ('break_glass', '🚨 Can thiệp khẩn cấp (Break-Glass)'),
    ('user', '👥 Người dùng & Phân quyền'),
    ('store', '🏬 Quản lý Cửa hàng'),
    ('settings', '⚙️ Cấu hình Hệ thống & VietQR'),
    ('inventory', '📦 Kho hàng & Biến động tồn'),
    ('category', '🗂️ Danh mục Sản phẩm'),
    ('order', '🧾 Hoá đơn VAT & Đơn hàng'),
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

  @override
  Widget build(BuildContext context) {
    final filtered = _applyFilter();
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.headerBuilder != null) ...[
          widget.headerBuilder!(context, filtered),
          const SizedBox(height: 20),
        ],
        if (widget.showStats) ...[
          _buildStatBadges(widget.logs),
          const SizedBox(height: 20),
        ],
        _buildFilterBar(isMobile),
        SizedBox(height: widget.compact ? 16 : 20),
        _buildLogList(filtered),
      ],
    );

    if (!widget.compact) return body;
    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: body,
    );
  }

  Widget _buildStatBadges(List<AuditLogEntry> allLogs) {
    final stats = [
      (
        label: 'Tổng Nhật Ký',
        count: '${allLogs.length}',
        icon: Icons.list_alt_rounded,
        color: const Color(0xFF3B82F6),
        bg: const Color(0xFFEFF6FF),
      ),
      (
        label: 'Can Thiệp Break-Glass',
        count:
            '${allLogs.where((l) => l.action.startsWith('break_glass.')).length}',
        icon: Icons.gavel_rounded,
        color: const Color(0xFFDC2626),
        bg: const Color(0xFFFEF2F2),
      ),
      (
        label: 'Phân Quyền & Tài Khoản',
        count: '${allLogs.where((l) => l.action.startsWith('user.')).length}',
        icon: Icons.manage_accounts_rounded,
        color: const Color(0xFF7C3AED),
        bg: const Color(0xFFF5F3FF),
      ),
      (
        label: 'Cấu Hình & Chi Nhánh',
        count:
            '${allLogs.where((l) => l.action.startsWith('settings.') || l.action.startsWith('store.')).length}',
        icon: Icons.settings_suggest_rounded,
        color: const Color(0xFF059669),
        bg: const Color(0xFFECFDF5),
      ),
    ];

    return LayoutBuilder(
      builder: (_, constraints) {
        final isNarrow = constraints.maxWidth < 800;
        final itemWidth = isNarrow
            ? (constraints.maxWidth - 12) / 2
            : (constraints.maxWidth - 36) / 4;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in stats)
              SizedBox(
                width: itemWidth,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: item.bg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(item.icon, color: item.color, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.label,
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B))),
                            Text(item.count,
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: item.color)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildFilterBar(bool isMobile) {
    final controls = Wrap(
      spacing: 16,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: isMobile ? 0 : 240,
            maxWidth: isMobile ? double.infinity : 400,
          ),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Tìm theo hành động, ID, lý do, email...',
              hintStyle:
                  const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
            ),
            onChanged: (val) => setState(() => _searchQuery = val),
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isMobile ? double.infinity : 320,
          ),
          child: DropdownButton<String>(
            value: _categoryFilter,
            isExpanded: isMobile,
            underline: const SizedBox(),
            items: [
              for (final opt in _filterOptions)
                DropdownMenuItem(
                  value: opt.$1,
                  child: Text(opt.$2, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _categoryFilter = val);
            },
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Sắp xếp:',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            InkWell(
              onTap: () =>
                  setState(() => _sortNewestFirst = !_sortNewestFirst),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _sortNewestFirst
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      size: 16,
                      color: const Color(0xFF334155),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        _sortNewestFirst ? 'Mới nhất trước' : 'Cũ nhất trước',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );

    if (widget.compact) return controls;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: controls,
    );
  }

  Widget _buildLogList(List<AuditLogEntry> logs) {
    if (logs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(48),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: widget.compact
              ? null
              : Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Column(
          children: [
            Icon(Icons.inbox_rounded, size: 48, color: Color(0xFFCBD5E1)),
            SizedBox(height: 12),
            Text(
              'Không tìm thấy bản ghi nhật ký kiểm toán phù hợp.',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B)),
            ),
          ],
        ),
      );
    }

    final list = ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: logs.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, idx) => _AuditLogRowItem(
        log: logs[idx],
        onShowDetails: () => _showDetailDialog(context, logs[idx]),
      ),
    );

    if (widget.compact) return list;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: list,
    );
  }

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
        insetPadding: adminDialogInsetPadding(ctx),
        title: adminDialogTitle(
          Icons.verified_user_rounded,
          const Color(0xFF4F46E5),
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
                _dialogRow(fields[i].label, fields[i].value,
                    copyable: fields[i].copyable),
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
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B))),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                value,
                style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A)),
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

class _AuditLogRowItem extends StatelessWidget {
  const _AuditLogRowItem({required this.log, required this.onShowDetails});

  final AuditLogEntry log;
  final VoidCallback onShowDetails;

  static const _actionMeta = <(String prefix, Color color, IconData icon)>[
    ('break_glass.', Color(0xFFDC2626), Icons.gavel_rounded),
    ('user.', Color(0xFF7C3AED), Icons.person_rounded),
    ('store.', Color(0xFF0284C7), Icons.store_rounded),
    ('category.', Color(0xFFD97706), Icons.category_rounded),
    ('order.', Color(0xFF2563EB), Icons.receipt_long_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    var badgeColor = const Color(0xFF059669);
    var icon = Icons.tune_rounded;
    for (final m in _actionMeta) {
      if (log.action.startsWith(m.$1)) {
        badgeColor = m.$2;
        icon = m.$3;
        break;
      }
    }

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
              color: badgeColor.withValues(alpha: 0.12),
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
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        log.action.toUpperCase(),
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: badgeColor),
                      ),
                    ),
                    Text(
                      'Target: [${log.targetType.toUpperCase()}] ${log.targetId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A)),
                    ),
                    Text(
                      log.createdAt != null
                          ? formatDateTime(log.createdAt!)
                          : 'Vừa xong',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
                if (log.details != null && log.details!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(log.details!,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF334155))),
                ],
                if (log.reason != null && log.reason!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text('Lý do: "${log.reason}"',
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontStyle: FontStyle.italic,
                          color: Color(0xFF64748B))),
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
                            fontSize: 11.5, color: Color(0xFF94A3B8)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onShowDetails,
                      borderRadius: BorderRadius.circular(4),
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Text(
                          'Chi tiết →',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF4F46E5)),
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
