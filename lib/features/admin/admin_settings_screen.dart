// lib/features/admin/admin_settings_screen.dart
// Màn hình Cấu hình Hệ thống & Nhật ký Audit Log theo Stitch Screen 20 UC-26.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_config.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/settings_providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/audit_log_entry.dart';
import '../../models/chat_daily_usage.dart';
import '../../models/chatbot_settings.dart';
import '../../models/operations_settings.dart';
import '../../models/store_settings.dart';
import '../../models/voucher_settings.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/order_repository.dart';
import '../account/address_form.dart';
import '../chat/gemini_chat_service.dart';
import '../orders/order_providers.dart';
import 'admin_audit_logs_screen.dart';
import 'widgets/admin_ui_helpers.dart';

part 'admin_settings_screen_tabs.dart';
part 'admin_settings_screen_forms.dart';

final adminSettingsStreamProvider = StreamProvider<StoreSettings>((ref) {
  return ref.watch(adminRepositoryProvider).storeSettingsStream();
});

final adminDeliveryZonesStreamProvider = StreamProvider<List<DeliveryZone>>((ref) {
  return ref.watch(adminRepositoryProvider).deliveryZonesStream();
});

final auditLogsStreamProvider = StreamProvider<List<AuditLogEntry>>((ref) {
  return ref.watch(adminRepositoryProvider).auditLogsStream();
});

class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  ConsumerState<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen> {
  int _activeTab = 0; // 0: Cấu hình hệ thống, 1: Nhật ký Audit Log

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(
        padding: EdgeInsets.all(isMobile ? 14 : 24),
        children: [
          const AdminPageHeader(
            breadcrumbs: [
              'HỆ THỐNG QUẢN TRỊ',
              'PHÂN HỆ ADMIN (UC-26)',
              'CẤU HÌNH & VẬN HÀNH',
            ],
            title: 'Cấu hình Hệ thống & Audit Log',
            subtitle:
                'Quản lý cấu hình cửa hàng, cổng thanh toán VietQR EMVCo, quy tắc vận hành, vùng giao hàng, Chatbot AI, Voucher và nhật ký kiểm toán.',
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                AppTabButton(
                  title: isMobile
                      ? 'Cấu hình & VietQR'
                      : 'Cấu hình Hệ thống & VietQR',
                  icon: Icons.tune_rounded,
                  isSelected: _activeTab == 0,
                  activeIconColor: AppColors.navyPrimary,
                  onTap: () => setState(() => _activeTab = 0),
                ),
                AppTabButton(
                  title: isMobile
                      ? 'Nhật ký Audit Log'
                      : 'Nhật ký Audit Log Toàn hệ thống',
                  icon: Icons.history_edu_rounded,
                  isSelected: _activeTab == 1,
                  activeIconColor: AppColors.navyPrimary,
                  onTap: () => setState(() => _activeTab = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_activeTab == 0)
            const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StoreSettingsSection(),
                SizedBox(height: 18),
                _OperationsSettingsCard(),
                SizedBox(height: 18),
                _DeliveryZonesCard(),
                SizedBox(height: 18),
                _ChatbotSettingsCard(),
                SizedBox(height: 18),
                _VoucherSettingsCard(),
              ],
            )
          else
            ref.watch(auditLogsStreamProvider).when(
                  loading: () => const AppLoadingState(),
                  error: (e, _) => AppErrorState(message: 'Lỗi tải nhật ký: $e'),
                  data: (logs) => AdminAuditLogPanel(logs: logs, compact: true),
                ),
        ],
      ),
    );
  }
}

Widget _responsiveFields(
  bool isMobile,
  List<({Widget child, int flex})> items, {
  double gap = 16,
  double mobileGap = 12,
}) {
  if (isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) SizedBox(height: mobileGap),
          items[i].child,
        ],
      ],
    );
  }
  return Row(
    children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) SizedBox(width: gap),
        Expanded(flex: items[i].flex, child: items[i].child),
      ],
    ],
  );
}

