// lib/features/admin/admin_settings_screen.dart
// Màn hình Cấu hình Hệ thống & Nhật ký Audit Log theo đặc tả §6.1:
// - Quyền 6: Quản lý cấu hình hệ thống (settings/store) và xem log/audit log (audit_logs)
// Mọi thao tác cấu hình đều ghi nhận vào audit_logs.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/audit_log_entry.dart';
import '../../models/store_settings.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/order_repository.dart';
import '../orders/order_providers.dart';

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
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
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
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Tab Switcher
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                _TabButton(
                  title: isMobile ? 'Cấu hình & VietQR' : 'Cấu hình Hệ thống & VietQR',
                  icon: Icons.tune_rounded,
                  isSelected: _activeTab == 0,
                  onTap: () => setState(() => _activeTab = 0),
                ),
                _TabButton(
                  title: isMobile ? 'Nhật ký Audit Log' : 'Nhật ký Audit Log Toàn hệ thống',
                  icon: Icons.history_edu_rounded,
                  isSelected: _activeTab == 1,
                  onTap: () => setState(() => _activeTab = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tab View
          if (_activeTab == 0)
            const _StoreSettingsSection()
          else
            const _AuditLogsSection(),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1))]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PHÂN KHU 1: CẤU HÌNH HỆ THỐNG & VIETQR
// ─────────────────────────────────────────────────────────────────────────────
class _StoreSettingsSection extends ConsumerStatefulWidget {
  const _StoreSettingsSection();

  @override
  ConsumerState<_StoreSettingsSection> createState() => _StoreSettingsSectionState();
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
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(adminSettingsStreamProvider);

