// lib/features/admin/admin_dashboard_sections.dart
part of 'admin_dashboard_screen.dart';

class _StitchKpiCard extends StatelessWidget {
  const _StitchKpiCard({
    required this.width,
    required this.title,
    required this.value,
    required this.valueColor,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.footer,
    required this.onTap,
    this.valueSuffix,
  });

  final double width;
  final String title;
  final String value;
  final String? valueSuffix;
  final Color valueColor;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Widget footer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: _stitchCardDecoration(radius: 16),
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
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurfaceVariant,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: iconColor, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: valueColor,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                    ),
                    if (valueSuffix != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        valueSuffix!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                footer,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniDotCaption extends StatelessWidget {
  const _MiniDotCaption({
    required this.dotColor,
    required this.title,
    required this.subtitle,
  });

  final Color dotColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: dotColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _FulfillmentStageTile extends StatelessWidget {
  const _FulfillmentStageTile({
    required this.stepNumber,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.badgeColor,
    required this.onTap,
    this.highlightStep = false,
  });

  final String stepNumber;
  final String title;
  final String subtitle;
  final int count;
  final Color badgeColor;
  final VoidCallback onTap;
  final bool highlightStep;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceLow,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: highlightStep
                      ? AppColors.navyPrimary
                      : AppColors.primaryFixed,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  stepNumber,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color:
                        highlightStep ? Colors.white : AppColors.navyPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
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
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: badgeColor,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStageTile extends StatelessWidget {
  const _MiniStageTile({
    required this.label,
    required this.count,
    required this.accent,
    required this.bg,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color accent;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'đơn',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelRevenueChartCard extends StatelessWidget {
  const _ChannelRevenueChartCard({required this.orders, required this.range});

  final List<Order> orders;
  final _DashboardRange range;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = _startOfDay(now);
    final byMonth = range == _DashboardRange.allTime;
    final group3Days = range == _DashboardRange.last30Days;

    final bucketCount = byMonth ? 12 : (group3Days ? 10 : 7);
    final vietQrValues = List<num>.filled(bucketCount, 0);
    final codValues = List<num>.filled(bucketCount, 0);
    final bucketOrders = List<List<Order>>.generate(bucketCount, (_) => <Order>[]);

    String two(int n) => n.toString().padLeft(2, '0');

    final labels = <String>[
      for (int i = 0; i < bucketCount; i++)
        if (byMonth)
          () {
            final d = DateTime(now.year, now.month - (bucketCount - 1 - i));
            return '${two(d.month)}/${d.year % 100}';
          }()
        else if (group3Days)
          () {
            final startDaysAgo = (bucketCount - 1 - i) * 3 + 2;
            final d = today.subtract(Duration(days: startDaysAgo));
            return '${two(d.day)}/${two(d.month)}';
          }()
        else
          () {
            final d = today.subtract(Duration(days: bucketCount - 1 - i));
            return '${two(d.day)}/${two(d.month)}';
          }(),
    ];

    for (final o in orders) {
      if (!RevenueCalculator.isValidRevenueOrder(o) || o.createdAt == null) {
        continue;
      }
      final c = o.createdAt!;
      int idx = -1;
      if (byMonth) {
        final monthDiff = (now.year - c.year) * 12 + (now.month - c.month);
        if (monthDiff >= 0 && monthDiff < bucketCount) {
          idx = bucketCount - 1 - monthDiff;
        }
      } else if (group3Days) {
        final dayDiff = today.difference(_startOfDay(c)).inDays;
        if (dayDiff >= 0 && dayDiff < 30) {
          idx = bucketCount - 1 - (dayDiff ~/ 3);
        }
      } else {
        final dayDiff = today.difference(_startOfDay(c)).inDays;
        if (dayDiff >= 0 && dayDiff < 7) {
          idx = bucketCount - 1 - dayDiff;
        }
      }
      if (idx < 0 || idx >= bucketCount) continue;
      final net = RevenueCalculator.orderNetRevenue(o);
      bucketOrders[idx].add(o);
      if (o.paymentMethod == PaymentMethod.bankTransfer) {
        vietQrValues[idx] += net;
      } else {
        codValues[idx] += net;
      }
    }

    num maxBar = 0;
    num totalQr = 0;
    num totalCod = 0;
    for (int i = 0; i < bucketCount; i++) {
      if (vietQrValues[i] > maxBar) maxBar = vietQrValues[i];
      if (codValues[i] > maxBar) maxBar = codValues[i];
      totalQr += vietQrValues[i];
      totalCod += codValues[i];
    }
    final totalAll = totalQr + totalCod;
    final qrPct =
        totalAll <= 0 ? 0.0 : (totalQr / totalAll * 100);
    final codPct =
        totalAll <= 0 ? 0.0 : (totalCod / totalAll * 100);

    const chartHeight = 195.0;

    return Container(
      padding: EdgeInsets.all(
        MediaQuery.sizeOf(context).width < 600 ? 16 : 20,
      ),
      decoration: _stitchCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    byMonth
                        ? 'Doanh Thu VietQR vs COD (12 Tháng)'
                        : (group3Days
                            ? 'Doanh Thu VietQR vs COD (30 Ngày)'
                            : 'Doanh Thu VietQR vs COD (7 Ngày)'),
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'So sánh doanh thu thực nhận theo phương thức thanh toán • Ấn vào cột để xem đơn hàng chi tiết',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _legendDot(
                    AppColors.navyPrimary,
                    'VietQR (${qrPct.toStringAsFixed(1)}%)',
                  ),
                  _legendDot(
                    AppColors.flameBright,
                    'COD Bưu Tá (${codPct.toStringAsFixed(1)}%)',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (maxBar <= 0)
            const SizedBox(
              height: chartHeight,
              child: Center(
                child: Text(
                  'Chưa có doanh thu phát sinh trong khoảng thời gian này.',
                  style: TextStyle(color: AppColors.outline, fontSize: 13),
                ),
              ),
            )
          else
            SizedBox(
              height: chartHeight + 26,
              child: Stack(
                children: [
                  Positioned.fill(
                    bottom: 24,
                    child: CustomPaint(painter: _DashedChartGridPainter()),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (int i = 0; i < bucketCount; i++)
                        Expanded(
                          child: Tooltip(
                            message:
                                '${byMonth ? 'Tháng' : (group3Days ? 'Từ' : 'Ngày')} ${labels[i]} (${bucketOrders[i].length} đơn — ấn để xem chi tiết)\n'
                                'VietQR: ${formatPrice(vietQrValues[i])}\n'
                                'COD: ${formatPrice(codValues[i])}',
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _showRevenueBucketDialog(
                                  context,
                                  title:
                                      '${byMonth ? 'Tháng' : (group3Days ? 'Từ ngày' : 'Ngày')} ${labels[i]}',
                                  orders: bucketOrders[i],
                                  vietQrRevenue: vietQrValues[i],
                                  codRevenue: codValues[i],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      SizedBox(
                                        height: chartHeight,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            _ChartBarPillar(
                                              height: vietQrValues[i] <= 0
                                                  ? 2
                                                  : (chartHeight *
                                                          (vietQrValues[i] /
                                                              maxBar))
                                                      .clamp(4.0, chartHeight),
                                              color: vietQrValues[i] <= 0
                                                  ? AppColors.line
                                                  : AppColors.navyPrimary,
                                            ),
                                            const SizedBox(width: 3),
                                            _ChartBarPillar(
                                              height: codValues[i] <= 0
                                                  ? 2
                                                  : (chartHeight *
                                                          (codValues[i] / maxBar))
                                                      .clamp(4.0, chartHeight),
                                              color: codValues[i] <= 0
                                                  ? AppColors.line
                                                  : AppColors.flameBright,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      SizedBox(
                                        height: 16,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            labels[i],
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Wrap(
              spacing: 20,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  'VietQR: ${formatPrice(totalQr)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                  ),
                ),
                Text(
                  'COD: ${formatPrice(totalCod)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.flame,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRevenueBucketDialog(
    BuildContext context, {
    required String title,
    required List<Order> orders,
    required num vietQrRevenue,
    required num codRevenue,
  }) async {
    final sorted = List<Order>.from(orders)
      ..sort((a, b) => (b.createdAt ?? DateTime(0))
          .compareTo(a.createdAt ?? DateTime(0)));
    final totalRevenue = vietQrRevenue + codRevenue;
    String two(int n) => n.toString().padLeft(2, '0');
    String fmtTime(DateTime? d) => d == null
        ? '—'
        : '${two(d.hour)}:${two(d.minute)} ${two(d.day)}/${two(d.month)}';

    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640, maxHeight: 560),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.receipt_long_rounded,
                      color: AppColors.navyPrimary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Chi tiết doanh thu — $title',
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close),
                      tooltip: 'Đóng',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _summaryChip(
                      'Tổng thực nhận',
                      formatPrice(totalRevenue),
                      AppColors.navyPrimary,
                    ),
                    _summaryChip(
                      'VietQR',
                      formatPrice(vietQrRevenue),
                      AppColors.brand600,
                    ),
                    _summaryChip(
                      'COD',
                      formatPrice(codRevenue),
                      AppColors.flameBright,
                    ),
                    _summaryChip(
                      'Số đơn',
                      '${sorted.length} đơn',
                      AppColors.ink2,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: AppColors.line),
                const SizedBox(height: 10),
                if (sorted.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        'Không có đơn hàng phát sinh doanh thu trong mốc thời gian này.',
                        style: TextStyle(color: AppColors.outline, fontSize: 13),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: sorted.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: AppColors.line),
                      itemBuilder: (_, idx) {
                        final o = sorted[idx];
                        final net = RevenueCalculator.orderNetRevenue(o);
                        final isQr =
                            o.paymentMethod == PaymentMethod.bankTransfer;
                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '#${o.id} • ${o.shipping.receiverName}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.onSurface,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                formatPrice(net),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navyPrimary,
                                ),
                              ),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              '${o.firstItemName.isNotEmpty ? "${o.firstItemName}${o.itemCount > 1 ? " (+${o.itemCount - 1} SP)" : ""} • " : ""}'
                              '${isQr ? "VietQR" : "COD"} • ${o.status.label} • ${fmtTime(o.createdAt)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.outline,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        context.go('/seller/revenue');
                      },
                      child: const Text('Mở trang Doanh thu đầy đủ'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Đóng'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryChip(String label, String value, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      );

  Widget _legendDot(Color color, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
        ],
      );
}

class _ChartBarPillar extends StatelessWidget {
  const _ChartBarPillar({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        width: 14,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
        ),
      ),
    );
  }
}

class _DashedChartGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    const rows = 4;
    for (int i = 0; i <= rows; i++) {
      final y = size.height * (i / rows);
      double x = 0;
      while (x < size.width) {
        canvas.drawLine(Offset(x, y), Offset((x + 5).clamp(0, size.width), y), paint);
        x += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
