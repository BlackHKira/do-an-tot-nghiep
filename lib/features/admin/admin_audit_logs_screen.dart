// lib/features/admin/admin_audit_logs_screen.dart
// Màn hình Tra cứu & Giám sát Nhật ký Kiểm toán Toàn hệ thống (Audit Logs)
// Phục vụ đặc tả §6.1 (Quyền 6) & §12.6, Checklist GĐ 2.4:
// - Lưu trữ và hiển thị bằng chứng mọi can thiệp ngoại lệ, phân quyền, sửa giá, kho, huỷ đơn
// - Bất biến: Không sửa, không xoá được bởi bất kỳ ai theo Security Rules
// - Bộ lọc nâng cao: theo loại hành động, thời gian, từ khóa tìm kiếm, chi tiết JSON/lý do

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/csv_exporter.dart';
import '../../core/format.dart';
import '../../models/audit_log_entry.dart';
import '../../repositories/admin_repository.dart';

final adminAuditLogsProvider = StreamProvider<List<AuditLogEntry>>((ref) {
  return ref.watch(adminRepositoryProvider).auditLogsStream(limit: 200);
});

class AdminAuditLogsScreen extends ConsumerStatefulWidget {
  const AdminAuditLogsScreen({super.key});

  @override
  ConsumerState<AdminAuditLogsScreen> createState() => _AdminAuditLogsScreenState();
}

class _AdminAuditLogsScreenState extends ConsumerState<AdminAuditLogsScreen> {
  String _categoryFilter = 'all'; // all, break_glass, user, store, settings, inventory
  String _searchQuery = '';
  bool _sortNewestFirst = true;

