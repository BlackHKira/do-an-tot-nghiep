// lib/features/cart/checkout_screen.dart
// Màn Đặt hàng (Stitch Screen 9 UC-12/13) — 3-step Stepper, Split 7:5,
// sổ địa chỉ radio MẶC ĐỊNH, VAT điện tử, VietQR EMVCo (KHUYÊN DÙNG) vs COD,
// và card tóm tắt có accent hairline #00288E -> #A73A00.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/settings_providers.dart';
import '../../core/theme.dart';
import '../../core/vietqr.dart';
import '../../core/vn_locations.dart';
import '../../core/widgets/app_product_image.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/operations_settings.dart';
import '../../models/order.dart';
import '../../models/store_settings.dart';
import '../../models/voucher_settings.dart';
import '../../repositories/order_repository.dart';
import '../account/account_screen.dart';
import '../account/address_form.dart';
import '../catalog/catalog_providers.dart';
import '../catalog/trade_in_estimator.dart';
import '../catalog/widgets/product_card.dart';
import '../orders/order_providers.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'cart_controller.dart';
import 'voucher_picker_card.dart';
import 'cart_screen.dart';

part 'checkout_screen_sections.dart';
part 'checkout_screen_forms.dart';

const _kServicePromises = [
  (
    Icons.verified_outlined,
    AppColors.emerald,
    '100% Linh kiện & Thiết bị điện tử chính hãng',
  ),
  (
    Icons.inventory_2_outlined,
    AppColors.navyPrimary,
    'Đồng kiểm khi nhận hàng — Được mở kiểm tra cùng shipper',
  ),
  (
    Icons.published_with_changes_outlined,
    AppColors.flame,
    'Bảo hành đổi mới 30 ngày nếu có lỗi kỹ thuật từ nhà sản xuất',
  ),
];

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController(text: 'Hà Nội');
  final _districtController = TextEditingController();
  final _noteController = TextEditingController();

  bool _requireInvoice = false;
  final _taxCodeController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _companyAddressController = TextEditingController();
  final _invoiceEmailController = TextEditingController();

  bool _saveNewAddressToBook = false;
  bool _agreeTerms = true;
  DeliveryZone? _selectedZone;
  PaymentMethod _selectedPayment = PaymentMethod.bankTransfer;
  SavedAddress? _selectedAddress;
  bool _isSubmitting = false;

  void _onAddressTextChanged() {
    if (mounted) setState(() {});
  }

  void _updateState(VoidCallback fn) => setState(fn);

  @override
  void initState() {
    super.initState();
    _cityController.addListener(_onAddressTextChanged);
    _districtController.addListener(_onAddressTextChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authStateProvider).value;
      if (user == null) return;
      ref.read(userProfileProvider(user.uid)).whenData((profile) {
        if (profile == null) return;
        if (_nameController.text.isEmpty && profile.displayName.isNotEmpty) {
          _nameController.text = profile.displayName;
        }
        if (_phoneController.text.isEmpty && profile.phone.isNotEmpty) {
          _phoneController.text = profile.phone;
        }
        if (_invoiceEmailController.text.isEmpty && profile.email.isNotEmpty) {
          _invoiceEmailController.text = profile.email;
        }
      });
    });
  }

  @override
  void dispose() {
    _cityController.removeListener(_onAddressTextChanged);
    _districtController.removeListener(_onAddressTextChanged);
    for (final c in [
      _nameController,
      _phoneController,
      _addressController,
      _cityController,
      _districtController,
      _noteController,
      _taxCodeController,
      _companyNameController,
      _companyAddressController,
      _invoiceEmailController,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _applySavedAddress(SavedAddress addr, List<DeliveryZone> zones) {
    setState(() {
      _selectedAddress = addr;
      if (addr.receiverName.isNotEmpty) _nameController.text = addr.receiverName;
      if (addr.phone.isNotEmpty) _phoneController.text = addr.phone;
      if (addr.city.isNotEmpty) _cityController.text = addr.city;
      if (addr.district.isNotEmpty) _districtController.text = addr.district;
      _addressController.text =
          addr.addressLine.isNotEmpty ? addr.addressLine : addr.fullAddress;

      _selectedZone = DeliveryZone.matchAddress(
        city: addr.city,
        district: addr.district,
        zones: zones,
      );
    });
  }

  Future<void> _showCreateAddressDialog(
    String uid,
    List<DeliveryZone> zones,
  ) async {
    final saved = await showAddressFormDialog(
      context,
      firestore: ref.read(firestoreProvider),
      uid: uid,
      defaultName: _nameController.text,
      defaultPhone: _phoneController.text,
      defaultIsDefault: false,
      title: 'Thêm địa chỉ nhận hàng mới',
      confirmLabel: 'Lưu & Chọn',
      labelFieldTitle: 'Tên gợi nhớ (VD: Nhà riêng, Công ty)',
    );
    if (saved != null && mounted) {
      _applySavedAddress(saved, zones);
      AppFeedback.showSnackBar(context, 'Đã lưu và chọn địa chỉ mới!');
    }
  }

  Future<void> _showAddressSelectionModal(
    List<SavedAddress> addresses,
    List<DeliveryZone> zones,
  ) async {
    final uid = ref.read(authStateProvider).value?.uid ?? '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Sổ địa chỉ nhận hàng',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Divider(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: addresses.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, index) {
                    final addr = addresses[index];
                    final isCurrent = _selectedAddress?.id == addr.id ||
                        (_selectedAddress == null && index == 0);
                    return InkWell(
                      onTap: () {
                        _applySavedAddress(addr, zones);
                        Navigator.of(ctx).pop();
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? AppColors.surfaceLow
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isCurrent
                                ? AppColors.navyPrimary
                                : AppColors.line,
                            width: isCurrent ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Radio<String>(
                              value: addr.id,
                              groupValue:
                                  _selectedAddress?.id ?? addresses.first.id,
                              activeColor: AppColors.navyPrimary,
                              onChanged: (_) {
                                _applySavedAddress(addr, zones);
                                Navigator.of(ctx).pop();
                              },
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        addr.receiverName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                          color: AppColors.onSurface,
                                        ),
                                      ),
                                      Text(
                                        addr.phone,
                                        style: const TextStyle(
                                          color: AppColors.onSurfaceVariant,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (addr.isDefault)
                                        const CustomerBadge(
                                          label: 'MẶC ĐỊNH',
                                          bgColor: AppColors.navyPrimary,
                                          fgColor: Colors.white,
                                          fontSize: 10,
                                          radius: 6,
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    addr.fullAddress,
                                    style: const TextStyle(
                                      fontSize: 13,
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
                  },
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await _showCreateAddressDialog(uid, zones);
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Thêm địa chỉ nhận hàng mới'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navyPrimary,
                    side: const BorderSide(color: AppColors.navyPrimary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handlePlaceOrder({
    required List<CartLine> items,
    required num deliveryFee,
    required num tierDiscount,
    String? voucherCode,
    required String defaultCity,
    required String defaultDistrict,
  }) async {
    final isBuyNowMode =
        GoRouterState.of(context).uri.queryParameters['mode'] == 'buy_now';
    if (!_agreeTerms) {
      AppFeedback.showSnackBar(
        context,
        'Vui lòng đồng ý với Điều khoản và Quy chế của DHHShop',
        isError: true,
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) {
      AppFeedback.showSnackBar(context, 'Vui lòng đăng nhập để đặt hàng');
      context.push('/login');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final orderRepo = ref.read(orderRepositoryProvider);
      final orderId = orderRepo.newOrderId();

      final orderItems = items.map((line) {
        final suffix = line.selectedOptions.isNotEmpty
            ? ' (${line.selectedOptions.values.join(', ')})'
            : '';
        return OrderItem(
          productId: line.productId,
          itemKey: line.cartKey,
          productName:
              (line.product?.name ?? 'Sản phẩm ${line.productId}') + suffix,
          unitPrice: line.unitPrice,
          quantity: line.effectiveQuantity,
        );
      }).toList();

      final city = (_selectedZone?.city.isNotEmpty ?? false)
          ? _selectedZone!.city
          : (_cityController.text.trim().isNotEmpty
              ? _cityController.text.trim()
              : defaultCity);

      final district = (_selectedZone?.district.isNotEmpty ?? false)
          ? _selectedZone!.district
          : (_districtController.text.trim().isNotEmpty
              ? _districtController.text.trim()
              : defaultDistrict);

      final activeTradeIn = ref.read(activeTradeInQuoteProvider);
      final userNote = _noteController.text.trim();
      final combinedNote = activeTradeIn != null
          ? (userNote.isNotEmpty
              ? '${activeTradeIn.toOrderNoteSummary()} | $userNote'
              : activeTradeIn.toOrderNoteSummary())
          : userNote;

      final shipping = ShippingInfo(
        receiverName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        addressLine: _addressController.text.trim(),
        district: district,
        city: city,
        note: combinedNote,
      );

      final invoiceInfo = _requireInvoice
          ? InvoiceInfo(
              required: true,
              taxCode: _taxCodeController.text.trim(),
              companyName: _companyNameController.text.trim(),
              companyAddress: _companyAddressController.text.trim(),
              email: _invoiceEmailController.text.trim(),
            )
          : null;

      await orderRepo.placeOrder(
        orderId: orderId,
        uid: user.uid,
        items: orderItems,
        shipping: shipping,
        paymentMethod: _selectedPayment,
        deliveryFee: deliveryFee,
        discountAmount: tierDiscount,
        voucherCode: voucherCode,
        invoiceInfo: invoiceInfo,
        clearFromCart: !isBuyNowMode,
      );

      if (_saveNewAddressToBook && _selectedAddress == null) {
        try {
          final addrRef = ref
              .read(firestoreProvider)
              .collection('users')
              .doc(user.uid)
              .collection('addresses')
              .doc();
          await addrRef.set(
            SavedAddress(
              id: addrRef.id,
              label: 'Địa chỉ đặt hàng',
              receiverName: shipping.receiverName,
              phone: shipping.phone,
              addressLine: shipping.addressLine,
              district: shipping.district,
              city: shipping.city,
              isDefault: false,
            ).toFirestore(),
          );
        } catch (_) {}
      }

      if (isBuyNowMode) {
        ref.read(buyNowItemProvider.notifier).clear();
      } else {
        for (final line in items) {
          ref.read(cartProvider.notifier).remove(line.cartKey);
        }
      }
      if (voucherCode != null && voucherCode.isNotEmpty) {
        ref.read(selectedVoucherCodeProvider.notifier).select(null);
      }
      if (!mounted) return;
      context.go(
        _selectedPayment == PaymentMethod.bankTransfer
            ? '/qr?orderId=$orderId'
            : '/order-success?orderId=$orderId&method=cod',
      );
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đặt hàng thất bại: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBuyNowMode =
        GoRouterState.of(context).uri.queryParameters['mode'] == 'buy_now';
    final buyNowItem = ref.watch(buyNowItemProvider);
    final cartLinesAsync = ref.watch(cartLinesProvider);
    final selectionAsync = ref.watch(cartSelectionProvider);
    final selectedLines = isBuyNowMode
        ? (buyNowItem != null ? <CartLine>[buyNowItem] : const <CartLine>[])
        : ref.watch(selectedCartLinesProvider);
    final storeSettings = ref.watch(storeSettingsProvider).value;
    final voucherSettings =
        ref.watch(voucherSettingsProvider).value ?? VoucherSettings.defaults();
    final opsSettings =
        ref.watch(operationsSettingsProvider).value ?? OperationsSettings.defaults();
    final zonesAsync = ref.watch(deliveryZonesProvider);

    if (selectedLines.isEmpty &&
        (cartLinesAsync.isLoading || selectionAsync.isLoading)) {
      return const Scaffold(
        backgroundColor: AppColors.canvas,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (selectedLines.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.canvas,
        body: Center(
          child: AppEmptyState(
            icon: Icons.remove_shopping_cart_outlined,
            title: 'Không có sản phẩm nào được chọn',
            subtitle: 'Vui lòng quay lại giỏ hàng và chọn sản phẩm cần mua',
            action: ElevatedButton(
              onPressed: () => context.go('/cart'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navyPrimary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Quay lại Giỏ hàng'),
            ),
          ),
        ),
      );
    }

    if (!opsSettings.allowBankTransfer &&
        _selectedPayment == PaymentMethod.bankTransfer &&
        opsSettings.allowCod) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedPayment == PaymentMethod.bankTransfer) {
          setState(() => _selectedPayment = PaymentMethod.cod);
        }
      });
    } else if (!opsSettings.allowCod &&
        _selectedPayment == PaymentMethod.cod &&
        opsSettings.allowBankTransfer) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedPayment == PaymentMethod.cod) {
          setState(() => _selectedPayment = PaymentMethod.bankTransfer);
        }
      });
    }

    final subtotal = selectedLines.fold<num>(0, (acc, l) => acc + l.lineTotal);
    final loyalty = ref.watch(currentCustomerLoyaltyProvider);
    final tier = loyalty.currentTier;
    final tierDiscount = tier.calculateTierDiscount(subtotal);

    final selectedCode = ref.watch(selectedVoucherCodeProvider);
    final usedVouchers = ref.watch(usedVoucherCodesProvider);
    VoucherItemConfig? activeVoucher;
    if (voucherSettings.enabled && selectedCode != null) {
      for (final v in voucherSettings.items) {
        final codeUpper = v.code.toUpperCase();
        if (v.enabled &&
            codeUpper == selectedCode.toUpperCase() &&
            !usedVouchers.contains(codeUpper)) {
          activeVoucher = v;
          break;
        }
      }
    }
    final voucherDiscount =
        activeVoucher != null ? activeVoucher.calculateDiscount(subtotal) : 0;
    final totalDiscount = (tierDiscount + voucherDiscount) > subtotal
        ? subtotal
        : (tierDiscount + voucherDiscount);

    final outsideFee = (storeSettings != null && storeSettings.deliveryFeeFlat > 0)
        ? storeSettings.deliveryFeeFlat
        : 35000;
    final zonesList = zonesAsync.value ?? const <DeliveryZone>[];
    final activeCity = _selectedAddress?.city ?? _cityController.text;
    final activeDistrict =
        _selectedAddress?.district ?? _districtController.text;

    final matchedAddressZone = _selectedZone ??
        DeliveryZone.matchAddress(
          city: activeCity,
          district: activeDistrict,
          zones: zonesList,
        );

    final deliveryFee = tier.isFreeShipping(subtotal)
        ? 0
        : (matchedAddressZone?.fee ?? outsideFee);
    final netSubtotal =
        (subtotal - totalDiscount) > 0 ? (subtotal - totalDiscount) : 0;
    final total = netSubtotal + deliveryFee;

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 920;
    final isMobile = screenWidth < 600;

    final leftForms = _buildLeftCheckoutColumn(
      zonesAsync: zonesAsync,
      opsSettings: opsSettings,
      tier: tier,
      total: total,
      storeSettings: storeSettings,
    );
    final voucherCard = voucherSettings.enabled
        ? ShopVoucherPickerCard(
            selectedSubtotal: subtotal,
            voucherSettings: voucherSettings,
            keyPrefix: 'checkout',
          )
        : null;
    final summaryCard = _buildSummaryCard(
      items: selectedLines,
      subtotal: subtotal,
      tier: tier,
      tierDiscount: tierDiscount,
      voucherCode: voucherDiscount > 0 ? activeVoucher?.code : null,
      voucherDiscount: voucherDiscount,
      totalDiscount: totalDiscount,
      deliveryFee: deliveryFee,
      total: total,
      storeBankAccountNo: storeSettings?.bankAccountNo ?? '',
      storeBankAccountName: storeSettings?.bankAccountName ?? '',
      showSubmitButton: isWide,
    );

    return Scaffold(
      backgroundColor: AppColors.canvas,
      bottomNavigationBar: isWide
          ? null
          : _buildMobileBottomBar(
              items: selectedLines,
              deliveryFee: deliveryFee,
              totalDiscount: totalDiscount,
              voucherCode: voucherDiscount > 0 ? activeVoucher?.code : null,
              total: total,
            ),
      body: ListView(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isMobile ? 12 : 20,
                  isMobile ? 14 : 24,
                  isMobile ? 12 : 20,
                  32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CheckoutFlowStepper(
                      activeStep: 2,
                      itemCount: selectedLines.length,
                    ),
                    SizedBox(height: isMobile ? 14 : 22),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 7, child: leftForms),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (voucherCard != null) ...[
                                  voucherCard,
                                  const SizedBox(height: 18),
                                ],
                                summaryCard,
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          leftForms,
                          const SizedBox(height: 18),
                          if (voucherCard != null) ...[
                            voucherCard,
                            const SizedBox(height: 18),
                          ],
                          summaryCard,
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const WebFooter(),
        ],
      ),
    );
  }
}
