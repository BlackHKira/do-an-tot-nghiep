part of 'seller_revenue_screen.dart';

extension _SellerRevenueScreenSections on _SellerRevenueScreenState {
  Widget _buildMobileRevenueCard(Order order, DateFormat dateFmt, dynamic db) {
    final isPaid = RevenueCalculator.isPaidOrder(order);
    final netRevenue = RevenueCalculator.orderNetRevenue(order);
    final payDate = RevenueCalculator.paymentOrExpectedDate(order);
    final initial = order.shipping.receiverName.trim().isNotEmpty
        ? order.shipping.receiverName.trim()[0].toUpperCase()
        : '?';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.surfaceLow,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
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
                      order.shipping.receiverName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      '#${order.shortCode} • ${order.status.label}',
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
              const SizedBox(width: 8),
              SellerStatusPill(
                label: isPaid ? 'Đã thanh toán' : 'Chưa thanh toán',
                bgColor: isPaid ? AppColors.emeraldBg : AppColors.amberBg,
                fgColor: isPaid ? AppColors.emerald : AppColors.amberWarn,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                Text(
                  'PT: ${order.paymentMethod.label}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  '$_dateColumnTitle: ${payDate != null ? dateFmt.format(payDate) : '—'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Số tiền thanh toán',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      _currencyFmt.format(netRevenue),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.flame,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _openRevenueDetail(order, db),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navyPrimary,
                  backgroundColor: AppColors.surfaceLow,
                  side: const BorderSide(color: AppColors.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(
                  Icons.visibility_outlined,
                  size: 17,
                  color: AppColors.navyPrimary,
                ),
                label: const Text(
                  'Xem chi tiết',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  TableRow _buildOrderRow(Order order, DateFormat dateFmt, dynamic db) {
    final isPaid = RevenueCalculator.isPaidOrder(order);
    final netRevenue = RevenueCalculator.orderNetRevenue(order);
    final payDate = RevenueCalculator.paymentOrExpectedDate(order);
    final initial = order.shipping.receiverName.trim().isNotEmpty
        ? order.shipping.receiverName.trim()[0].toUpperCase()
        : '?';

    return TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.surfaceLow,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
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
                      order.shipping.receiverName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      '#${order.shortCode} • ${order.status.label}',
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SellerStatusPill(
              label: isPaid ? 'Đã thanh toán' : 'Chưa thanh toán',
              bgColor: isPaid ? AppColors.emeraldBg : AppColors.amberBg,
              fgColor: isPaid ? AppColors.emerald : AppColors.amberWarn,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Text(
            order.paymentMethod.label,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Text(
            _currencyFmt.format(netRevenue),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: AppColors.flame,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Text(
            payDate != null ? dateFmt.format(payDate) : '—',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ),
        Center(
          child: TextButton(
            onPressed: () => _openRevenueDetail(order, db),
            style: TextButton.styleFrom(
              backgroundColor: AppColors.surfaceLow,
              foregroundColor: AppColors.navyPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Xem chi tiết',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChannelSplitAndSummary({
    required RevenueSummary summary,
    required num qrRevenue,
    required int qrCount,
    required num codRevenue,
    required int codCount,
    required num totalShippingFee,
  }) {
    final total = summary.totalRevenue;
    final qrRatio = total <= 0 ? 0.0 : (qrRevenue / total).clamp(0.0, 1.0);
    final codRatio = total <= 0 ? 0.0 : (codRevenue / total).clamp(0.0, 1.0);

    final channelCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tỷ Trọng Kênh Thanh Toán',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Phân bổ doanh thu thực nhận theo phương thức VietQR & COD',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final stackDonut = constraints.maxWidth < 400;
              final donut = SizedBox(
                width: 112,
                height: 112,
                child: CustomPaint(
                  painter: _SplitDonutPainter(qrRatio: qrRatio),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(qrRatio * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                        const Text(
                          'VietQR',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );

              final bars = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ChannelProgressItem(
                    label: 'Chuyển khoản VietQR ($qrCount đơn)',
                    amount: _currencyFmt.format(qrRevenue),
                    ratio: qrRatio,
                    color: AppColors.navyPrimary,
                  ),
                  const SizedBox(height: 14),
                  _ChannelProgressItem(
                    label: 'Thu hộ COD ($codCount đơn)',
                    amount: _currencyFmt.format(codRevenue),
                    ratio: codRatio,
                    color: AppColors.flameBright,
                  ),
                ],
              );

              if (stackDonut) {
                return Column(
                  children: [
                    Center(child: donut),
                    const SizedBox(height: 16),
                    bars,
                  ],
                );
              }
              return Row(
                children: [
                  donut,
                  const SizedBox(width: 20),
                  Expanded(child: bars),
                ],
              );
            },
          ),
        ],
      ),
    );

    final accountingCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tổng Kết Đối Soát Kế Toán',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Áp dụng cho ${summary.totalValidOrders} đơn hàng hợp lệ trong kỳ',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          _SummaryRow(
            'Doanh thu thực thu (Đã TT)',
            _currencyFmt.format(summary.paidRevenue),
            valueColor: AppColors.emerald,
          ),
          const Divider(height: 16, color: AppColors.line),
          _SummaryRow(
            'Công nợ chờ đối soát (Chưa TT)',
            _currencyFmt.format(summary.unpaidRevenue),
            valueColor: AppColors.amberWarn,
          ),
          const Divider(height: 16, color: AppColors.line),
          _SummaryRow(
            'Phí vận chuyển nội địa đã khấu trừ',
            '- ${_currencyFmt.format(totalShippingFee)}',
            valueColor: AppColors.onSurfaceVariant,
          ),
          const Divider(height: 18, color: AppColors.line),
          _SummaryRow(
            'Tổng doanh thu ròng trong kỳ',
            _currencyFmt.format(summary.totalRevenue),
            emphasize: true,
            valueColor: AppColors.navyPrimary,
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (_, constraints) {
        if (constraints.maxWidth < 860) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              channelCard,
              const SizedBox(height: 16),
              accountingCard,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 6, child: channelCard),
            const SizedBox(width: 16),
            Expanded(flex: 5, child: accountingCard),
          ],
        );
      },
    );
  }
}

class _ChannelProgressItem extends StatelessWidget {
  const _ChannelProgressItem({
    required this.label,
    required this.amount,
    required this.ratio,
    required this.color,
  });

  final String label;
  final String amount;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${(ratio * 100).round()}%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          amount,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: AppColors.surfaceLow,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(
    this.label,
    this.value, {
    this.emphasize = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool emphasize;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: emphasize ? 14 : 13,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
              color: emphasize ? AppColors.onSurface : AppColors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: TextStyle(
            fontSize: emphasize ? 16 : 13.5,
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppColors.onSurface,
          ),
        ),
      ],
    );
  }
}

class _SplitDonutPainter extends CustomPainter {
  _SplitDonutPainter({required this.qrRatio});

  final double qrRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - 14) / 2;
    const strokeWidth = 13.0;

    final trackPaint = Paint()
      ..color = AppColors.flameBright
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (qrRatio > 0) {
      final qrPaint = Paint()
        ..color = AppColors.navyPrimary
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * qrRatio.clamp(0.0, 1.0),
        false,
        qrPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SplitDonutPainter oldDelegate) =>
      oldDelegate.qrRatio != qrRatio;
}
