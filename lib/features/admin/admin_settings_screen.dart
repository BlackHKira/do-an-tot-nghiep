// lib/features/admin/admin_settings_screen.dart
// Màn hình Cấu hình Hệ thống & Nhật ký Audit Log theo đặc tả §6.1:
// - Quyền 6: Quản lý cấu hình hệ thống (settings/store) và xem log/audit log (audit_logs)
// Mọi thao tác cấu hình đều ghi nhận vào audit_logs.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/audit_log_entry.dart';
import '../../models/store_settings.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/order_repository.dart';
import '../orders/order_providers.dart';
import 'admin_audit_logs_screen.dart';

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
      backgroundColor: const Color(0xFFF8FAFC),
      body: ListView(
        padding: EdgeInsets.all(isMobile ? 14 : 24),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cấu hình Hệ thống & Audit Log',
                style: TextStyle(
                  fontSize: isMobile ? 20 : 24,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Quản lý cấu hình cửa hàng, tài khoản thanh toán VietQR và tra cứu bằng chứng nhật ký kiểm toán toàn hệ thống.',
                style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                AppTabButton(
                  title: isMobile
                      ? 'Cấu hình & VietQR'
                      : 'Cấu hình Hệ thống & VietQR',
                  icon: Icons.tune_rounded,
                  isSelected: _activeTab == 0,
                  onTap: () => setState(() => _activeTab = 0),
                ),
                AppTabButton(
                  title: isMobile
                      ? 'Nhật ký Audit Log'
                      : 'Nhật ký Audit Log Toàn hệ thống',
                  icon: Icons.history_edu_rounded,
                  isSelected: _activeTab == 1,
                  onTap: () => setState(() => _activeTab = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_activeTab == 0)
            const _StoreSettingsSection()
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

Widget _sectionHeading(IconData icon, Color iconColor, String title) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: iconColor, size: 22),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: Color(0xFF0F172A),
          ),
        ),
      ),
    ],
  );
}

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
  final _reasonCtrl = TextEditingController();
  bool _isLoaded = false;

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
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(adminSettingsStreamProvider);

    return settingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Lỗi tải cấu hình: $e')),
      data: (s) {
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
          _isLoaded = true;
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
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCmsBanner(context),
              _sectionHeading(Icons.storefront_rounded,
                  const Color(0xFF0F172A), '1. Thông tin Cửa hàng Trực tuyến'),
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
              _sectionHeading(
                Icons.qr_code_2_rounded,
                const Color(0xFF2563EB),
                '2. Cấu hình Cổng thanh toán VietQR (Công khai cho khách quét mã)',
              ),
              const SizedBox(height: 16),
              _responsiveFields(isMobile, [
                (
                  child: _field(_bankBinCtrl, 'Mã BIN ngân hàng (6 số) *',
                      hint: 'VD: 970422 (MB), 970436 (VCB)'),
                  flex: 1,
                ),
                (
                  child: _field(_bankNoCtrl, 'Số tài khoản nhận tiền *',
                      hint: 'Số tài khoản...'),
                  flex: 1,
                ),
                (
                  child: _field(
                      _bankNameCtrl, 'Tên chủ tài khoản (In hoa không dấu) *',
                      hint: 'VD: DHH SHOP CO LTD'),
                  flex: 1,
                ),
              ]),
              const SizedBox(height: 24),
              _field(
                _reasonCtrl,
                'Lý do cập nhật cấu hình (ghi vào audit log) *',
                hint: 'VD: Cập nhật số tài khoản nhận tiền mới...',
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _saveSettings,
                  icon: const Icon(Icons.save_rounded, size: 20),
                  label: const Text('Lưu thay đổi cấu hình',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 20),
              const _DeliveryZonesManagerSection(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCmsBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.post_add_rounded, color: Color(0xFF1D4ED8)),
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
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Đăng tin tuyển dụng nhân viên, ngừng tuyển và biên tập cam kết chất lượng DHHShop.',
                      style:
                          TextStyle(fontSize: 12, color: Color(0xFF3B82F6)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D4ED8),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              elevation: 0,
            ),
            onPressed: () => context.go('/admin/content'),
            child: const Text('Mở Quản lý CMS →',
                style: TextStyle(fontSize: 12.5)),
          ),
        ],
      ),
    );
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
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đã lưu thành công cấu hình hệ thống.',
          backgroundColor: const Color(0xFF10B981),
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

class _DeliveryZonesManagerSection extends ConsumerStatefulWidget {
  const _DeliveryZonesManagerSection();

  @override
  ConsumerState<_DeliveryZonesManagerSection> createState() =>
      _DeliveryZonesManagerSectionState();
}

