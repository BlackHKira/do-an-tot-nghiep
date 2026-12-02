part of 'order_detail_screen.dart';

extension _OrderDetailSections on _OrderDetailScreenState {
  Widget _buildStatusBanner(Order order) {
    return CustomerCard(
      padding: const EdgeInsets.all(20),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.local_shipping_outlined,
                      size: 20,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Đơn Hàng ${order.shortCode}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onSurface,
                              ),
                            ),
                            StitchOrderStatusBadge(status: order.status),
                          ],
                        ),
                        if (order.createdAt != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Đặt lúc: ${formatDateTime(order.createdAt!)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              CustomerBadge(
                label: order.paymentMethod == PaymentMethod.bankTransfer
                    ? 'VietQR (Napas 24/7)'
                    : 'Thanh toán COD',
                icon: order.paymentMethod == PaymentMethod.bankTransfer
                    ? Icons.qr_code_2_rounded
                    : Icons.payments_outlined,
                bgColor: AppColors.surfaceLow,
                borderColor: AppColors.surfaceHigh,
                fgColor: AppColors.navyPrimary,
                fontSize: 12,
                radius: 8,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (order.status == OrderStatus.canceled)
            CustomerBanner(
              bgColor: AppColors.crimsonBg,
              borderColor: const Color(0xFFFCA5A5),
              padding: const EdgeInsets.all(14),
              icon: Icons.cancel_outlined,
              iconColor: AppColors.crimson,
              child: Text(
                order.cancelReason != null && order.cancelReason!.isNotEmpty
                    ? 'Đơn hàng đã huỷ • Lý do: ${order.cancelReason}'
                    : 'Đơn hàng đã bị huỷ',
                style: const TextStyle(
                  color: AppColors.onCrimsonBg,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            OrderFulfillmentStepper(
              status: order.status,
              createdAt: order.createdAt,
            ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    Widget? trailing,
    required Widget child,
  }) =>
      CustomerCard(
        padding: const EdgeInsets.all(20),
        radius: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 18, color: AppColors.navyPrimary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const Divider(height: 22),
            child,
          ],
        ),
      );

  Widget _buildItemsCard(AsyncValue<List<OrderItem>> itemsAsync) {
    return _sectionCard(
      icon: Icons.shopping_bag_outlined,
      title: 'Kiện Hàng Đóng Gói',
      child: itemsAsync.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(),
          ),
        ),
        error: (e, _) =>
            Text('Lỗi tải sản phẩm: $e', style: const TextStyle(color: Colors.red)),
        data: (items) {
          if (items.isEmpty) {
            return const Text('Không tìm thấy danh sách sản phẩm');
          }
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 20),
            itemBuilder: (_, idx) {
              final item = items[idx];
              return Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.surfaceHigh),
                    ),
                    child: const Icon(
                      Icons.devices_outlined,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Đơn giá: ${formatPrice(item.unitPrice)} × ${item.quantity}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatPrice(item.lineTotal),
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.flame,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildShippingCard(ShippingInfo shipping) {
    return _sectionCard(
      icon: Icons.location_on_outlined,
      title: 'Địa chỉ nhận hàng',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            shipping.receiverName,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Số điện thoại: ${shipping.phone}',
            style: const TextStyle(
              color: AppColors.navyPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${shipping.addressLine}, ${shipping.district}, ${shipping.city}',
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (shipping.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Ghi chú: ${shipping.note}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInvoiceCard(InvoiceInfo invoice) {
    final badgeLabel = invoice.issued
        ? (invoice.invoiceNumber.isNotEmpty
            ? 'Đã xuất • Số ${invoice.invoiceNumber}'
            : 'Đã xuất HĐ')
        : 'Chờ xuất HĐ';
    final fields = [
      ('Công ty:', invoice.companyName),
      ('MST:', invoice.taxCode),
      ('Địa chỉ:', invoice.companyAddress),
      ('Email:', invoice.email),
    ];

    return _sectionCard(
      icon: Icons.receipt_long_outlined,
      title: 'Hoá đơn GTGT (VAT)',
      trailing: CustomerBadge(
        label: badgeLabel,
        bgColor: invoice.issued ? AppColors.emeraldBg : AppColors.amberBg,
        fgColor: invoice.issued ? AppColors.emerald : AppColors.amberWarn,
        fontSize: 11,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      ),
      child: Column(
        children: [
          for (var i = 0; i < fields.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 72,
                  child: Text(
                    fields[i].$1,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    fields[i].$2,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryAndActionCard(BuildContext context, Order order) {
    final isPaid = order.paymentStatus == PaymentStatus.paid;
    final isRefunded = order.paymentStatus == PaymentStatus.refunded;
    final (Color badgeBg, Color badgeFg) = isRefunded
        ? (AppColors.emeraldBg, AppColors.emerald)
        : order.needsRefund
            ? (AppColors.amberBg, AppColors.amberWarn)
            : order.isCanceledUnpaid
                ? (AppColors.surfaceLow, AppColors.onSurfaceVariant)
                : isPaid
                    ? (AppColors.emeraldBg, AppColors.emerald)
                    : (AppColors.flameSoft, AppColors.flame);

    final refundDetailReason = order.returnRequested
        ? (order.returnReason ?? '').trim()
        : (order.cancelReason ?? '').trim();

    return StitchAccentCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              const Text(
                'TÓM TẮT THANH TOÁN',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: AppColors.onSurface,
                ),
              ),
              CustomerBadge(
                label: order.displayPaymentStatusLabel.toUpperCase(),
                bgColor: badgeBg,
                fgColor: badgeFg,
                fontSize: 10.5,
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.surfaceHigh),
            ),
            child: Row(
              children: [
                Icon(
                  order.paymentMethod == PaymentMethod.bankTransfer
                      ? Icons.qr_code_2_rounded
                      : Icons.local_shipping_outlined,
                  size: 20,
                  color: AppColors.navyPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.paymentMethod.label,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        order.paymentMethod == PaymentMethod.bankTransfer
                            ? 'Nội dung CK: ${order.shortCode}'
                            : 'Thanh toán trực tiếp cho shipper',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 22),
          CustomerKVRow(
            label: 'Tiền hàng:',
            value: formatPrice(order.subtotal),
            valueStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          CustomerKVRow(
            label: 'Phí giao hàng:',
            value: order.deliveryFee == 0
                ? 'Miễn phí'
                : formatPrice(order.deliveryFee),
            valueStyle: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: order.deliveryFee == 0
                  ? AppColors.emerald
                  : AppColors.onSurface,
            ),
          ),
          const Divider(height: 22),
          CustomerKVRow(
            label: 'Tổng thanh toán:',
            labelStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
            value: formatPrice(order.total),
            valueStyle: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: AppColors.flame,
            ),
          ),
          const SizedBox(height: 16),
          if (order.awaitingTransfer) ...[
            CustomerBanner(
              bgColor: AppColors.flameSoft,
              borderColor: AppColors.flame.withValues(alpha: 0.3),
              padding: const EdgeInsets.all(12),
              icon: Icons.info_outline_rounded,
              iconColor: AppColors.flame,
              child: const Text(
                'Đơn hàng đang chờ chuyển khoản VietQR. Vui lòng quét mã QR thanh toán hoặc bấm "Tôi đã CK — Kiểm tra SePAY ngay" để hệ thống đối soát.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onFlameSoft,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (order.needsRefund) ...[
            CustomerBanner(
              bgColor: AppColors.amberBg,
              borderColor: AppColors.amberWarn.withValues(alpha: 0.45),
              padding: const EdgeInsets.all(12),
              icon: Icons.currency_exchange_rounded,
              iconColor: AppColors.amberWarn,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.returnRequested
                        ? 'Đã gửi yêu cầu trả hàng (7 ngày). Cửa hàng sẽ nhận lại hàng và hoàn trả ${formatPrice(order.total)} về tài khoản bạn cung cấp.'
                        : 'Đơn hàng đã huỷ. Cửa hàng đang xử lý hoàn trả ${formatPrice(order.total)} về tài khoản của bạn (1–3 ngày làm việc).',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warnDark,
                      height: 1.35,
                    ),
                  ),
                  if (refundDetailReason.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Thông tin đã gửi: $refundDetailReason',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (isRefunded) ...[
            CustomerBanner(
              bgColor: AppColors.emeraldBg,
              borderColor: AppColors.emerald.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(12),
              icon: Icons.check_circle_outline_rounded,
              iconColor: AppColors.emerald,
              child: const Text(
                'Đã hoàn tiền thành công cho đơn hàng này.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.emerald,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (order.canCustomerRequestReturn) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.infoLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.brand200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.assignment_return_outlined,
                        size: 18,
                        color: AppColors.infoDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Còn ${order.remainingReturnDays} ngày trong hạn đổi trả / hoàn tiền 7 ngày',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.infoDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: OutlinedButton.icon(
                      onPressed: _isRequestingReturn
                          ? null
                          : () => _showReturnRequestDialog(order),
                      icon: _isRequestingReturn
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.keyboard_return_rounded, size: 18),
                      label: const Text(
                        'Yêu cầu trả hàng / Hoàn tiền',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.flame,
                        side: const BorderSide(color: AppColors.flame),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (order.isReturnWindowExpired &&
              !order.returnRequested &&
              order.paymentStatus == PaymentStatus.paid) ...[
            CustomerBanner(
              bgColor: AppColors.surfaceLow,
              borderColor: AppColors.surfaceHigh,
              padding: const EdgeInsets.all(12),
              icon: Icons.lock_clock_outlined,
              iconColor: AppColors.onSurfaceVariant,
              child: const Text(
                'Đã quá thời hạn 7 ngày đổi trả / hoàn tiền kể từ ngày nhận hàng. Đơn hàng chỉ áp dụng chính sách bảo hành chính hãng.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          const SizedBox(height: 4),
          if (order.awaitingTransfer) ...[
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () => context.push('/qr?orderId=${order.id}'),
                icon: const Icon(Icons.qr_code_2_rounded),
                label: const Text(
                  'Xem mã QR thanh toán',
                  style: TextStyle(fontWeight: FontWeight.w700),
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
            _CheckSepayOrderButton(order: order),
            const SizedBox(height: 10),
          ],
          if (order.canCustomerCancel) ...[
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
                    : const Text('Huỷ đơn hàng này'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.crimson,
                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => context.go('/orders'),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text(
                'Danh sách đơn hàng',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navyPrimary,
                side: const BorderSide(color: AppColors.primaryFixed),
                backgroundColor: AppColors.surfaceLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckSepayOrderButton extends ConsumerStatefulWidget {
  const _CheckSepayOrderButton({required this.order});

  final Order order;

  @override
  ConsumerState<_CheckSepayOrderButton> createState() =>
      _CheckSepayOrderButtonState();
}

class _CheckSepayOrderButtonState
    extends ConsumerState<_CheckSepayOrderButton> {
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.order.awaitingTransfer) {
        _verify(silent: true);
      }
    });
  }

  Future<void> _verify({bool silent = false}) async {
    final store = ref.read(storeSettingsProvider).value;
    final token = SepayService.resolveApiKey(store?.sepayApiKey);
    if (token.isEmpty) {
      if (!silent) {
        AppFeedback.showSnackBar(
          context,
          'Chưa cấu hình SePAY API Token trong hệ thống.',
          isError: true,
        );
      }
      return;
    }
    setState(() => _checking = true);
    try {
      final matched = await SepayService.checkPaymentForOrder(
        order: widget.order,
        apiKey: token,
        targetAccountNumber: store?.bankAccountNo,
      );
      if (!mounted) return;
      if (matched != null) {
        await ref
            .read(orderRepositoryProvider)
            .markVietQrOrderPaid(widget.order.id);
        if (!mounted) return;
        AppFeedback.showSnackBar(
          context,
          '🎉 SePAY đã xác nhận giao dịch ${formatPrice(matched.amountIn)}! Đơn hàng đã chuyển sang ĐÃ THANH TOÁN.',
          backgroundColor: AppColors.emerald,
        );
      } else if (!silent) {
        AppFeedback.showSnackBar(
          context,
          'Chưa thấy giao dịch khớp mã ${widget.order.shortCode} trên SePAY. Vui lòng chờ 10–30 giây rồi thử lại.',
        );
      }
    } catch (e) {
      if (mounted && !silent) {
        AppFeedback.showSnackBar(
          context,
          'Lỗi kiểm tra SePAY: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: OutlinedButton.icon(
        onPressed: _checking ? null : _verify,
        icon: _checking
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.sync_rounded, size: 18),
        label: Text(
          _checking
              ? 'Đang đối soát SePAY...'
              : 'Tôi đã CK — Kiểm tra SePAY ngay',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.emerald,
          side: BorderSide(color: AppColors.emerald.withValues(alpha: 0.45)),
          backgroundColor: AppColors.emeraldBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