Widget _sectionHeading(
  IconData icon,
  Color iconColor,
  String title, {
  Widget? trailing,
}) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: AppColors.onSurface,
          ),
        ),
      ),
      ?trailing,
    ],
  );
}

// ═════════════════════════════════════════════════════════════════════════════
// CARD 1: THÔNG TIN CỬA HÀNG & VIETQR EMVCO
// ═════════════════════════════════════════════════════════════════════════════

class _StoreSettingsSection extends ConsumerStatefulWidget {
  const _StoreSettingsSection();

  @override
  ConsumerState<_StoreSettingsSection> createState() =>
      _StoreSettingsSectionState();
}

class _StoreSettingsSectionState extends ConsumerState<_StoreSettingsSection> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController();
  final _feeCtrl = TextEditingController();
  final _bankBinCtrl = TextEditingController();
  final _bankNoCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _sepayTokenCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  bool _obscureSepay = true;
  bool _isLoaded = false;
  bool _sepaySecretLoaded = false;

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _phoneCtrl,
      _addressCtrl,
      _hoursCtrl,
      _feeCtrl,
      _bankBinCtrl,
      _bankNoCtrl,
      _bankNameCtrl,
      _sepayTokenCtrl,
      _reasonCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(
    TextEditingController ctrl,
    String label, {
    String? hint,
    TextInputType? keyboardType,
    List<TextInputFormatter>? formatters,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      inputFormatters: formatters,
      decoration: adminInputDecoration(
        label: label,
        hint: hint,
        isDense: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(adminSettingsStreamProvider);
    final secretsAsync = ref.watch(integrationsSecretsProvider);

    return settingsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(color: AppColors.navyPrimary),
        ),
      ),
      error: (e, _) => Center(child: Text('Lỗi tải cấu hình: $e')),
      data: (s) {
        final secretSepay = secretsAsync.value?.sepayApiKey ?? '';
        if (!_isLoaded) {
          _nameCtrl.text =
              s.name.isNotEmpty ? s.name : 'DHHShop - Điện tử chính hãng';
          _phoneCtrl.text = s.phone.isNotEmpty ? s.phone : '0987654321';
          _addressCtrl.text =
              s.address.isNotEmpty ? s.address : '123 Đường Cầu Giấy, Hà Nội';
          _hoursCtrl.text =
              s.openingHours.isNotEmpty ? s.openingHours : '08:00 - 21:30';
          _feeCtrl.text =
              s.deliveryFeeFlat > 0 ? formatThousands(s.deliveryFeeFlat) : '25.000';
          _bankBinCtrl.text = s.bankBin.isNotEmpty ? s.bankBin : '970422';
          _bankNoCtrl.text =
              s.bankAccountNo.isNotEmpty ? s.bankAccountNo : '0987654321';
          _bankNameCtrl.text =
              s.bankAccountName.isNotEmpty ? s.bankAccountName : 'DHH SHOP CO LTD';
          _sepayTokenCtrl.text = secretSepay.isNotEmpty ? secretSepay : s.sepayApiKey;
          if (secretSepay.isNotEmpty) _sepaySecretLoaded = true;
          _isLoaded = true;
        } else if (!_sepaySecretLoaded && secretSepay.isNotEmpty) {
          _sepayTokenCtrl.text = secretSepay;
          _sepaySecretLoaded = true;
        }

        final isMobile = MediaQuery.sizeOf(context).width < 640;

        final nameField = _field(_nameCtrl, 'Tên thương hiệu *');
        final phoneField = _field(_phoneCtrl, 'Hotline bán hàng / CSKH *');
        final addressField =
            _field(_addressCtrl, 'Địa chỉ kho / trụ sở chính *');
        final hoursField = _field(_hoursCtrl, 'Khung giờ phục vụ *');
        final feeField = _field(
          _feeCtrl,
          isMobile ? 'Phí giao chuẩn (₫) *' : 'Phí giao hàng chuẩn (VNĐ) *',
          keyboardType: TextInputType.number,
          formatters: const [
            ThousandsSeparatorInputFormatter(allowNegative: false),
          ],
        );

        return Container(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          decoration: adminCardDecoration(radius: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCmsBanner(context),
              _sectionHeading(
                Icons.storefront_rounded,
                AppColors.navyPrimary,
                '1. Thông tin Cửa hàng Trực tuyến',
              ),
              const SizedBox(height: 16),
              _responsiveFields(isMobile, [
                (child: nameField, flex: 1),
                (child: phoneField, flex: 1),
              ]),
              SizedBox(height: isMobile ? 12 : 14),
              if (isMobile) ...[
                addressField,
                const SizedBox(height: 12),
                hoursField,
                const SizedBox(height: 12),
                feeField,
              ] else
                _responsiveFields(false, [
                  (child: addressField, flex: 3),
                  (child: hoursField, flex: 2),
                  (child: feeField, flex: 2),
                ]),
              const SizedBox(height: 24),
              const Divider(height: 1),
              const SizedBox(height: 20),
              _sectionHeading(
                Icons.qr_code_2_rounded,
                AppColors.navyPrimary,
                '2. Cấu hình Cổng thanh toán VietQR EMVCo',
                trailing: adminPillBadge(
                  s.hasBankAccount ? 'EMVCo Ready' : 'Chưa đủ thông tin',
                  fg: s.hasBankAccount ? AppColors.emerald : AppColors.amberWarn,
                  bg: s.hasBankAccount ? AppColors.emeraldBg : AppColors.amberBg,
                  borderColor: Colors.transparent,
                  icon: s.hasBankAccount
                      ? Icons.verified_outlined
                      : Icons.warning_amber_rounded,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 16),
              _responsiveFields(isMobile, [
                (
                  child: _field(
                    _bankBinCtrl,
                    'Mã BIN ngân hàng (6 số) *',
                    hint: 'VD: 970422 (MB), 970436 (VCB)',
                  ),
                  flex: 1,
                ),
                (
                  child: _field(
                    _bankNoCtrl,
                    'Số tài khoản nhận tiền *',
                    hint: 'Số tài khoản...',
                  ),
                  flex: 1,
                ),
                (
                  child: _field(
                    _bankNameCtrl,
                    'Tên chủ tài khoản (In hoa không dấu) *',
                    hint: 'VD: DHH SHOP CO LTD',
                  ),
                  flex: 1,
                ),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: _sepayTokenCtrl,
                obscureText: _obscureSepay,
                decoration: adminInputDecoration(
                  label: 'SePAY API Token (Tự động xác nhận thanh toán chuyển khoản)',
                  hint: 'sepay_token_... hoặc dán token từ SePAY',
                  isDense: true,
                ).copyWith(
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureSepay
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                      color: AppColors.outline,
                    ),
                    onPressed: () =>
                        setState(() => _obscureSepay = !_obscureSepay),
                  ),
                  helperText:
                      'Được truyền tự động từ GitHub Secrets (SEPAY_API_KEY) hoặc dán trực tiếp tại đây để test.',
                ),
              ),
              const SizedBox(height: 18),
              _field(
                _reasonCtrl,
                'Lý do cập nhật cấu hình (ghi vào audit log) *',
                hint: 'VD: Cập nhật số tài khoản nhận tiền mới...',
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  style: adminPrimaryButtonStyle(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                  ),
                  onPressed: _saveSettings,
                  icon: const Icon(Icons.save_rounded, size: 19),
                  label: const Text(
                    'Lưu thay đổi cấu hình',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCmsBanner(BuildContext context) {
    return AdminLeftAccentCard(
      accentColor: AppColors.navyPrimary,
      accentWidth: 3,
      backgroundColor: AppColors.surfaceLow,
      borderColor: AppColors.primaryFixed,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      shadow: false,
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.post_add_rounded, color: AppColors.navyPrimary),
              SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quản lý Tuyển dụng & Nội dung Giới thiệu (CMS)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Đăng tin tuyển dụng nhân viên, ngừng tuyển và biên tập cam kết chất lượng DHHShop.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          ElevatedButton(
            style: adminPrimaryButtonStyle(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            ),
            onPressed: () {
              try {
                context.go('/admin/content');
              } catch (_) {}
            },
            child: const Text(
              'Mở Quản lý CMS →',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ).withBottomMargin(20);
  }

  Future<void> _saveSettings() async {
    final fee = num.tryParse(_feeCtrl.text.trim().replaceAll('.', '')) ?? 25000;
    try {
      final (adminUid, adminEmail) =
          await AdminRepository.readAdminActorFromRef(ref);
      await ref.read(adminRepositoryProvider).updateStoreSettings(
            name: _nameCtrl.text,
            phone: _phoneCtrl.text,
            address: _addressCtrl.text,
            openingHours: _hoursCtrl.text,
            deliveryFeeFlat: fee,
            bankBin: _bankBinCtrl.text,
            bankAccountNo: _bankNoCtrl.text,
            bankAccountName: _bankNameCtrl.text,
            adminUid: adminUid,
            adminEmail: adminEmail,
            reason: _reasonCtrl.text.trim(),
          );
      await ref.read(adminRepositoryProvider).updateIntegrationSecrets(
            sepayApiKey: _sepayTokenCtrl.text.trim(),
            adminUid: adminUid,
            adminEmail: adminEmail,
            reason: _reasonCtrl.text.trim(),
          );
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đã lưu thành công cấu hình hệ thống.',
          backgroundColor: AppColors.emerald,
        );
        _reasonCtrl.clear();
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi: $e', isError: true);
      }
    }
  }
}

extension on Widget {
  Widget withBottomMargin(double margin) =>
      Padding(padding: EdgeInsets.only(bottom: margin), child: this);
}


// ═════════════════════════════════════════════════════════════════════════════
// CARD 5: CHIẾN DỊCH VOUCHER (SETTINGS/VOUCHERS)
// ═════════════════════════════════════════════════════════════════════════════

class _VoucherSettingsCard extends ConsumerStatefulWidget {
  const _VoucherSettingsCard();

  @override
  ConsumerState<_VoucherSettingsCard> createState() =>
      _VoucherSettingsCardState();
}

class _VoucherSettingsCardState extends ConsumerState<_VoucherSettingsCard> {
  bool _enabled = true;
  String? _defaultCode;
  List<VoucherItemConfig> _items = [];
  bool _loaded = false;
  bool _saving = false;

  void _populate(VoucherSettings s) {
    if (_loaded) return;
    _enabled = s.enabled;
    _defaultCode = s.defaultVoucherCode;
    _items = List<VoucherItemConfig>.from(s.items);
    _loaded = true;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final updated = VoucherSettings(
        enabled: _enabled,
        defaultVoucherCode: _defaultCode,
        items: _items,
      );
      await runAdminActorAction<void>(
        ref: ref,
        context: context,
        successMessage: 'Đã lưu cấu hình Voucher (${_items.length} mã).',
        action: (uid, email) =>
            ref.read(adminRepositoryProvider).updateVoucherSettings(
                  settings: updated,
                  adminUid: uid,
                  adminEmail: email,
                  reason: 'Admin cập nhật danh sách Voucher khuyến mãi',
                ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openVoucherDialog({VoucherItemConfig? existing, int? index}) {
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final badgeCtrl = TextEditingController(text: existing?.badge ?? 'Ưu đãi');
    final discountCtrl = TextEditingController(
      text: existing != null ? '${existing.discountAmount.round()}' : '100000',
    );
    final minOrderCtrl = TextEditingController(
      text: existing != null ? '${existing.minOrderAmount.round()}' : '0',
    );
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: adminDialogTitle(
          Icons.confirmation_number_outlined,
          AppColors.flame,
          existing == null ? 'Thêm mã Voucher' : 'Sửa mã ${existing.code}',
        ),
        content: adminDialogBody(
          maxWidth: 440,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: codeCtrl,
                  decoration: adminInputDecoration(
                    label: 'Mã Voucher *',
                    hint: 'VD: DHHFLASH2026',
                    isDense: true,
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Nhập mã voucher'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: titleCtrl,
                  decoration: adminInputDecoration(
                    label: 'Tiêu đề hiển thị *',
                    hint: 'VD: Giảm 100.000₫',
                    isDense: true,
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Nhập tiêu đề'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: subCtrl,
                  decoration: adminInputDecoration(
                    label: 'Mô tả điều kiện',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: discountCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: adminInputDecoration(
                          label: 'Mức giảm (₫)',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: minOrderCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: adminInputDecoration(
                          label: 'Đơn tối thiểu (₫)',
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: badgeCtrl,
                  decoration: adminInputDecoration(
                    label: 'Nhãn Badge',
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: adminPrimaryButtonStyle(),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final item = VoucherItemConfig(
                code: codeCtrl.text.trim().toUpperCase(),
                title: titleCtrl.text.trim(),
                subtitle: subCtrl.text.trim(),
                badge: badgeCtrl.text.trim(),
                discountAmount: num.tryParse(discountCtrl.text.trim()) ?? 0,
                minOrderAmount: num.tryParse(minOrderCtrl.text.trim()) ?? 0,
                enabled: existing?.enabled ?? true,
              );
              setState(() {
                if (index != null) {
                  _items[index] = item;
                } else {
                  _items.add(item);
                }
              });
              Navigator.pop(ctx);
              _save();
            },
            child: const Text('Lưu Voucher'),
          ),
        ],
      ),
    ).whenComplete(() {
      for (final c in [
        codeCtrl,
        titleCtrl,
        subCtrl,
        badgeCtrl,
        discountCtrl,
        minOrderCtrl,
      ]) {
        c.dispose();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final voucherAsync = ref.watch(voucherSettingsProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 640;

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: adminCardDecoration(radius: 14),
      child: voucherAsync.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(color: AppColors.navyPrimary),
          ),
        ),
        error: (e, _) => Text('Lỗi tải Voucher: $e'),
        data: (vouchers) {
          _populate(vouchers);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeading(
                Icons.confirmation_number_outlined,
                AppColors.flame,
                '6. Chiến dịch Voucher & Mã giảm giá (settings/vouchers)',
                trailing: Switch(
                  value: _enabled,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.navyPrimary,
                  onChanged: (v) => setState(() => _enabled = v),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _openVoucherDialog(),
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('Thêm mã Voucher'),
                    style: adminOutlinedButtonStyle(
                      foregroundColor: AppColors.navyPrimary,
                      backgroundColor: AppColors.surfaceLow,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: adminPrimaryButtonStyle(),
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(
                      _saving ? 'Đang lưu...' : 'Lưu danh sách Voucher',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Container(
                      width: isMobile ? double.infinity : 280,
                      padding: const EdgeInsets.all(12),
                      decoration: adminCardDecoration(
                        color: AppColors.surfaceLow,
                        radius: 12,
                        shadow: false,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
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
                                  _items[i].code,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Switch(
                                value: _items[i].enabled,
                                activeThumbColor: Colors.white,
                                activeTrackColor: AppColors.emerald,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                onChanged: (val) => setState(
                                  () => _items[i] =
                                      _items[i].copyWith(enabled: val),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _items[i].title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: AppColors.flame,
                            ),
                          ),
                          if (_items[i].subtitle.isNotEmpty)
                            Text(
                              _items[i].subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => setState(() {
                                  _defaultCode = _defaultCode == _items[i].code
                                      ? null
                                      : _items[i].code;
                                }),
                                child: adminPillBadge(
                                  _defaultCode == _items[i].code
                                      ? '★ Mặc định'
                                      : 'Đặt mặc định',
                                  fg: _defaultCode == _items[i].code
                                      ? AppColors.navyPrimary
                                      : AppColors.outline,
                                  bg: _defaultCode == _items[i].code
                                      ? AppColors.primaryFixed
                                      : Colors.white,
                                  fontSize: 10.5,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton(
                                    onPressed: () => _openVoucherDialog(
                                      existing: _items[i],
                                      index: i,
                                    ),
                                    child: const Text(
                                      'Sửa',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        setState(() => _items.removeAt(i)),
                                    child: const Text(
                                      'Xoá',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.crimson,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
