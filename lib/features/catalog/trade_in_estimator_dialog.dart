part of 'trade_in_estimator.dart';

class _TradeInEstimatorDialog extends StatefulWidget {
  const _TradeInEstimatorDialog({
    required this.onApply,
    this.existingQuote,
    this.targetProduct,
    this.targetPrice,
  });

  final TradeInQuote? existingQuote;
  final Product? targetProduct;
  final num? targetPrice;
  final ValueChanged<TradeInQuote> onApply;

  @override
  State<_TradeInEstimatorDialog> createState() => _TradeInEstimatorDialogState();
}

class _TradeInEstimatorDialogState extends State<_TradeInEstimatorDialog> {
  int _step = 0; // 0: Chọn máy, 1: Tình trạng & Phụ kiện, 2: Kết quả định giá
  late TradeInCategory _category;
  late TradeInDeviceModel _device;
  late TradeInStorageOption _storage;
  TradeInConditionGrade _condition = TradeInConditionGrade.gradeA;
  bool _hasBox = true;
  bool _hasCharger = true;
  bool _hasWarranty = false;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    final prev = widget.existingQuote;
    if (prev != null) {
      _category = prev.device.category;
      _device = prev.device;
      _storage = prev.selectedStorage;
      _condition = prev.condition;
      _hasBox = prev.hasBox;
      _hasCharger = prev.hasCharger;
      _hasWarranty = prev.hasWarranty;
    } else {
      _category = TradeInCategory.phone;
      _device = TradeInCatalog.byCategory(_category).first;
      _storage = _device.storageOptions.first;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  TradeInQuote get _currentQuote => TradeInCatalog.calculateQuote(
        device: _device,
        storage: _storage,
        condition: _condition,
        hasBox: _hasBox,
        hasCharger: _hasCharger,
        hasWarranty: _hasWarranty,
      );

  void _selectCategory(TradeInCategory cat) {
    final list = TradeInCatalog.byCategory(cat);
    setState(() {
      _category = cat;
      _searchCtrl.clear();
      _searchQuery = '';
      if (list.isNotEmpty) {
        _device = list.first;
        _storage = _device.storageOptions.first;
      }
    });
  }

  void _selectDevice(TradeInDeviceModel model) {
    setState(() {
      _device = model;
      _storage = model.storageOptions.first;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final quote = _currentQuote;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 24,
        vertical: isMobile ? 16 : 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.navyPrimary, AppColors.brand700],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.autorenew_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Định giá Thu Cũ Đổi Mới',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Trợ giá lên đời đến 2.500.000₫ · Kiểm tra & thu máy tại nhà',
                          style: TextStyle(
                            color: Color(0xFFE0E7FF),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // 3-step indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: const BoxDecoration(
                color: AppColors.surfaceLow,
                border: Border(bottom: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  _stepPill(0, '1. Chọn máy cũ'),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, size: 16, color: AppColors.outline),
                  const SizedBox(width: 6),
                  _stepPill(1, '2. Tình trạng'),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, size: 16, color: AppColors.outline),
                  const SizedBox(width: 6),
                  _stepPill(2, '3. Báo giá'),
                ],
              ),
            ),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: switch (_step) {
                  0 => _buildStep1DeviceSelector(),
                  1 => _buildStep2ConditionSelector(),
                  _ => _buildStep3Summary(quote),
                },
              ),
            ),

            // Footer actions
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.line)),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (_step > 0)
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _step--),
                      icon: const Icon(Icons.arrow_back_rounded, size: 17),
                      label: const Text('Quay lại'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navyPrimary,
                        side: const BorderSide(color: AppColors.line2),
                      ),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Dự kiến thu + trợ giá',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          formatPrice(quote.totalCredit),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppColors.flame,
                          ),
                        ),
                      ],
                    ),
                  if (_step < 2)
                    ElevatedButton.icon(
                      onPressed: () => setState(() => _step++),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text(_step == 0 ? 'Đánh giá tình trạng' : 'Xem báo giá ngay'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () {
                        final saved = _currentQuote;
                        final router = GoRouter.maybeOf(context);
                        widget.onApply(saved);
                        AppFeedback.showSnackBar(
                          context,
                          'Đã lưu phiếu Thu Cũ ${saved.quoteCode} (${formatPrice(saved.totalCredit)})! Phiếu sẽ tự động áp dụng khi bạn xem sản phẩm & đặt hàng.',
                          backgroundColor: AppColors.emerald,
                          duration: const Duration(seconds: 4),
                        );
                        Navigator.of(context).pop(saved);
                        if (widget.targetProduct == null) {
                          router?.go(
                            '/category?cat=${saved.device.category.catalogCategoryId}',
                          );
                        }
                      },
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                      label: Text(
                        widget.targetProduct != null
                            ? 'Áp dụng phiếu thu cũ'
                            : 'Lưu phiếu & Chọn máy lên đời',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.flame,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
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

  Widget _stepPill(int index, String label) {
    final active = _step == index;
    final done = _step > index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _step = index),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: active
                ? AppColors.navyPrimary
                : (done ? AppColors.emeraldBg : Colors.white),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active
                  ? AppColors.navyPrimary
                  : (done
                      ? AppColors.emerald.withValues(alpha: 0.35)
                      : AppColors.line),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: active
                  ? Colors.white
                  : (done ? AppColors.emerald : AppColors.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep1DeviceSelector() {
    final normQ = normalizeSearch(_searchQuery).trim();
    final filteredDevices = TradeInCatalog.byCategory(_category).where((d) {
      if (normQ.isEmpty) return true;
      return normalizeSearch(d.name).contains(normQ);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Chọn nhóm thiết bị cũ của bạn',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final cat in TradeInCategory.values)
              ChoiceChip(
                avatar: Icon(
                  cat.icon,
                  size: 16,
                  color: _category == cat ? Colors.white : AppColors.navyPrimary,
                ),
                label: Text(cat.label),
                selected: _category == cat,
                selectedColor: AppColors.navyPrimary,
                backgroundColor: AppColors.surfaceLow,
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _category == cat ? Colors.white : AppColors.onSurface,
                ),
                onSelected: (_) => _selectCategory(cat),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            hintText: 'Tìm nhanh dòng máy (VD: iPhone 14, MacBook, RTX)...',
            hintStyle: const TextStyle(fontSize: 13, color: AppColors.outline),
            prefixIcon: const Icon(Icons.search_rounded, size: 19),
            isDense: true,
            filled: true,
            fillColor: AppColors.surfaceLow,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.surfaceHigh),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Chọn dòng máy cụ thể',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (filteredDevices.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Không tìm thấy dòng máy phù hợp trong nhóm này.',
              style: TextStyle(color: AppColors.outline, fontSize: 13),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in filteredDevices)
                InkWell(
                  onTap: () => _selectDevice(d),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: _device.id == d.id
                          ? AppColors.primaryFixed
                          : AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _device.id == d.id
                            ? AppColors.navyPrimary
                            : AppColors.line,
                        width: _device.id == d.id ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          d.name,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: _device.id == d.id
                                ? AppColors.navyPrimary
                                : AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Thu đến ${formatPrice(d.baseTradeInPrice)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 16),
        const Text(
          'Chọn dung lượng / cấu hình máy cũ',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final opt in _device.storageOptions)
              ChoiceChip(
                label: Text(
                  opt.priceBonus > 0
                      ? '${opt.label} (+${formatPrice(opt.priceBonus)})'
                      : opt.label,
                ),
                selected: _storage.label == opt.label,
                selectedColor: AppColors.flameSoft,
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _storage.label == opt.label
                      ? AppColors.flame
                      : AppColors.onSurface,
                ),
                onSelected: (_) => setState(() => _storage = opt),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep2ConditionSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tình trạng ngoại hình & chức năng hiện tại',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        for (final grade in TradeInConditionGrade.values) ...[
          InkWell(
            onTap: () => setState(() => _condition = grade),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _condition == grade
                    ? AppColors.surfaceLow
                    : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _condition == grade
                      ? AppColors.navyPrimary
                      : AppColors.line,
                  width: _condition == grade ? 1.5 : 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _condition == grade
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20,
                    color: _condition == grade
                        ? AppColors.navyPrimary
                        : AppColors.outline,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                grade.title,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                            CustomerBadge(
                              label: '${(grade.priceMultiplier * 100).round()}% giá thu',
                              bgColor: _condition == grade
                                  ? AppColors.navyPrimary
                                  : AppColors.surfaceLow,
                              fgColor: _condition == grade
                                  ? Colors.white
                                  : AppColors.onSurfaceVariant,
                              fontSize: 10.5,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          grade.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 6),
        const Text(
          'Phụ kiện & bảo hành còn giữ (cộng thêm giá thu)',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.navyPrimary,
          value: _hasBox,
          onChanged: (v) => setState(() => _hasBox = v ?? false),
          title: const Text(
            'Còn hộp chính hãng (+200.000₫)',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.navyPrimary,
          value: _hasCharger,
          onChanged: (v) => setState(() => _hasCharger = v ?? false),
          title: const Text(
            'Còn bộ sạc / cáp zin theo máy (+300.000₫)',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.navyPrimary,
          value: _hasWarranty,
          onChanged: (v) => setState(() => _hasWarranty = v ?? false),
          title: const Text(
            'Còn hạn bảo hành chính hãng ≥ 1 tháng (+500.000₫)',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
      ],
    );
  }

  Widget _buildStep3Summary(TradeInQuote quote) {
    final targetPrice = widget.targetPrice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.emeraldBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.emerald.withValues(alpha: 0.35),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              const Text(
                'TỔNG GIÁ TRỊ THU CŨ & TRỢ GIÁ LÊN ĐỜI',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                formatPrice(quote.totalCredit),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${quote.device.name} (${quote.selectedStorage.label}) · ${quote.condition.shortLabel}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        CustomerCard(
          color: AppColors.surfaceLow,
          borderColor: AppColors.surfaceHigh,
          padding: const EdgeInsets.all(14),
          radius: 12,
          boxShadow: const [],
          child: Column(
            children: [
              CustomerKVRow(
                label: 'Giá thu mua máy cũ dự kiến',
                value: formatPrice(quote.estimatedTradeInValue),
                valueStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
                padding: const EdgeInsets.symmetric(vertical: 4),
              ),
              CustomerKVRow(
                label: 'Trợ giá đặc quyền DHHShop',
                value: '+${formatPrice(quote.subsidyAmount)}',
                valueStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.flame,
                ),
                padding: const EdgeInsets.symmetric(vertical: 4),
              ),
              const Divider(height: 14),
              CustomerKVRow(
                label: 'Tổng trừ trực tiếp khi lên đời',
                value: formatPrice(quote.totalCredit),
                valueStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppColors.emerald,
                ),
                padding: const EdgeInsets.symmetric(vertical: 4),
              ),
              if (targetPrice != null && targetPrice > 0) ...[
                const Divider(height: 14),
                CustomerKVRow(
                  label: 'Giá ${widget.targetProduct?.name ?? 'sản phẩm mới'}',
                  value: formatPrice(targetPrice),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                ),
                CustomerKVRow(
                  label: 'Số tiền dự kiến chỉ cần bù thêm',
                  value: formatPrice(quote.netPayableFor(targetPrice)),
                  valueStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.navyPrimary,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        CustomerBanner(
          bgColor: AppColors.surfaceLow,
          borderColor: AppColors.primaryFixed,
          padding: const EdgeInsets.all(12),
          icon: Icons.verified_user_outlined,
          iconColor: AppColors.navyPrimary,
          child: const Text(
            'Khi đặt mua máy mới, kỹ thuật viên DHHShop sẽ mang máy mới đến tận nhà, kiểm tra máy cũ trong 5 phút và trừ thẳng số tiền thu cũ + trợ giá vào đơn hàng.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.onPrimaryFixed,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
