import 'package:do_an_tot_nghiem/features/catalog/trade_in_estimator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TradeInCatalog pricing & subsidy calculation', () {
    final iphone15Pm = TradeInCatalog.devices.firstWhere((d) => d.id == 'ip_15_pm');
    final storage256 = iphone15Pm.storageOptions[1]; // +1,200,000

    test('Grade A with full accessories calculates exact trade-in + capped 2.5M subsidy', () {
      final quote = TradeInCatalog.calculateQuote(
        device: iphone15Pm,
        storage: storage256,
        condition: TradeInConditionGrade.gradeA,
        hasBox: true,
        hasCharger: true,
        hasWarranty: true,
      );

      // (21,500,000 + 1,200,000) * 1.0 + (200k + 300k + 500k) = 23,700,000
      expect(quote.estimatedTradeInValue, 23700000);
      expect(quote.subsidyAmount, 2500000);
      expect(quote.subsidyAmount, lessThanOrEqualTo(TradeInCatalog.maxSubsidyCap));
      expect(quote.totalCredit, 26200000);
      expect(quote.quoteCode, startsWith('TI-'));
    });

    test('Grade B and Grade C scale both trade-in price and subsidy properly', () {
      final quoteB = TradeInCatalog.calculateQuote(
        device: iphone15Pm,
        storage: iphone15Pm.storageOptions.first,
        condition: TradeInConditionGrade.gradeB,
      );
      final quoteC = TradeInCatalog.calculateQuote(
        device: iphone15Pm,
        storage: iphone15Pm.storageOptions.first,
        condition: TradeInConditionGrade.gradeC,
      );

      expect(quoteB.estimatedTradeInValue, lessThan(iphone15Pm.baseTradeInPrice));
      expect(quoteC.estimatedTradeInValue, lessThan(quoteB.estimatedTradeInValue));
      expect(quoteB.subsidyAmount, 2000000); // 2.5M * 0.8
      expect(quoteC.subsidyAmount, 1250000); // 2.5M * 0.5
    });

    test('netPayableFor never returns negative when trade-in exceeds new price', () {
      final quote = TradeInCatalog.calculateQuote(
        device: iphone15Pm,
        storage: iphone15Pm.storageOptions.first,
        condition: TradeInConditionGrade.gradeA,
      );
      expect(quote.netPayableFor(30000000), 30000000 - quote.totalCredit);
      expect(quote.netPayableFor(10000000), 0);
      expect(quote.toOrderNoteSummary(), contains('[THU CŨ ĐỔI MỚI'));
    });
  });

  group('showTradeInEstimatorDialog 3-step widget flow', () {
    testWidgets('completes 3 steps and stores quote in activeTradeInQuoteProvider', (tester) async {
      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  capturedRef = ref;
                  return ElevatedButton(
                    onPressed: () => showTradeInEstimatorDialog(
                      context,
                      ref,
                      targetPrice: 32990000,
                    ),
                    child: const Text('Mở định giá'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở định giá'));
      await tester.pumpAndSettle();

      // Step 1: Chọn máy cũ
      expect(find.text('Định giá Thu Cũ Đổi Mới'), findsOneWidget);
      await tester.tap(find.text('Đánh giá tình trạng'));
      await tester.pumpAndSettle();

      // Step 2: Chọn tình trạng
      expect(find.text('Tình trạng ngoại hình & chức năng hiện tại'), findsOneWidget);
      await tester.tap(find.text('Xem báo giá ngay'));
      await tester.pumpAndSettle();

      // Step 3: Báo giá & Lưu phiếu
      expect(find.text('TỔNG GIÁ TRỊ THU CŨ & TRỢ GIÁ LÊN ĐỜI'), findsOneWidget);
      expect(find.text('Số tiền dự kiến chỉ cần bù thêm'), findsOneWidget);
      await tester.tap(find.text('Lưu phiếu & Chọn máy lên đời'));
      await tester.pump();

      final savedQuote = capturedRef.read(activeTradeInQuoteProvider);
      expect(savedQuote, isNotNull);
      expect(savedQuote!.totalCredit, greaterThan(0));
    });
  });
}