  @override
  Widget build(BuildContext context) {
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
          child: Text(
            'Lỗi tải nhật ký kiểm toán: $err',
            style: const TextStyle(color: Colors.red),
          ),
        ),
        data: (allLogs) {
          // Lọc theo từ khóa
          var filtered = allLogs.where((log) {
            final q = _searchQuery.toLowerCase().trim();
            if (q.isNotEmpty) {
              final inAction = log.action.toLowerCase().contains(q);
              final inTarget = log.targetId.toLowerCase().contains(q) ||
                  log.targetType.toLowerCase().contains(q);
              final inReason = log.reason?.toLowerCase().contains(q) ?? false;
              final inDetails = log.details?.toLowerCase().contains(q) ?? false;
              final inActor = (log.actorEmail?.toLowerCase().contains(q) ?? false) ||
                  log.userId.toLowerCase().contains(q);

              if (!inAction && !inTarget && !inReason && !inDetails && !inActor) {
                return false;
              }
            }

            // Lọc theo nhóm hành động
            if (_categoryFilter == 'break_glass') {
              return log.action.startsWith('break_glass.');
            }
            if (_categoryFilter == 'user') {
              return log.action.startsWith('user.');
            }
            if (_categoryFilter == 'store') {
              return log.action.startsWith('store.');
            }
            if (_categoryFilter == 'settings') {
              return log.action.startsWith('settings.');
            }
            if (_categoryFilter == 'inventory') {
              return log.action.startsWith('inventory.') ||
                  log.action.startsWith('stock.');
            }
            if (_categoryFilter == 'category') {
              return log.action.startsWith('category.');
            }
            if (_categoryFilter == 'order') {
              return log.action.startsWith('order.');
            }

            return true;
          }).toList();

          if (!_sortNewestFirst) {
            filtered = filtered.reversed.toList();
          }

          // Thống kê nhanh
          final totalCount = allLogs.length;
          final breakGlassCount =
              allLogs.where((l) => l.action.startsWith('break_glass.')).length;
          final userCount =
              allLogs.where((l) => l.action.startsWith('user.')).length;
          final configCount =
              allLogs.where((l) => l.action.startsWith('settings.') || l.action.startsWith('store.')).length;

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // Header
              _buildHeader(context, filtered),
              const SizedBox(height: 20),

              // Thống kê nhanh
              _buildStatBadges(
                total: totalCount,
                breakGlass: breakGlassCount,
                user: userCount,
                config: configCount,
              ),
              const SizedBox(height: 20),

              // Khung tìm kiếm & Bộ lọc
              _buildFilterBar(),
              const SizedBox(height: 20),

              // Danh sách bản ghi log
              _buildLogList(filtered),
            ],
          );
        },
      ),
    );
  }

  Future<void> _exportAuditCsv(List<AuditLogEntry> logs) async {
    final headers = [
      'ID Log',
      'Thời gian',
      'Hành động',
      'Loại đối tượng',
      'ID đối tượng',
      'Người thực hiện',
      'Chi tiết',
      'Lý do',
    ];
    final rows = logs.map((l) {
      return [
        l.id,
        l.createdAt != null ? formatDateTime(l.createdAt!) : '',
        l.action,
        l.targetType,
        l.targetId,
        l.actorEmail ?? l.userId,
        l.details ?? '',
        l.reason ?? '',
      ];
    }).toList();
    final downloaded = await CsvExporter.exportCsv(
      filename: 'dhhshop_audit_logs_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          downloaded
              ? 'Đã xuất file CSV ${logs.length} dòng nhật ký kiểm toán.'
              : 'Đã sao chép bảng CSV Audit Logs vào bộ nhớ tạm.',
        ),
        backgroundColor: const Color(0xFF10B981),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, List<AuditLogEntry> filteredLogs) {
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
                  child: const Icon(
                    Icons.history_edu_rounded,
                    color: Color(0xFF0F172A),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Nhật Ký Kiểm Toán (Audit Logs)',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.5,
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
          onPressed:
              filteredLogs.isEmpty ? null : () => _exportAuditCsv(filteredLogs),
          icon: const Icon(Icons.file_download_outlined, size: 18),
          label: const Text(
            'Xuất CSV Audit Logs',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F172A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildStatBadges({
    required int total,
    required int breakGlass,
    required int user,
    required int config,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 800;
        final itemWidth = isNarrow
            ? (constraints.maxWidth - 12) / 2
            : (constraints.maxWidth - 36) / 4;

        final items = [
          _AuditStatData(
            label: 'Tổng Nhật Ký',
            count: '$total',
            icon: Icons.list_alt_rounded,
            color: const Color(0xFF3B82F6),
            bg: const Color(0xFFEFF6FF),
          ),
          _AuditStatData(
            label: 'Can Thiệp Break-Glass',
            count: '$breakGlass',
            icon: Icons.gavel_rounded,
            color: const Color(0xFFDC2626),
            bg: const Color(0xFFFEF2F2),
          ),
          _AuditStatData(
            label: 'Phân Quyền & Tài Khoản',
            count: '$user',
            icon: Icons.manage_accounts_rounded,
            color: const Color(0xFF7C3AED),
            bg: const Color(0xFFF5F3FF),
          ),
          _AuditStatData(
            label: 'Cấu Hình & Chi Nhánh',
            count: '$config',
            icon: Icons.settings_suggest_rounded,
            color: const Color(0xFF059669),
            bg: const Color(0xFFECFDF5),
          ),
        ];

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items
              .map(
                (item) => SizedBox(
                  width: itemWidth,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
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
                              Text(
                                item.label,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              Text(
                                item.count,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: item.color,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Tìm kiếm
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 260, maxWidth: 400),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Tìm theo hành động, ID, lý do, email...',
                hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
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

          // Lọc nhóm hành động
          DropdownButton<String>(
            value: _categoryFilter,
            underline: const SizedBox(),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('Tất cả nhóm hành động')),
              DropdownMenuItem(
                value: 'break_glass',
                child: Text('🚨 Can thiệp khẩn cấp (Break-Glass)'),
              ),
              DropdownMenuItem(
                value: 'user',
                child: Text('👥 Người dùng & Phân quyền'),
              ),
              DropdownMenuItem(
                value: 'store',
                child: Text('🏬 Quản lý Cửa hàng'),
              ),
              DropdownMenuItem(
                value: 'settings',
                child: Text('⚙️ Cấu hình Hệ thống & VietQR'),
              ),
              DropdownMenuItem(
                value: 'inventory',
                child: Text('📦 Kho hàng & Biến động tồn'),
              ),
              DropdownMenuItem(
                value: 'category',
                child: Text('🗂️ Danh mục Sản phẩm'),
              ),
              DropdownMenuItem(
                value: 'order',
                child: Text('🧾 Hoá đơn VAT & Đơn hàng'),
              ),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _categoryFilter = val);
            },
          ),

          // Sắp xếp
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Sắp xếp: ',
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
                    children: [
                      Icon(
                        _sortNewestFirst
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded,
                        size: 16,
                        color: const Color(0xFF334155),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _sortNewestFirst ? 'Mới nhất trước' : 'Cũ nhất trước',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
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
          border: Border.all(color: const Color(0xFFE2E8F0)),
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
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: logs.length,
        separatorBuilder: (_, index) => const Divider(height: 1),
        itemBuilder: (context, idx) {
          final log = logs[idx];
          return _AuditLogRowItem(
            log: log,
            onShowDetails: () => _showDetailDialog(context, log),
          );
        },
      ),
    );
  }

  /// Dialog hiển thị chi tiết đầy đủ của bản ghi Audit Log
  void _showDetailDialog(BuildContext context, AuditLogEntry log) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.verified_user_rounded,
                color: Color(0xFF4F46E5), size: 22),
            const SizedBox(width: 8),
            const Text(
              'Chi Tiết Bản Ghi Kiểm Toán',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dialogRow('Mã Bản Ghi (ID):', log.id, copyable: true),
              const Divider(height: 16),
              _dialogRow('Hành Động (Action):', log.action.toUpperCase()),
              const Divider(height: 16),
              _dialogRow(
                'Đối Tượng (Target):',
                '[${log.targetType.toUpperCase()}] ${log.targetId}',
              ),
              const Divider(height: 16),
              _dialogRow(
                'Người Thực Hiện:',
                '${log.actorEmail ?? log.userId} (UID: ${log.userId})',
              ),
              const Divider(height: 16),
              _dialogRow(
                'Thời Điểm (UTC/Local):',
                log.createdAt != null
                    ? formatDateTime(log.createdAt!)
                    : 'Vừa xong',
              ),
              const Divider(height: 16),
              _dialogRow('Lý Do Bắt Buộc:', log.reason ?? 'Không có'),
              const Divider(height: 16),
              _dialogRow('Chi Tiết Tác Động:', log.details ?? 'Không có'),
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
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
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
                  color: Color(0xFF0F172A),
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đã sao chép mã log vào clipboard'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _AuditStatData {
  const _AuditStatData({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.bg,
  });

  final String label;
  final String count;
  final IconData icon;
  final Color color;
  final Color bg;
}

class _AuditLogRowItem extends StatelessWidget {
  const _AuditLogRowItem({
    required this.log,
    required this.onShowDetails,
  });

  final AuditLogEntry log;
  final VoidCallback onShowDetails;

  @override
  Widget build(BuildContext context) {
    final isBreakGlass = log.action.startsWith('break_glass.');
    final isUser = log.action.startsWith('user.');
    final isStore = log.action.startsWith('store.');
    final isCategory = log.action.startsWith('category.');
    final isOrder = log.action.startsWith('order.');

    final badgeColor = isBreakGlass
        ? const Color(0xFFDC2626)
        : (isUser
            ? const Color(0xFF7C3AED)
            : (isStore
                ? const Color(0xFF0284C7)
                : (isCategory
                    ? const Color(0xFFD97706)
                    : (isOrder
                        ? const Color(0xFF2563EB)
                        : const Color(0xFF059669)))));

    final icon = isBreakGlass
        ? Icons.gavel_rounded
        : (isUser
            ? Icons.person_rounded
            : (isStore
                ? Icons.store_rounded
                : (isCategory
                    ? Icons.category_rounded
                    : (isOrder ? Icons.receipt_long_rounded : Icons.tune_rounded))));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon badge
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: badgeColor, size: 20),
          ),
          const SizedBox(width: 14),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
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
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Target: [${log.targetType.toUpperCase()}] ${log.targetId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      log.createdAt != null
                          ? formatDateTime(log.createdAt!)
                          : 'Vừa xong',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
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
                      color: Color(0xFF334155),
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
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      'Thực hiện: ${log.actorEmail ?? log.userId}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: onShowDetails,
                      borderRadius: BorderRadius.circular(4),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Text(
                          'Chi tiết →',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF4F46E5),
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