    return settingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Lỗi tải cấu hình: $e')),
      data: (s) {
        if (!_isLoaded) {
          _nameCtrl.text = s.name.isNotEmpty ? s.name : 'DHHShop - Điện tử chính hãng';
          _phoneCtrl.text = s.phone.isNotEmpty ? s.phone : '0987654321';
          _addressCtrl.text = s.address.isNotEmpty ? s.address : '123 Đường Cầu Giấy, Hà Nội';
          _hoursCtrl.text = s.openingHours.isNotEmpty ? s.openingHours : '08:00 - 21:30';
          _feeCtrl.text = s.deliveryFeeFlat > 0 ? formatThousands(s.deliveryFeeFlat) : '25.000';
          _bankBinCtrl.text = s.bankBin.isNotEmpty ? s.bankBin : '970422'; // MBBank default
          _bankNoCtrl.text = s.bankAccountNo.isNotEmpty ? s.bankAccountNo : '0987654321';
          _bankNameCtrl.text = s.bankAccountName.isNotEmpty ? s.bankAccountName : 'DHH SHOP CO LTD';
          _isLoaded = true;
        }

        final isMobile = MediaQuery.sizeOf(context).width < 640;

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
              // Banner liên kết sang Quản lý Tuyển dụng & Nội dung
              Container(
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
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.post_add_rounded, color: Color(0xFF1D4ED8)),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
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
                                style: TextStyle(fontSize: 12, color: Color(0xFF3B82F6)),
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
                      child: const Text('Mở Quản lý CMS →', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.storefront_rounded, color: Color(0xFF0F172A), size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '1. Thông tin Cửa hàng Trực tuyến',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0F172A)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (isMobile) ...[
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'Tên thương hiệu *', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Hotline bán hàng / CSKH *', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _addressCtrl,
                  decoration: const InputDecoration(labelText: 'Địa chỉ kho / trụ sở chính *', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _hoursCtrl,
                        decoration: const InputDecoration(labelText: 'Khung giờ phục vụ *', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _feeCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: const [
                          ThousandsSeparatorInputFormatter(allowNegative: false),
                        ],
                        decoration: const InputDecoration(labelText: 'Phí giao chuẩn (₫) *', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(labelText: 'Tên thương hiệu *', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: _phoneCtrl,
                        decoration: const InputDecoration(labelText: 'Hotline bán hàng / CSKH *', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _addressCtrl,
                        decoration: const InputDecoration(labelText: 'Địa chỉ kho / trụ sở chính *', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _hoursCtrl,
                        decoration: const InputDecoration(labelText: 'Khung giờ phục vụ *', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _feeCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: const [
                          ThousandsSeparatorInputFormatter(allowNegative: false),
                        ],
                        decoration: const InputDecoration(labelText: 'Phí giao hàng chuẩn (VNĐ) *', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),

              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.qr_code_2_rounded, color: Color(0xFF2563EB), size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '2. Cấu hình Cổng thanh toán VietQR (Công khai cho khách quét mã)',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0F172A)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (isMobile) ...[
                TextField(
                  controller: _bankBinCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Mã BIN ngân hàng (6 số) *',
                    hintText: 'VD: 970422 (MB), 970436 (VCB)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bankNoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Số tài khoản nhận tiền *',
                    hintText: 'Số tài khoản...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bankNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên chủ tài khoản (In hoa không dấu) *',
                    hintText: 'VD: DHH SHOP CO LTD',
                    border: OutlineInputBorder(),
                  ),
                ),
              ] else
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _bankBinCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Mã BIN ngân hàng (6 số) *',
                          hintText: 'VD: 970422 (MB), 970436 (VCB)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: _bankNoCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Số tài khoản nhận tiền *',
                          hintText: 'Số tài khoản...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: _bankNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Tên chủ tài khoản (In hoa không dấu) *',
                          hintText: 'VD: DHH SHOP CO LTD',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 24),

              TextField(
                controller: _reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Lý do cập nhật cấu hình (ghi vào audit log) *',
                  hintText: 'VD: Cập nhật số tài khoản nhận tiền mới...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _saveSettings(),
                    icon: const Icon(Icons.save_rounded, size: 20),
                    label: const Text('Lưu thay đổi cấu hình', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã lưu thành công cấu hình hệ thống.'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
        _reasonCtrl.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red));
      }
    }
  }
}

class _DeliveryZonesManagerSection extends ConsumerStatefulWidget {
  const _DeliveryZonesManagerSection();

  @override
  ConsumerState<_DeliveryZonesManagerSection> createState() => _DeliveryZonesManagerSectionState();
}

class _DeliveryZonesManagerSectionState extends ConsumerState<_DeliveryZonesManagerSection> {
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã lưu cấu hình phí vùng giao hàng!'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi xoá vùng giao hàng: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final zonesAsync = ref.watch(adminDeliveryZonesStreamProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 640;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.local_shipping_outlined, color: Color(0xFF16A34A), size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                '3. Bảng phí vận chuyển theo Khu vực (delivery_zones)',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0F172A)),
              ),
            ),
          ],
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
                    TextField(
                      controller: _cityCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tỉnh / Thành phố *',
                        hintText: 'VD: Hà Nội',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _districtCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Quận / Huyện *',
                              hintText: 'VD: Cầu Giấy',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _feeCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: const [
                              ThousandsSeparatorInputFormatter(allowNegative: false),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Phí giao (₫) *',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (_editingZoneId != null) ...[
                          TextButton(onPressed: _resetForm, child: const Text('Huỷ')),
                          const SizedBox(width: 6),
                        ],
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brand600,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          onPressed: _isSaving ? null : _saveZone,
                          icon: Icon(_editingZoneId == null ? Icons.add : Icons.save_outlined, size: 18),
                          label: Text(_editingZoneId == null ? 'Thêm vùng' : 'Cập nhật'),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _cityCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Tỉnh / Thành phố *',
                          hintText: 'VD: Hà Nội',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _districtCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Quận / Huyện *',
                          hintText: 'VD: Cầu Giấy',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _feeCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: const [
                          ThousandsSeparatorInputFormatter(allowNegative: false),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Phí giao (VNĐ) *',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (_editingZoneId != null) ...[
                      TextButton(onPressed: _resetForm, child: const Text('Huỷ')),
                      const SizedBox(width: 6),
                    ],
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brand600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                      onPressed: _isSaving ? null : _saveZone,
                      icon: Icon(_editingZoneId == null ? Icons.add : Icons.save_outlined, size: 18),
                      label: Text(_editingZoneId == null ? 'Thêm vùng' : 'Cập nhật'),
                    ),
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
              children: zones.map((z) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            z.label,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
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
                      const SizedBox(width: 8),
                      IconButton(
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(4),
                        icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.brand600),
                        tooltip: 'Sửa phí vùng này',
                        onPressed: () => _startEdit(z),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(4),
                        icon: const Icon(Icons.close, size: 16, color: Colors.red),
                        tooltip: 'Xoá vùng này',
                        onPressed: () => _deleteZone(z),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PHÂN KHU 2: NHẬT KÝ AUDIT LOG TOÀN HỆ THỐNG
// ─────────────────────────────────────────────────────────────────────────────
class _AuditLogsSection extends ConsumerStatefulWidget {
  const _AuditLogsSection();

  @override
  ConsumerState<_AuditLogsSection> createState() => _AuditLogsSectionState();
}

class _AuditLogsSectionState extends ConsumerState<_AuditLogsSection> {
  String _actionFilter = 'all'; // all, user, store, break_glass, settings
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(auditLogsStreamProvider);

    return logsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Lỗi tải nhật ký: $e')),
      data: (logs) {
        final filtered = logs.where((l) {
          final q = _searchQuery.toLowerCase();
          final matchesText = l.action.toLowerCase().contains(q) ||
              l.targetId.toLowerCase().contains(q) ||
              (l.reason?.toLowerCase().contains(q) ?? false) ||
              (l.details?.toLowerCase().contains(q) ?? false) ||
              (l.actorEmail?.toLowerCase().contains(q) ?? false);
          if (!matchesText) return false;

          if (_actionFilter == 'user') return l.action.startsWith('user.');
          if (_actionFilter == 'store') return l.action.startsWith('store.');
          if (_actionFilter == 'break_glass') return l.action.startsWith('break_glass.');
          if (_actionFilter == 'settings') return l.action.startsWith('settings.');
          return true;
        }).toList();

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search & Filter
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Tìm theo hành động, ID, lý do, người thao tác...',
                        prefixIcon: Icon(Icons.search_rounded),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                  ),
                  const SizedBox(width: 14),
                  DropdownButton<String>(
                    value: _actionFilter,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('Tất cả hành động')),
                      DropdownMenuItem(value: 'user', child: Text('Người dùng (User)')),
                      DropdownMenuItem(value: 'store', child: Text('Cửa hàng (Store)')),
                      DropdownMenuItem(value: 'break_glass', child: Text('Can thiệp Break-Glass')),
                      DropdownMenuItem(value: 'settings', child: Text('Cấu hình (Settings)')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _actionFilter = val);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Table
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(
                    child: Text('Chưa có bản ghi nhật ký kiểm toán nào.', style: TextStyle(color: Color(0xFF64748B))),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, idx) {
                    final log = filtered[idx];
                    return _AuditLogRow(log: log);
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AuditLogRow extends StatelessWidget {
  const _AuditLogRow({required this.log});

  final AuditLogEntry log;

  @override
  Widget build(BuildContext context) {
    final isBreakGlass = log.action.startsWith('break_glass.');
    final badgeColor = isBreakGlass
        ? const Color(0xFFDC2626)
        : (log.action.startsWith('user.')
            ? const Color(0xFF4F46E5)
            : (log.action.startsWith('store.') ? const Color(0xFF0284C7) : const Color(0xFF059669)));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: badgeColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isBreakGlass ? Icons.gavel_rounded : Icons.history_rounded,
              color: badgeColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        log.action.toUpperCase(),
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: badgeColor),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Target: [${log.targetType.toUpperCase()}] ${log.targetId}',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    ),
                    const Spacer(),
                    Text(
                      log.createdAt != null
                          ? '${log.createdAt!.hour.toString().padLeft(2, '0')}:${log.createdAt!.minute.toString().padLeft(2, '0')} · ${log.createdAt!.day}/${log.createdAt!.month}/${log.createdAt!.year}'
                          : 'Vừa xong',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
                if (log.details != null && log.details!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(log.details!, style: const TextStyle(fontSize: 13, color: Color(0xFF334155), fontWeight: FontWeight.w500)),
                ],
                if (log.reason != null && log.reason!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text('Lý do: "${log.reason}"', style: const TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic, color: Color(0xFF64748B))),
                ],
                const SizedBox(height: 4),
                Text('Người thực hiện: ${log.actorEmail ?? log.userId}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
