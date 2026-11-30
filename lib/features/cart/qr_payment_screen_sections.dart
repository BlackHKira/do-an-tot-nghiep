part of 'qr_payment_screen.dart';

extension _QrPaymentScreenSections on _QrPaymentScreenState {
  Widget _buildCountdownBanner(Order order, bool isExpired) {
    final isUrgent = isExpired || _remainingSeconds <= 120;
    final bgColor = isUrgent ? AppColors.crimsonBg : AppColors.flameSoft;
    final accentColor = isUrgent ? AppColors.crimson : AppColors.flame;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accentColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isExpired ? Icons.timer_off_outlined : Icons.timer_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isExpired
                          ? 'MÃ QR THANH TOÁN ĐÃ HẾT HẠN'
                          : 'THỜI GIAN GIỮ MÃ QR',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isExpired
                          ? 'Đơn hàng ${order.shortCode} chưa được thanh toán. Vui lòng gia hạn thêm 15 phút hoặc huỷ đơn hàng.'
                          : 'Đơn hàng ${order.shortCode} tự động huỷ nếu quá hạn',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isUrgent
                            ? AppColors.onCrimsonBg
                            : AppColors.onFlameSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isExpired)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _resetTimer,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Gia hạn thêm 15 phút'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                if (order.canCustomerCancel && order.awaitingTransfer)
                  OutlinedButton.icon(
                    onPressed:
                        _isCanceling ? null : () => _showCancelDialog(order),
                    icon: const Icon(Icons.cancel_outlined, size: 17),
                    label: const Text('Huỷ đơn hàng'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.crimson,
                      side: const BorderSide(color: AppColors.crimson),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
              ],
            )
          else
            Text(
              _formattedCountdown,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: accentColor,
                letterSpacing: 0.5,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUnderpaidBanner(Order order, SepayPaymentCheckResult result) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.amberBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.amberWarn.withValues(alpha: 0.55),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.amberWarn,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'PHÁT HIỆN THANH TOÁN THIẾU — CẦN CHUYỂN BÙ ${formatPrice(result.remainingAmount)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppColors.warnDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              Text(
                'Tổng đơn: ${formatPrice(result.expectedTotal)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              Text(
                'Đã nhận qua SePay: ${formatPrice(result.totalReceived)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.emerald,
                ),
              ),
              Text(
                'Còn thiếu: ${formatPrice(result.remainingAmount)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: AppColors.crimson,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Mã QR bên dưới đã tự động đổi sang đúng số tiền còn thiếu (${formatPrice(result.remainingAmount)}). Vui lòng quét chuyển bù với giữ nguyên nội dung ${order.shortCode} để hệ thống tự động cộng dồn và hoàn tất đơn.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.warnDark,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrCard({
    required String qrUrl,
    required num total,
    required String shortCode,
    required bool isExpired,
    required bool isMobile,
    bool isUnderpaid = false,
  }) {
    final qrWidth = isMobile ? 240.0 : 280.0;
    final qrHeight = isMobile ? 290.0 : 330.0;

    return CustomerCard(
      padding: const EdgeInsets.all(22),
      radius: 16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'NAPAS 247',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                    Text(
                      '  |  ',
                      style: TextStyle(color: AppColors.line2),
                    ),
                    Text(
                      'VietQR',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.flame,
                      ),
                    ),
                  ],
                ),
                const CustomerBadge(
                  label: 'EMVCO STANDARD',
                  bgColor: AppColors.surfaceLow,
                  fgColor: AppColors.onSurfaceVariant,
                  fontSize: 10.5,
                  radius: 6,
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.surfaceHigh, width: 1.5),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    qrUrl,
                    width: qrWidth,
                    height: qrHeight,
                    fit: BoxFit.contain,
                    loadingBuilder: (_, child, progress) => progress == null
                        ? child
                        : SizedBox(
                            width: qrWidth,
                            height: qrHeight,
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                    errorBuilder: (_, __, ___) => Container(
                      width: qrWidth,
                      height: qrHeight,
                      alignment: Alignment.center,
                      color: AppColors.surfaceLow,
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.qr_code_2_rounded,
                            size: 64,
                            color: AppColors.navyPrimary,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Không tải được ảnh QR VietQR',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (isExpired)
                  Container(
                    width: qrWidth,
                    height: qrHeight,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.timer_off_outlined,
                          size: 48,
                          color: AppColors.crimson,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Mã QR đã hết hạn',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.crimson,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            'Vui lòng bấm bên dưới để gia hạn mã thanh toán mới',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _resetTimer,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Gia hạn thêm 15 phút'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.navyPrimary,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isUnderpaid
                ? 'Số tiền cần chuyển bù: ${formatPrice(total)}'
                : 'Số tiền: ${formatPrice(total)}',
            style: const TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w900,
              color: AppColors.flame,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Hỗ trợ hơn 40 ngân hàng & Ví điện tử (Napas 247)',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton.icon(
              onPressed: () => _handleDownloadQr(qrUrl, shortCode),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Lưu / Tải ảnh mã QR về máy'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navyPrimary,
                side: const BorderSide(color: AppColors.primaryFixed),
                backgroundColor: AppColors.surfaceLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(
    BuildContext context, {
    required Order order,
    required String bankBin,
    required String bankAccountNo,
    required String bankAccountName,
    required num amountToTransfer,
    required bool isUnderpaid,
    required String sepayToken,
  }) {
    final rows = [
      (
        label: 'Ngân hàng thụ hưởng',
        value: 'Mã BIN: $bankBin (Napas 24/7)',
        raw: bankBin,
        color: null as Color?,
      ),
      (
        label: 'Số tài khoản',
        value: bankAccountNo,
        raw: bankAccountNo,
        color: AppColors.navyPrimary,
      ),
      (
        label: 'Tên chủ tài khoản',
        value: bankAccountName,
        raw: bankAccountName,
        color: null,
      ),
      (
        label: isUnderpaid ? 'Số tiền còn thiếu cần chuyển bù' : 'Số tiền cần chuyển',
        value: formatPrice(amountToTransfer),
        raw: amountToTransfer.round().toString(),
        color: isUnderpaid ? AppColors.crimson : AppColors.flame,
      ),
    ];

    return StitchAccentCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.qr_code_2_rounded,
                    size: 22,
                    color: AppColors.flame,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Cổng VietQR EMVCo',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              CustomerBadge(
                label: 'Đơn hàng: ${order.shortCode}',
                bgColor: AppColors.primaryFixed,
                fgColor: AppColors.navyPrimary,
                fontSize: 11.5,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Chạm vào từng dòng thông tin bên dưới để sao chép nhanh nếu chuyển khoản thủ công:',
            style: TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant),
          ),
          const Divider(height: 24),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildCopyRow(
              context,
              label: rows[i].label,
              value: rows[i].value,
              rawToCopy: rows[i].raw,
              valueColor: rows[i].color,
            ),
          ],
          const SizedBox(height: 14),
          // Highlighted peach transfer code box
          InkWell(
            onTap: () => _copyToClipboard(
              context,
              order.shortCode,
              'Nội dung chuyển khoản',
            ),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.flameSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.flame.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'NỘI DUNG CHUYỂN KHOẢN (BẮT BUỘC)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: AppColors.flame,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          order.shortCode,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.onFlameSoft,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Vui lòng điền chính xác nội dung này để hệ thống tự động đối soát',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.flame,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.copy_rounded,
                          size: 16,
                          color: AppColors.flame,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Sao chép',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.flame,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 26),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isManualVerifying
                  ? null
                  : () => _verifyPaymentNow(order, sepayToken, bankAccountNo),
              icon: _isManualVerifying
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline, size: 20),
              label: Text(
                _isManualVerifying
                    ? 'Đang đối soát giao dịch SePay...'
                    : (isUnderpaid
                        ? 'Tôi đã chuyển bù phần còn thiếu'
                        : 'Tôi đã chuyển khoản thành công'),
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.flame,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => context.go('/order/${order.id}'),
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: const Text('Xem chi tiết đơn hàng'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navyPrimary,
                side: const BorderSide(color: AppColors.line2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (order.canCustomerCancel && order.awaitingTransfer) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _isCanceling ? null : () => _showCancelDialog(order),
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: _isCanceling
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Huỷ đơn hàng'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.crimson,
                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCopyRow(
    BuildContext context, {
    required String label,
    required String value,
    required String rawToCopy,
    Color? valueColor,
  }) {
    return InkWell(
      onTap: () => _copyToClipboard(context, rawToCopy, label),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.surfaceHigh),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: valueColor ?? AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.line),
              ),
              child: const Icon(
                Icons.copy_rounded,
                size: 16,
                color: AppColors.navyPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
