part of 'admin_settings_screen.dart';

// ═════════════════════════════════════════════════════════════════════════════
// CARD 2: QUY TẮC VẬN HÀNH (SETTINGS/OPERATIONS)
// ═════════════════════════════════════════════════════════════════════════════

class _OperationsSettingsCard extends ConsumerStatefulWidget {
  const _OperationsSettingsCard();

  @override
  ConsumerState<_OperationsSettingsCard> createState() =>
      _OperationsSettingsCardState();
}

class _OperationsSettingsCardState
    extends ConsumerState<_OperationsSettingsCard> {
  final _lowStockCtrl = TextEditingController();
  final _vatRateCtrl = TextEditingController();
  final _autoCancelCtrl = TextEditingController();
  final _maxCartQtyCtrl = TextEditingController();
  bool _allowCod = true;
  bool _allowBankTransfer = true;
  bool _enableVatInvoice = true;
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _lowStockCtrl.dispose();
    _vatRateCtrl.dispose();
    _autoCancelCtrl.dispose();
    _maxCartQtyCtrl.dispose();
    super.dispose();
  }

  void _populate(OperationsSettings s) {
    if (_loaded) return;
    _lowStockCtrl.text = '${s.lowStockThreshold}';
    _vatRateCtrl.text = s.vatRatePercent.toStringAsFixed(0);
    _autoCancelCtrl.text = '${s.autoCancelUnpaidHours}';
    _maxCartQtyCtrl.text = '${s.maxCartQuantityPerItem}';
    _allowCod = s.allowCod;
    _allowBankTransfer = s.allowBankTransfer;
    _enableVatInvoice = s.enableVatInvoice;
    _loaded = true;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final updated = OperationsSettings(
        lowStockThreshold:
            (int.tryParse(_lowStockCtrl.text.trim()) ?? 5).clamp(1, 1000),
        allowCod: _allowCod,
        allowBankTransfer: _allowBankTransfer,
        enableVatInvoice: _enableVatInvoice,
        vatRatePercent:
            (double.tryParse(_vatRateCtrl.text.trim()) ?? 10).clamp(0, 100),
        autoCancelUnpaidHours:
            (int.tryParse(_autoCancelCtrl.text.trim()) ?? 24).clamp(1, 720),
        maxCartQuantityPerItem:
            (int.tryParse(_maxCartQtyCtrl.text.trim()) ?? 10).clamp(1, 999),
      );
      await runAdminActorAction<void>(
        ref: ref,
        context: context,
        successMessage: 'Đã lưu cấu hình quy tắc vận hành (operations).',
        action: (uid, email) =>
            ref.read(adminRepositoryProvider).updateOperationsSettings(
                  settings: updated,
                  adminUid: uid,
                  adminEmail: email,
                  reason: 'Admin cập nhật cấu hình vận hành hệ thống',
                ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final opsAsync = ref.watch(operationsSettingsProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 640;

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: adminCardDecoration(radius: 14),
      child: opsAsync.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(color: AppColors.navyPrimary),
          ),
        ),
        error: (e, _) => Text('Lỗi tải cấu hình vận hành: $e'),
        data: (ops) {
          _populate(ops);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeading(
                Icons.settings_applications_rounded,
                AppColors.flame,
                '3. Quy tắc Vận hành, Thanh toán & Tồn kho (settings/operations)',
              ),
              const SizedBox(height: 14),
              _responsiveFields(isMobile, [
                (
                  child: TextField(
                    controller: _lowStockCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: adminInputDecoration(
                      label: 'Ngưỡng cảnh báo sắp hết kho',
                      suffixText: 'SP',
                      isDense: true,
                    ),
                  ),
                  flex: 1,
                ),
                (
                  child: TextField(
                    controller: _vatRateCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: adminInputDecoration(
                      label: 'Thuế suất GTGT (VAT)',
                      suffixText: '%',
                      isDense: true,
                    ),
                  ),
                  flex: 1,
                ),
                (
                  child: TextField(
                    controller: _autoCancelCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: adminInputDecoration(
                      label: 'Huỷ đơn chưa thanh toán sau',
                      suffixText: 'giờ',
                      isDense: true,
                    ),
                  ),
                  flex: 1,
                ),
                (
                  child: TextField(
                    controller: _maxCartQtyCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: adminInputDecoration(
                      label: 'Số lượng tối đa / SP giỏ hàng',
                      suffixText: 'cái',
                      isDense: true,
                    ),
                  ),
                  flex: 1,
                ),
              ]),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  FilterChip(
                    label: const Text('Cho phép thanh toán COD'),
                    selected: _allowCod,
                    selectedColor: AppColors.primaryFixed,
                    onSelected: (v) => setState(() => _allowCod = v),
                  ),
                  FilterChip(
                    label: const Text('Cho phép Chuyển khoản VietQR'),
                    selected: _allowBankTransfer,
                    selectedColor: AppColors.primaryFixed,
                    onSelected: (v) => setState(() => _allowBankTransfer = v),
                  ),
                  FilterChip(
                    label: const Text('Bật yêu cầu Hoá đơn VAT'),
                    selected: _enableVatInvoice,
                    selectedColor: AppColors.primaryFixed,
                    onSelected: (v) => setState(() => _enableVatInvoice = v),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  style: adminPrimaryButtonStyle(),
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(
                    _saving ? 'Đang lưu...' : 'Lưu quy tắc vận hành',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// CARD 3: VÙNG GIAO HÀNG (DELIVERY ZONES)
// ═════════════════════════════════════════════════════════════════════════════

class _DeliveryZonesCard extends ConsumerStatefulWidget {
  const _DeliveryZonesCard();

  @override
  ConsumerState<_DeliveryZonesCard> createState() => _DeliveryZonesCardState();
}

class _DeliveryZonesCardState extends ConsumerState<_DeliveryZonesCard> {
  final _cityCtrl = TextEditingController(text: 'Hà Nội');
  final _districtCtrl = TextEditingController();
  final _feeCtrl = TextEditingController(text: '0');
  String? _editingZoneId;
  bool _isSaving = false;
  bool _isSeeding = false;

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
      _feeCtrl.text = '0';
    });
  }

  Future<void> _pickCity() async {
    final picked = await showVnProvincePicker(
      context,
      currentValue: _cityCtrl.text,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (_cityCtrl.text != picked) {
        _districtCtrl.clear();
      }
      _cityCtrl.text = picked;
    });
  }

  Future<void> _pickDistrictOrScope() async {
    final city = _cityCtrl.text.trim();
    if (city.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Vui lòng chọn Tỉnh / Thành phố trước',
        isError: true,
      );
      return;
    }
    final picked = await showVnDistrictPicker(
      context,
      province: city,
      currentValue: _districtCtrl.text,
      extraOptions: const [
        (
          value: 'Nội thành',
          label: 'Nội thành (tất cả quận trung tâm)',
          badge: 'Phạm vi',
          positive: true,
        ),
        (
          value: 'Ngoại thành',
          label: 'Ngoại thành (các huyện/thị xã)',
          badge: 'Phạm vi',
          positive: false,
        ),
        (
          value: '',
          label: 'Toàn Tỉnh / Thành phố',
          badge: 'Mặc định',
          positive: false,
        ),
      ],
    );
    if (picked == null || !mounted) return;
    setState(() => _districtCtrl.text = picked);
  }

  Future<void> _seedDefaults() async {
    final confirmed = await AppFeedback.confirmDialog(
      context,
      title: 'Nạp bộ khu vực chuẩn?',
      message:
          'Hệ thống sẽ tự động nạp 14 cấu hình vùng giao hàng chuẩn (Nội thành HN/HCM/Đà Nẵng 0₫, Ngoại thành 15k, Hải Phòng/Cần Thơ 15k-25k, Vùng lân cận 20k) và đặt phí liên tỉnh mặc định 35.000₫.',
      confirmLabel: 'Nạp ngay',
      cancelLabel: 'Huỷ',
    );
    if (!confirmed || !mounted) return;
    setState(() => _isSeeding = true);
    try {
      final (adminUid, adminEmail) =
          await AdminRepository.readAdminActorFromRef(ref);
      await ref.read(adminRepositoryProvider).seedDefaultDeliveryZones(
            adminUid: adminUid,
            adminEmail: adminEmail,
          );
      ref.invalidate(deliveryZonesProvider);
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đã nạp bộ 14 khu vực giao hàng chuẩn thành công!',
          backgroundColor: AppColors.emerald,
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi nạp khu vực: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSeeding = false);
    }
  }

  Future<void> _saveZone() async {
    final city = _cityCtrl.text.trim();
    final district = _districtCtrl.text.trim();
    final fee = num.tryParse(_feeCtrl.text.trim().replaceAll('.', '')) ?? 0;
    if (city.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Vui lòng nhập Tỉnh / Thành phố',
        isError: true,
      );
      return;
    }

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
          backgroundColor: AppColors.emerald,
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
        AppFeedback.showSnackBar(
          context,
          'Lỗi xoá vùng giao hàng: $e',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final zonesAsync = ref.watch(adminDeliveryZonesStreamProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 640;

    final cityField = TextField(
      controller: _cityCtrl,
      readOnly: true,
      onTap: _pickCity,
      decoration: adminInputDecoration(
        label: 'Tỉnh / Thành phố *',
        hint: 'Chọn Tỉnh / TP',
        fillColor: Colors.white,
        isDense: true,
      ).copyWith(
        suffixIcon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 20,
          color: AppColors.navyPrimary,
        ),
      ),
    );
    final districtField = TextField(
      controller: _districtCtrl,
      readOnly: true,
      onTap: _pickDistrictOrScope,
      decoration: adminInputDecoration(
        label: 'Phạm vi / Quận Huyện',
        hint: 'Nội thành / Ngoại thành / Toàn TP',
        fillColor: Colors.white,
        isDense: true,
      ).copyWith(
        suffixIcon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 20,
          color: AppColors.navyPrimary,
        ),
      ),
    );
    final feeField = TextField(
      controller: _feeCtrl,
      keyboardType: TextInputType.number,
      inputFormatters: const [
        ThousandsSeparatorInputFormatter(allowNegative: false),
      ],
      decoration: adminInputDecoration(
        label: isMobile ? 'Phí giao (₫) *' : 'Phí giao (VNĐ) *',
        fillColor: Colors.white,
        isDense: true,
      ).copyWith(
        suffixIcon: Padding(
          padding: const EdgeInsets.only(right: 6),
          child: TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: AppColors.emerald,
            ),
            onPressed: () => setState(() => _feeCtrl.text = '0'),
            child: const Text(
              'Free 0₫',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ),
        ),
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
          style: adminPrimaryButtonStyle(
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: isMobile ? 12 : 14,
            ),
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

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: adminCardDecoration(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _sectionHeading(
                  Icons.local_shipping_outlined,
                  AppColors.emerald,
                  '4. Bảng phí vận chuyển theo Khu vực (delivery_zones)',
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navyPrimary,
                  side: const BorderSide(color: AppColors.primaryFixed),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                onPressed: _isSeeding ? null : _seedDefaults,
                icon: _isSeeding
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_fix_high_rounded, size: 16),
                label: Text(
                  isMobile ? 'Nạp chuẩn' : 'Nạp bộ khu vực chuẩn',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Hỗ trợ phân tầng Nội thành / Ngoại thành / Quận cụ thể / Toàn Tỉnh-TP. Các tỉnh chưa cấu hình sẽ áp dụng phí liên tỉnh mặc định.',
            style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: adminCardDecoration(
              color: AppColors.surfaceLow,
              radius: 12,
              shadow: false,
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
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.navyPrimary),
            ),
            error: (e, _) => Text('Lỗi tải vùng giao hàng: $e'),
            data: (zones) {
              if (zones.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Chưa có vùng giao hàng nào (Checkout sẽ dùng phí chuẩn mặc định).',
                    style: TextStyle(color: AppColors.outline, fontSize: 13),
                  ),
                );
              }
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final z in zones)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: adminCardDecoration(
                        color: AppColors.canvas,
                        radius: 10,
                        shadow: false,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  z.label,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                                Text(
                                  z.fee <= 0
                                      ? 'Miễn phí (0₫)'
                                      : formatPrice(z.fee),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: z.fee <= 0
                                        ? AppColors.emerald
                                        : AppColors.navyPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: AppColors.navyPrimary,
                            ),
                            tooltip: 'Sửa phí vùng này',
                            onPressed: () => _startEdit(z),
                          ),
                          IconButton(
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            icon: const Icon(
                              Icons.close,
                              size: 16,
                              color: AppColors.crimson,
                            ),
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
      ),
    );
  }
}

