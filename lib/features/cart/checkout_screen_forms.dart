part of 'checkout_screen.dart';

extension _CheckoutScreenForms on _CheckoutScreenState {
  Widget _buildLeftCheckoutColumn({
    required AsyncValue<List<DeliveryZone>> zonesAsync,
    required OperationsSettings opsSettings,
    required CustomerTier tier,
    required num total,
    required StoreSettings? storeSettings,
  }) {
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final addressesAsync = uid.isNotEmpty
        ? ref.watch(userAddressesProvider(uid))
        : const AsyncValue.data(<SavedAddress>[]);
    final zones = zonesAsync.value ?? const <DeliveryZone>[];

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Card 1: Thông tin giao nhận hàng
          CustomerCard(
            padding: const EdgeInsets.all(20),
            radius: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                addressesAsync.maybeWhen(
                  data: (addresses) => _cardHeader(
                    icon: Icons.location_on_outlined,
                    title: '1. Thông tin giao nhận hàng',
                    wrapTrailing: true,
                    trailing: addresses.isNotEmpty
                        ? TextButton.icon(
                            onPressed: () =>
                                _showAddressSelectionModal(addresses, zones),
                            icon: const Icon(Icons.edit_outlined, size: 15),
                            label: Text(
                              'Sổ địa chỉ lưu sẵn (${addresses.length})',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.navyPrimary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                            ),
                          )
                        : null,
                  ),
                  orElse: () => _cardHeader(
                    icon: Icons.location_on_outlined,
                    title: '1. Thông tin giao nhận hàng',
                  ),
                ),
                const SizedBox(height: 16),
                addressesAsync.maybeWhen(
                  data: (addresses) {
                    if (addresses.isEmpty) return _buildManualAddressInputs();
                    if (_selectedAddress == null &&
                        _addressController.text.isEmpty) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted || _selectedAddress != null) return;
                        _applySavedAddress(addresses.first, zones);
                      });
                    }
                    final displayList = addresses.take(2).toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int i = 0; i < displayList.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          _buildSavedAddressRadioCard(
                            addr: displayList[i],
                            tier: tier,
                            isSelected:
                                (_selectedAddress?.id ?? addresses.first.id) ==
                                    displayList[i].id,
                            onTap: () =>
                                _applySavedAddress(displayList[i], zones),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _showAddressSelectionModal(addresses, zones),
                              icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                              label: const Text('Thay đổi địa chỉ nhận hàng'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.onSurface,
                                side: const BorderSide(color: AppColors.line2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () =>
                                  _showCreateAddressDialog(uid, zones),
                              icon: const Icon(Icons.add_circle_outline_rounded,
                                  size: 17),
                              label: const Text('Thêm địa chỉ mới'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.surfaceLow,
                                foregroundColor: AppColors.navyPrimary,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: const BorderSide(
                                    color: AppColors.primaryFixed,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ],
                    );
                  },
                  orElse: _buildManualAddressInputs,
                ),
                zonesAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (zones) {
                    final activeCity =
                        (_selectedAddress?.city ?? _cityController.text).trim();
                    final activeDistrict =
                        (_selectedAddress?.district ?? _districtController.text)
                            .trim();
                    final matched = DeliveryZone.matchAddress(
                      city: activeCity,
                      district: activeDistrict,
                      zones: zones,
                    );
                    final outsideFee = (storeSettings != null &&
                            storeSettings.deliveryFeeFlat > 0)
                        ? storeSettings.deliveryFeeFlat
                        : 35000;
                    final areaFee = matched?.fee ?? outsideFee;
                    final isFreeArea = areaFee <= 0;
                    final displayCity = activeCity.isNotEmpty
                        ? VnLocations.canonicalProvinceName(activeCity)
                        : (matched?.city ?? 'Tỉnh khác');
                    final distSuffix = activeDistrict.isNotEmpty
                        ? ' ($activeDistrict)'
                        : '';
                    final String bannerText;
                    if (matched != null && isFreeArea) {
                      final scopePrefix =
                          normalizeSearch(matched.district) == 'noi thanh'
                              ? 'Nội thành '
                              : 'Giao nội thành ';
                      bannerText =
                          '$scopePrefix$displayCity$distSuffix — Miễn phí vận chuyển (0₫)';
                    } else if (matched != null) {
                      final normScope = normalizeSearch(matched.district).trim();
                      if (normScope == 'ngoai thanh') {
                        bannerText =
                            'Ngoại thành $displayCity$distSuffix — Phí vận chuyển: ${formatPrice(areaFee)}';
                      } else if (normScope == 'noi thanh') {
                        bannerText =
                            'Nội thành $displayCity$distSuffix — Phí vận chuyển: ${formatPrice(areaFee)}';
                      } else {
                        bannerText =
                            'Khu vực $displayCity$distSuffix — Phí vận chuyển: ${formatPrice(areaFee)}';
                      }
                    } else {
                      bannerText =
                          'Giao hàng liên tỉnh ($displayCity) — Phí vận chuyển ngoại tỉnh: ${formatPrice(outsideFee)}';
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isFreeArea
                              ? AppColors.emeraldBg
                              : AppColors.surfaceLow,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isFreeArea
                                ? AppColors.emerald.withValues(alpha: 0.35)
                                : AppColors.primaryFixed,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isFreeArea
                                  ? Icons.local_shipping_rounded
                                  : Icons.location_on_outlined,
                              size: 18,
                              color: isFreeArea
                                  ? AppColors.emerald
                                  : AppColors.navyPrimary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                bannerText,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: isFreeArea
                                      ? AppColors.emerald
                                      : AppColors.navyPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                Builder(
                  builder: (ctx) {
                    final tradeInQuote = ref.watch(activeTradeInQuoteProvider);
                    if (tradeInQuote == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.emerald.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.autorenew_rounded,
                                  size: 18,
                                  color: AppColors.emerald,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Đính kèm Phiếu Thu Cũ ${tradeInQuote.quoteCode} (${tradeInQuote.device.name})',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.emerald,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(2),
                                  tooltip: 'Gỡ phiếu thu cũ',
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 17,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                  onPressed: () => ref
                                      .read(activeTradeInQuoteProvider.notifier)
                                      .clearQuote(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Dự kiến thu cũ + trợ giá: ${formatPrice(tradeInQuote.totalCredit)} (${tradeInQuote.selectedStorage.label} · ${tradeInQuote.condition.shortLabel}). Kỹ thuật viên sẽ kiểm tra & thu máy tại nhà khi giao đơn hàng này.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurface,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                TextFormField(
                  controller: _noteController,
                  maxLines: 2,
                  maxLength: 250,
                  decoration: _stitchInputDecoration(
                    label: 'Ghi chú cho shipper & bộ phận đóng gói',
                    hint:
                        'Giao trong giờ hành chính, gọi trước 15 phút...',
                    icon: Icons.edit_note_rounded,
                  ),
                ),
                const SizedBox(height: 6),
                const Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 15,
                      color: AppColors.flame,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'DHHShop hỗ trợ đồng kiểm sản phẩm công nghệ cao trước khi thanh toán.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Card 2: Hóa đơn tài chính (VAT điện tử)
          if (opsSettings.enableVatInvoice) ...[
            const SizedBox(height: 16),
            CustomerCard(
              padding: const EdgeInsets.all(20),
              radius: 16,
              borderColor:
                  _requireInvoice ? AppColors.navyPrimary : AppColors.line,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _cardHeader(
                    icon: Icons.receipt_long_outlined,
                    title: '2. Hóa đơn tài chính (VAT điện tử)',
                    trailing: Switch.adaptive(
                      value: _requireInvoice,
                      activeColor: AppColors.navyPrimary,
                      onChanged: (val) => _updateState(() => _requireInvoice = val),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Xuất hóa đơn GTGT (${opsSettings.vatRatePercent.toStringAsFixed(0)}%) dành cho công ty, doanh nghiệp hoặc cá nhân quyết toán.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  if (_requireInvoice) ...[
                    const Divider(height: 24),
                    _vatField(
                      controller: _taxCodeController,
                      label: 'Mã số thuế (MST) *',
                      hint: 'Nhập mã số thuế 10 hoặc 13 số',
                      keyboardType: TextInputType.number,
                      emptyMessage: 'Vui lòng nhập mã số thuế',
                      extraCheck: (v) =>
                          v.length < 10 ? 'Mã số thuế không hợp lệ' : null,
                    ),
                    const SizedBox(height: 12),
                    _vatField(
                      controller: _companyNameController,
                      label: 'Tên công ty / Đơn vị mua hàng *',
                      emptyMessage: 'Vui lòng nhập tên công ty',
                    ),
                    const SizedBox(height: 12),
                    _vatField(
                      controller: _companyAddressController,
                      label: 'Địa chỉ công ty (theo ĐKKD) *',
                      emptyMessage: 'Vui lòng nhập địa chỉ công ty',
                    ),
                    const SizedBox(height: 12),
                    _vatField(
                      controller: _invoiceEmailController,
                      label: 'Email nhận hoá đơn điện tử *',
                      hint: 'ketoan@company.com',
                      keyboardType: TextInputType.emailAddress,
                      emptyMessage: 'Vui lòng nhập email nhận hoá đơn',
                      extraCheck: (v) => !v.contains('@')
                          ? 'Email nhận hoá đơn không hợp lệ'
                          : null,
                    ),
                  ],
                ],
              ),
            ),
          ],

          // Card 3: Phương thức thanh toán
          const SizedBox(height: 16),
          CustomerCard(
            padding: const EdgeInsets.all(20),
            radius: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardHeader(
                  icon: Icons.payment_outlined,
                  title: opsSettings.enableVatInvoice
                      ? '3. Phương thức thanh toán'
                      : '2. Phương thức thanh toán',
                ),
                const SizedBox(height: 16),
                if (opsSettings.allowBankTransfer) ...[
                  _buildPaymentOption(
                    method: PaymentMethod.bankTransfer,
                    title: 'Chuyển khoản VietQR EMVCo',
                    subtitle:
                        'Quét mã QR ngân hàng / Ví điện tử, tự động điền số tiền & đối soát 24/7',
                    icon: Icons.qr_code_scanner_rounded,
                    recommendedBadge: 'KHUYÊN DÙNG',
                  ),
                  if (_selectedPayment == PaymentMethod.bankTransfer) ...[
                    const SizedBox(height: 8),
                    _buildVietQrInlinePreviewCard(
                      total: total,
                      storeSettings: storeSettings,
                    ),
                  ],
                  const SizedBox(height: 10),
                ],
                if (opsSettings.allowCod)
                  _buildPaymentOption(
                    method: PaymentMethod.cod,
                    title: 'Thanh toán tiền mặt khi nhận hàng (COD)',
                    subtitle:
                        'Kiểm tra hàng và thanh toán trực tiếp cho nhân viên giao hàng',
                    icon: Icons.local_shipping_outlined,
                  ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < _kServicePromises.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              _kServicePromises[i].$1,
                              size: 18,
                              color: _kServicePromises[i].$2,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _kServicePromises[i].$3,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Material(
                  type: MaterialType.transparency,
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.navyPrimary,
                    value: _agreeTerms,
                    onChanged: (val) => _updateState(() => _agreeTerms = val ?? true),
                    title: const Text(
                      'Tôi đồng ý với Quy chế hoạt động và Chính sách bảo hành của DHHShop',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildManualAddressInputs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AddressFormFields(
          nameController: _nameController,
          phoneController: _phoneController,
          cityController: _cityController,
          districtController: _districtController,
          addressLineController: _addressController,
          addressLineTitle: 'Địa chỉ nhận hàng chi tiết *',
          addressLineHint: 'Số nhà, ngõ/ngách, tên đường, phường/xã...',
          showIcons: true,
          isDense: false,
          spacing: 14,
          onLocationChanged: () => _updateState(() => _selectedZone = null),
        ),
        const SizedBox(height: 8),
        Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            activeColor: AppColors.navyPrimary,
            value: _saveNewAddressToBook,
            onChanged: (val) =>
                _updateState(() => _saveNewAddressToBook = val ?? false),
            title: const Text(
              'Lưu địa chỉ này vào Sổ địa chỉ để dùng cho các đơn hàng sau',
              style: TextStyle(fontSize: 12.5),
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildPaymentOption({
    required PaymentMethod method,
    required String title,
    required String subtitle,
    required IconData icon,
    String? recommendedBadge,
  }) {
    final isSelected = _selectedPayment == method;
    return InkWell(
      onTap: () => _updateState(() => _selectedPayment = method),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surfaceLow : Colors.white,
          border: Border.all(
            color: isSelected ? AppColors.navyPrimary : AppColors.line,
            width: isSelected ? 1.5 : 1.0,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Radio<PaymentMethod>(
              value: method,
              groupValue: _selectedPayment,
              activeColor: AppColors.navyPrimary,
              onChanged: (val) {
                if (val != null) _updateState(() => _selectedPayment = val);
              },
            ),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.navyPrimary
                    : AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.white : AppColors.navyPrimary,
              ),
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
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: isSelected
                              ? AppColors.navyPrimary
                              : AppColors.onSurface,
                        ),
                      ),
                      if (recommendedBadge != null)
                        CustomerBadge(
                          label: recommendedBadge,
                          bgColor: AppColors.flame,
                          fgColor: Colors.white,
                          fontSize: 10,
                          radius: 6,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