class _DeliveryZonesManagerSectionState
    extends ConsumerState<_DeliveryZonesManagerSection> {
  final _cityCtrl = TextEditingController(text: 'Hà Nội');
  final _districtCtrl = TextEditingController();
  final _feeCtrl = TextEditingController(text: '25.000');
  String? _editingZoneId;
  bool _isSaving = false;

  @override
  void dispose() {
    _cityCtrl.dispose();
    _districtCtrl.dispose();
    _feeCtrl.dispose();
    super.dispose();
  }

  void _startEdit(DeliveryZone z) {
    setState(() {
      _editingZoneId = z.id;
      _cityCtrl.text = z.city;
      _districtCtrl.text = z.district;
      _feeCtrl.text = formatThousands(z.fee);
    });
  }

  void _resetForm() {
    setState(() {
      _editingZoneId = null;
      _cityCtrl.text = 'Hà Nội';
      _districtCtrl.clear();
      _feeCtrl.text = '25.000';
    });
  }

  Future<void> _saveZone() async {
    final city = _cityCtrl.text.trim();
    final district = _districtCtrl.text.trim();
    final fee = num.tryParse(_feeCtrl.text.trim().replaceAll('.', '')) ?? 0;
    if (city.isEmpty || district.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      final (adminUid, adminEmail) =
          await AdminRepository.readAdminActorFromRef(ref);
      await ref.read(adminRepositoryProvider).saveDeliveryZone(
            zoneId: _editingZoneId,
            city: city,
            district: district,
            fee: fee,
            adminUid: adminUid,
            adminEmail: adminEmail,
          );
      ref.invalidate(deliveryZonesProvider);
      _resetForm();
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đã lưu cấu hình phí vùng giao hàng!',
          backgroundColor: const Color(0xFF10B981),
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteZone(DeliveryZone z) async {
    try {
      final (adminUid, adminEmail) =
          await AdminRepository.readAdminActorFromRef(ref);
      await ref.read(adminRepositoryProvider).deleteDeliveryZone(
            zoneId: z.id,
            label: z.label,
            adminUid: adminUid,
            adminEmail: adminEmail,
          );
      ref.invalidate(deliveryZonesProvider);
      if (_editingZoneId == z.id) _resetForm();
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi xoá vùng giao hàng: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final zonesAsync = ref.watch(adminDeliveryZonesStreamProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 640;

    final cityField = TextField(
      controller: _cityCtrl,
      decoration: const InputDecoration(
        labelText: 'Tỉnh / Thành phố *',
        hintText: 'VD: Hà Nội',
        isDense: true,
        border: OutlineInputBorder(),
      ),
    );
    final districtField = TextField(
      controller: _districtCtrl,
      decoration: const InputDecoration(
        labelText: 'Quận / Huyện *',
        hintText: 'VD: Cầu Giấy',
        isDense: true,
        border: OutlineInputBorder(),
      ),
    );
    final feeField = TextField(
      controller: _feeCtrl,
      keyboardType: TextInputType.number,
      inputFormatters: const [
        ThousandsSeparatorInputFormatter(allowNegative: false),
      ],
      decoration: InputDecoration(
        labelText: isMobile ? 'Phí giao (₫) *' : 'Phí giao (VNĐ) *',
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
    final actionBtns = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_editingZoneId != null) ...[
          TextButton(onPressed: _resetForm, child: const Text('Huỷ')),
          const SizedBox(width: 6),
        ],
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.brand600,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(
                horizontal: 16, vertical: isMobile ? 12 : 14),
          ),
          onPressed: _isSaving ? null : _saveZone,
          icon: Icon(
            _editingZoneId == null ? Icons.add : Icons.save_outlined,
            size: 18,
          ),
          label: Text(_editingZoneId == null ? 'Thêm vùng' : 'Cập nhật'),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(
          Icons.local_shipping_outlined,
          const Color(0xFF16A34A),
          '3. Bảng phí vận chuyển theo Khu vực (delivery_zones)',
        ),
        const SizedBox(height: 6),
        const Text(
          'Cấu hình phí giao hàng theo Tỉnh/Thành phố và Quận/Huyện hiển thị tại màn Đặt hàng (Checkout).',
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    cityField,
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: districtField),
                        const SizedBox(width: 10),
                        Expanded(child: feeField),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Align(alignment: Alignment.centerRight, child: actionBtns),
                  ],
                )
              : Row(
                  children: [
                    Expanded(flex: 2, child: cityField),
                    const SizedBox(width: 12),
                    Expanded(flex: 2, child: districtField),
                    const SizedBox(width: 12),
                    Expanded(flex: 2, child: feeField),
                    const SizedBox(width: 12),
                    actionBtns,
                  ],
                ),
        ),
        const SizedBox(height: 14),
        zonesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Lỗi tải vùng giao hàng: $e'),
          data: (zones) {
            if (zones.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Chưa có vùng giao hàng nào (Checkout sẽ dùng phí chuẩn mặc định).',
                  style: TextStyle(color: AppColors.ink3, fontSize: 13),
                ),
              );
            }
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final z in zones)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(z.label,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600, fontSize: 13)),
                              Text(
                                formatPrice(z.fee),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF16A34A),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(4),
                          icon: const Icon(Icons.edit_outlined,
                              size: 16, color: AppColors.brand600),
                          tooltip: 'Sửa phí vùng này',
                          onPressed: () => _startEdit(z),
                        ),
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(4),
                          icon: const Icon(Icons.close,
                              size: 16, color: Colors.red),
                          tooltip: 'Xoá vùng này',
                          onPressed: () => _deleteZone(z),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
