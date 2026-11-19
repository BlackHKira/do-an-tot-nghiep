// lib/features/admin/admin_system_overview_screen.dart
// Màn hình Tổng Quan Quản Trị Hệ Thống dành riêng cho Kênh Admin (/admin/dashboard).
// Tách biệt hoàn toàn với Tổng Quan Bán Hàng (/seller/dashboard) của Kênh Seller.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/settings_providers.dart';
import '../../core/theme.dart';
import '../../models/audit_log_entry.dart';
import '../../models/chatbot_settings.dart';
import '../../models/order.dart';
import '../../models/store_item.dart';
import '../../models/user_profile.dart';
import '../catalog/catalog_providers.dart';
import '../seller/seller_providers.dart';
import 'admin_audit_logs_screen.dart';
import 'admin_stores_screen.dart';
import 'admin_users_screen.dart';
import 'widgets/admin_ui_helpers.dart';

class AdminSystemOverviewScreen extends ConsumerWidget {
  const AdminSystemOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(allUsersStreamProvider).value ?? const <UserProfile>[];
    final stores = ref.watch(allStoresStreamProvider).value ?? const <StoreItem>[];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final orders = ref.watch(sellerOrdersStreamProvider).value ?? const <Order>[];
    final logs = ref.watch(adminAuditLogsProvider).value ?? const <AuditLogEntry>[];
    final storeSettings = ref.watch(storeSettingsProvider).value;
    final chatbotSettings =
        ref.watch(chatbotSettingsProvider).value ?? ChatbotSettings.defaults();

    final totalUsers = users.length;
    final customerCount = users.where((u) => u.role == UserRole.customer).length;
    final sellerCount = users.where((u) => u.role == UserRole.seller).length;
    final adminCount = users.where((u) => u.role == UserRole.admin).length;
    final lockedUsers = users.where((u) => !u.isActive).length;

    final activeStores = stores.where((s) => s.isActive).length;
    final activeCategories = categories.where((c) => c.isActive).length;

    final pendingVatCount = orders
        .where((o) =>
            o.status != OrderStatus.canceled &&
            o.invoiceInfo?.required == true &&
            !o.invoiceInfo!.issued)
        .length;
    final issuedVatCount = orders
        .where((o) =>
            o.invoiceInfo?.required == true && o.invoiceInfo!.issued)
        .length;

