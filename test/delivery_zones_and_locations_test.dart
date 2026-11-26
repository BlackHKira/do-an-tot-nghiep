import 'package:do_an_tot_nghiem/core/vn_locations.dart';
import 'package:do_an_tot_nghiem/features/account/address_form.dart';
import 'package:do_an_tot_nghiem/repositories/admin_repository.dart';
import 'package:do_an_tot_nghiem/repositories/order_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VnLocations 63 provinces & cascading districts', () {
    test('contains all 63 Vietnam provinces/cities without duplicates', () {
      expect(VnLocations.provinces.length, 63);
      expect(VnLocations.provinces.toSet().length, 63);
    });

    test('every province has at least one district', () {
      for (final p in VnLocations.provinces) {
        final districts = VnLocations.districtsForProvince(p);
        expect(districts, isNotEmpty, reason: 'Province $p has no districts');
      }
    });

    test('canonicalProvinceName resolves common aliases and abbreviations', () {
      expect(VnLocations.canonicalProvinceName('HN'), 'Hà Nội');
      expect(VnLocations.canonicalProvinceName('TP.HCM'), 'TP. Hồ Chí Minh');
      expect(VnLocations.canonicalProvinceName('HCM'), 'TP. Hồ Chí Minh');
      expect(VnLocations.canonicalProvinceName('Sài Gòn'), 'TP. Hồ Chí Minh');
      expect(VnLocations.canonicalProvinceName('Đà Nẵng'), 'Đà Nẵng');
      expect(VnLocations.canonicalProvinceName('Hai Phong'), 'Hải Phòng');
      expect(VnLocations.canonicalProvinceName('Can Tho'), 'Cần Thơ');
    });

    test('classifies inner-city vs suburban districts accurately', () {
      expect(VnLocations.isInnerCityDistrict('Hà Nội', 'Ba Đình'), isTrue);
      expect(VnLocations.isInnerCityDistrict('Hà Nội', 'Quận Cầu Giấy'), isTrue);
      expect(VnLocations.isInnerCityDistrict('Hà Nội', 'Huyện Đông Anh'), isFalse);
      expect(VnLocations.isInnerCityDistrict('Hà Nội', 'Đông Anh'), isFalse);

      expect(
        VnLocations.isInnerCityDistrict('TP. Hồ Chí Minh', 'Quận 1'),
        isTrue,
      );
      expect(
        VnLocations.isInnerCityDistrict('TP. Hồ Chí Minh', 'TP. Thủ Đức'),
        isTrue,
      );
      expect(
        VnLocations.isInnerCityDistrict('TP. Hồ Chí Minh', 'Huyện Củ Chi'),
        isFalse,
      );

      expect(
        VnLocations.isInnerCityDistrict('Đà Nẵng', 'Quận Hải Châu'),
        isTrue,
      );
      expect(
        VnLocations.isInnerCityDistrict('Đà Nẵng', 'Huyện Hòa Vang'),
        isFalse,
      );

      expect(
        VnLocations.isInnerCityDistrict('Hải Phòng', 'Quận Lê Chân'),
        isTrue,
      );
      expect(
        VnLocations.isInnerCityDistrict('Hải Phòng', 'Huyện Thủy Nguyên'),
        isFalse,
      );
    });
  });

  group('DeliveryZone.matchAddress 4-tier shipping logic', () {
    final presetZones = [
      for (final p in AdminRepository.defaultDeliveryZonePresets)
        DeliveryZone(
          id: p.id,
          city: p.city,
          district: p.district,
          fee: p.fee,
        ),
    ];

    test('Tier 1: Inner-city HN / HCM / Da Nang -> 0 VND (Free Ship)', () {
      final hnInner = DeliveryZone.matchAddress(
        city: 'Hà Nội',
        district: 'Quận Ba Đình',
        zones: presetZones,
      );
      expect(hnInner?.fee, 0);
      expect(hnInner?.district, 'Nội thành');

      final hcmInner = DeliveryZone.matchAddress(
        city: 'TP.HCM',
        district: 'Quận 1',
        zones: presetZones,
      );
      expect(hcmInner?.fee, 0);
      expect(hcmInner?.district, 'Nội thành');

      final dnInner = DeliveryZone.matchAddress(
        city: 'Đà Nẵng',
        district: 'Quận Hải Châu',
        zones: presetZones,
      );
      expect(dnInner?.fee, 0);
      expect(dnInner?.district, 'Nội thành');
    });

    test('Tier 2: Suburban HN / HCM / Da Nang -> 15,000 VND', () {
      final hnSuburb = DeliveryZone.matchAddress(
        city: 'Hà Nội',
        district: 'Huyện Đông Anh',
        zones: presetZones,
      );
      expect(hnSuburb?.fee, 15000);
      expect(hnSuburb?.district, 'Ngoại thành');

      final hcmSuburb = DeliveryZone.matchAddress(
        city: 'TP. Hồ Chí Minh',
        district: 'Huyện Củ Chi',
        zones: presetZones,
      );
      expect(hcmSuburb?.fee, 15000);

      final dnSuburb = DeliveryZone.matchAddress(
        city: 'Đà Nẵng',
        district: 'Huyện Hòa Vang',
        zones: presetZones,
      );
      expect(dnSuburb?.fee, 15000);
    });

    test('Tier 3: Hai Phong / Can Tho (inner vs outer) & adjacent provinces', () {
      final hpInner = DeliveryZone.matchAddress(
        city: 'Hải Phòng',
        district: 'Quận Lê Chân',
        zones: presetZones,
      );
      expect(hpInner?.fee, 15000);

      final hpOuter = DeliveryZone.matchAddress(
        city: 'Hải Phòng',
        district: 'Huyện Thủy Nguyên',
        zones: presetZones,
      );
      expect(hpOuter?.fee, 25000);

      final bacNinh = DeliveryZone.matchAddress(
        city: 'Bắc Ninh',
        district: 'TP. Bắc Ninh',
        zones: presetZones,
      );
      expect(bacNinh?.fee, 20000);

      final binhDuong = DeliveryZone.matchAddress(
        city: 'Bình Dương',
        district: 'TP. Thủ Dầu Một',
        zones: presetZones,
      );
      expect(binhDuong?.fee, 20000);
    });

    test('Tier 4: Other provinces return null (fallback to 35,000 VND flat)', () {
      final ngheAn = DeliveryZone.matchAddress(
        city: 'Nghệ An',
        district: 'TP. Vinh',
        zones: presetZones,
      );
      expect(ngheAn, isNull);

      final caMau = DeliveryZone.matchAddress(
        city: 'Cà Mau',
        district: 'TP. Cà Mau',
        zones: presetZones,
      );
      expect(caMau, isNull);
    });

    test('Specific district override takes precedence over Nội thành / Ngoại thành', () {
      final customZones = [
        ...presetZones,
        const DeliveryZone(
          id: 'ha_noi_huyen_ba_vi',
          city: 'Hà Nội',
          district: 'Huyện Ba Vì',
          fee: 25000,
        ),
      ];
      final baVi = DeliveryZone.matchAddress(
        city: 'Hà Nội',
        district: 'Huyện Ba Vì',
        zones: customZones,
      );
      expect(baVi?.fee, 25000);
    });
  });

  group('AddressFormFields cascading UI picker', () {
    testWidgets('opens province list, filters by search, and cascades districts', (tester) async {
      final nameCtrl = TextEditingController(text: 'Customer');
      final phoneCtrl = TextEditingController(text: '0987654321');
      final cityCtrl = TextEditingController(text: 'Hà Nội');
      final distCtrl = TextEditingController();
      final lineCtrl = TextEditingController(text: '123 Phố Huế');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AddressFormFields(
                nameController: nameCtrl,
                phoneController: phoneCtrl,
                cityController: cityCtrl,
                districtController: distCtrl,
                addressLineController: lineCtrl,
              ),
            ),
          ),
        ),
      );

      // 1. Tap Tỉnh / Thành phố * -> opens Chọn Tỉnh / Thành phố dialog
      await tester.tap(find.text('Tỉnh / Thành phố *'));
      await tester.pumpAndSettle();

      expect(find.text('Chọn Tỉnh / Thành phố'), findsOneWidget);
      expect(find.text('Free ship nội thành'), findsWidgets);

      // Search for "Hồ Chí Minh" and select TP. Hồ Chí Minh
      await tester.enterText(find.byType(TextField).last, 'ho chi minh');
      await tester.pumpAndSettle();
      await tester.tap(find.text('TP. Hồ Chí Minh').last);
      await tester.pumpAndSettle();

      expect(cityCtrl.text, 'TP. Hồ Chí Minh');
      expect(distCtrl.text, isEmpty);

      // 2. Tap Quận / Huyện * -> shows TP. Hồ Chí Minh districts with Nội thành / Ngoại thành
      await tester.tap(find.text('Quận / Huyện *'));
      await tester.pumpAndSettle();

      expect(find.text('Quận / Huyện — TP. Hồ Chí Minh'), findsOneWidget);
      expect(find.text('Quận 1'), findsOneWidget);
      expect(find.text('Nội thành'), findsWidgets);

      await tester.tap(find.text('Quận 1'));
      await tester.pumpAndSettle();
      expect(distCtrl.text, 'Quận 1');

      // 3. Switch to Nghệ An -> clears Quận 1 and shows Nghệ An districts
      await tester.tap(find.text('Tỉnh / Thành phố *'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'nghe an');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nghệ An').last);
      await tester.pumpAndSettle();

      expect(cityCtrl.text, 'Nghệ An');
      expect(distCtrl.text, isEmpty);

      await tester.tap(find.text('Quận / Huyện *'));
      await tester.pumpAndSettle();
      expect(find.text('Quận / Huyện — Nghệ An'), findsOneWidget);
      expect(find.text('TP. Vinh'), findsOneWidget);

      nameCtrl.dispose();
      phoneCtrl.dispose();
      cityCtrl.dispose();
      distCtrl.dispose();
      lineCtrl.dispose();
    });
  });
}