    final hasVietQr = (storeSettings?.bankBin.isNotEmpty ?? false) &&
        (storeSettings?.bankAccountNo.isNotEmpty ?? false);
    final hasSepay = (storeSettings?.sepayApiKey.isNotEmpty ?? false) ||
        const String.fromEnvironment('SEPAY_API_KEY', defaultValue: '')
            .isNotEmpty;
    final hasGemini = chatbotSettings.apiKey.isNotEmpty ||
        const String.fromEnvironment('GEMINI_API_KEY', defaultValue: '')
            .isNotEmpty;

    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(
        padding: EdgeInsets.all(isMobile ? 14 : 24),
        children: [
          AdminPageHeader(
            breadcrumbs: const [
              'HỆ THỐNG QUẢN TRỊ',
              'TỔNG QUAN QUẢN TRỊ ADMIN',
            ],
            title: 'Tổng Quan Quản Trị Hệ Thống',
            subtitle:
                'Giám sát người dùng, phân quyền RBAC, chi nhánh Hub, hoá đơn VAT, cổng VietQR / AI và nhật ký kiểm toán.',
            actions: [
              OutlinedButton.icon(
                onPressed: () {
                  ref.invalidate(allUsersStreamProvider);
                  ref.invalidate(allStoresStreamProvider);
                  ref.invalidate(adminAuditLogsProvider);
                  ref.invalidate(sellerOrdersStreamProvider);
                },
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Làm mới'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.onSurface,
                  side: const BorderSide(color: AppColors.line),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => context.go('/admin/settings'),
                icon: const Icon(Icons.tune_rounded, size: 17),
                label: const Text('Cấu hình Hệ thống'),
                style: adminPrimaryButtonStyle(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final cols = w >= 1040 ? 4 : (w >= 580 ? 2 : 1);
              final cardW = (w - (cols - 1) * 14) / cols;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  SizedBox(
                    width: cardW,
                    child: _AdminKpiCard(
                      icon: Icons.group_outlined,
                      iconColor: AppColors.navyPrimary,
                      iconBg: AppColors.surfaceLow,
                      title: 'NGƯỜI DÙNG & PHÂN QUYỀN',
                      value: '$totalUsers tài khoản',
                      subtitle:
                          '$customerCount Khách • $sellerCount Seller • $adminCount Admin'
                          '${lockedUsers > 0 ? ' ($lockedUsers khóa)' : ''}',
                      onTap: () => context.go('/admin/users'),
                    ),
                  ),
                  SizedBox(
                    width: cardW,
                    child: _AdminKpiCard(
                      icon: Icons.store_mall_directory_outlined,
                      iconColor: AppColors.emerald,
                      iconBg: AppColors.emeraldBg,
                      title: 'CHI NHÁNH HUB & DANH MỤC',
                      value: '$activeStores Hub hoạt động',
                      subtitle:
                          'Tổng ${stores.length} chi nhánh • $activeCategories danh mục đang bật',
                      onTap: () => context.go('/admin/stores'),
                    ),
                  ),
                  SizedBox(
                    width: cardW,
                    child: _AdminKpiCard(
                      icon: Icons.receipt_long_outlined,
                      iconColor: pendingVatCount > 0
                          ? AppColors.flame
                          : AppColors.emerald,
                      iconBg: pendingVatCount > 0
                          ? AppColors.flameSoft
                          : AppColors.emeraldBg,
                      title: 'HOÁ ĐƠN VAT ĐIỆN TỬ',
                      value: '$pendingVatCount chờ xuất',
                      subtitle: 'Đã xuất $issuedVatCount hoá đơn hợp lệ',
                      onTap: () => context.go('/admin/invoices'),
                    ),
                  ),
                  SizedBox(
                    width: cardW,
                    child: _AdminKpiCard(
                      icon: Icons.shield_outlined,
                      iconColor: AppColors.tertiary,
                      iconBg: AppColors.surfaceContainer,
                      title: 'HẠ TẦNG & TÍCH HỢP',
                      value: '${logs.length} Audit Log',
                      subtitle:
                          'VietQR: ${hasVietQr ? "Sẵn sàng" : "Thiếu"} • SePAY: ${hasSepay ? "OK" : "Chưa"} • AI: ${hasGemini && chatbotSettings.enabled ? "Bật" : "Tắt"}',
                      onTap: () => context.go('/admin/settings'),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final logsCard = _buildRecentAuditLogsCard(context, logs);
              final actionsCard = _buildQuickAdminActionsCard(
                context,
                hasVietQr: hasVietQr,
                hasSepay: hasSepay,
                hasGemini: hasGemini && chatbotSettings.enabled,
              );
              if (constraints.maxWidth < 900) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [logsCard, const SizedBox(height: 18), actionsCard],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: logsCard),
                  const SizedBox(width: 18),
                  Expanded(flex: 5, child: actionsCard),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRecentAuditLogsCard(
    BuildContext context,
    List<AuditLogEntry> logs,
  ) {
    final recent = logs.take(6).toList();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: adminCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.history_edu_rounded,
                size: 20,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Nhật Ký Kiểm Toán Gần Nhất (Audit Log)',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/admin/audit-logs'),
                child: const Text('Xem tất cả →'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Chưa có bản ghi Audit Log nào.',
                  style: TextStyle(color: AppColors.outline, fontSize: 13),
                ),
              ),
            )
          else
            for (var i = 0; i < recent.length; i++) ...[
              if (i > 0) const Divider(height: 16, color: AppColors.line),
              _AuditLogRow(entry: recent[i]),
            ],
        ],
      ),
    );
  }

  Widget _buildQuickAdminActionsCard(
    BuildContext context, {
    required bool hasVietQr,
    required bool hasSepay,
    required bool hasGemini,
  }) {
    final shortcuts = <({
      IconData icon,
      Color color,
      String title,
      String subtitle,
      String route,
    })>[
      (
        icon: Icons.manage_accounts_outlined,
        color: AppColors.navyPrimary,
        title: 'Quản lý Người Dùng & Phân Quyền',
        subtitle: 'Nâng/hạ quyền Seller, khoá/mở tài khoản, Hồ sơ 360°',
        route: '/admin/users',
      ),
      (
        icon: Icons.emergency_share_outlined,
        color: AppColors.crimson,
        title: 'Can Thiệp Ngoại Lệ (Break-Glass)',
        subtitle: 'Ghi đè giá/kho/trạng thái đơn khẩn cấp kèm Audit Log',
        route: '/admin/break-glass',
      ),
      (
        icon: Icons.qr_code_2_rounded,
        color: AppColors.emerald,
        title: 'Cấu Hình VietQR, SePAY & Chatbot AI',
        subtitle:
            'VietQR: ${hasVietQr ? "OK" : "Chưa"} • SePAY: ${hasSepay ? "OK" : "Chưa"} • AI: ${hasGemini ? "Bật" : "Tắt"}',
        route: '/admin/settings',
      ),
      (
        icon: Icons.category_outlined,
        color: AppColors.tertiary,
        title: 'Quản Lý Danh Mục & Chi Nhánh Hub',
        subtitle: 'Tổ chức cây danh mục sản phẩm và điểm bán hàng',
        route: '/admin/categories',
      ),
      (
        icon: Icons.article_outlined,
        color: AppColors.flame,
        title: 'Quản Lý Tuyển Dụng & Nội Dung CMS',
        subtitle: 'Biên tập tin tuyển dụng, cam kết và footer cửa hàng',
        route: '/admin/content',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: adminCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.admin_panel_settings_outlined,
                size: 20,
                color: AppColors.navyPrimary,
              ),
              SizedBox(width: 8),
              Text(
                'Điều Hành Quản Trị Nhanh',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < shortcuts.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Material(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.go(shortcuts[i].route),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      Icon(shortcuts[i].icon, size: 20, color: shortcuts[i].color),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shortcuts[i].title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              shortcuts[i].subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.outline,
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
}

class _AdminKpiCard extends StatelessWidget {
  const _AdminKpiCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String value;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: adminCardDecoration(radius: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.outline,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, size: 18, color: iconColor),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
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

class _AuditLogRow extends StatelessWidget {
  const _AuditLogRow({required this.entry});

  final AuditLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final timeStr = entry.createdAt != null
        ? formatDateTime(entry.createdAt!)
        : 'Vừa xong';
    final actor = (entry.actorEmail?.trim().isNotEmpty ?? false)
        ? entry.actorEmail!.trim()
        : entry.userId;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.primaryFixed),
          ),
          child: Text(
            entry.action,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.navyPrimary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.details?.trim().isNotEmpty == true
                    ? entry.details!.trim()
                    : '${entry.targetType}: ${entry.targetId}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$actor • $timeStr',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.outline,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
