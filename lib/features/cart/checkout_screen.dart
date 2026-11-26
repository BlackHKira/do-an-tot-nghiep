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
import 'cart_screen.dart';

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

/// Card trắng chuẩn Stitch có vạch accent gradient `#00288E -> #A73A00` ở cạnh trên.
class StitchAccentCard extends StatelessWidget {
  const StitchAccentCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.radius = 16,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 3.5,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.navyPrimary, AppColors.flameBright],
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Thanh tiến trình 3 bước dùng chung cho Checkout, VietQR Payment và Order Success.
class CheckoutFlowStepper extends StatelessWidget {
  const CheckoutFlowStepper({
    super.key,
    required this.activeStep,
    this.itemCount,
    this.isQrPayment = false,
  });

  /// 1: Giỏ hàng, 2: Giao hàng & Thanh toán, 3: Hoàn tất đơn hàng.
  final int activeStep;
  final int? itemCount;
  final bool isQrPayment;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 560;
    final step1Sub = itemCount != null
        ? 'Đã xác nhận $itemCount món'
        : 'Đã kiểm tra giỏ hàng';
    final step2Sub = activeStep > 2
        ? 'Đã xác nhận'
        : (isQrPayment ? '• Chờ quét mã VietQR' : '• Đang xử lý');
    final step3Sub = activeStep >= 3 ? 'Đã hoàn tất' : 'Biên nhận & Bảo hành';

    Widget stepNode({
      required int step,
      required String title,
      required String subtitle,
      required IconData activeIcon,
    }) {
      final isDone = activeStep > step || (step == 3 && activeStep == 3);
      final isActive = activeStep == step && step != 3;

      final Color ringBg = isDone
          ? AppColors.navyPrimary.withValues(alpha: 0.1)
          : (isActive ? AppColors.flameSoft : Colors.transparent);
      final Color circleBg = isDone
          ? (step == 3 ? AppColors.emerald : AppColors.navyPrimary)
          : (isActive ? AppColors.flame : AppColors.surfaceLow);
      final Color iconColor =
          (isDone || isActive) ? Colors.white : AppColors.outline;
      final Color titleColor = isDone
          ? (step == 3 ? AppColors.emerald : AppColors.navyPrimary)
          : (isActive ? AppColors.flame : AppColors.onSurfaceVariant);

      return Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: isCompact ? 38 : 44,
              height: isCompact ? 38 : 44,
              decoration: BoxDecoration(
                color: ringBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Container(
                width: isCompact ? 30 : 34,
                height: isCompact ? 30 : 34,
                decoration: BoxDecoration(
                  color: circleBg,
                  shape: BoxShape.circle,
                  border: (!isDone && !isActive)
                      ? Border.all(color: AppColors.surfaceHigh)
                      : null,
                ),
                child: Icon(
                  isDone ? Icons.check_rounded : activeIcon,
                  size: isCompact ? 16 : 18,
                  color: iconColor,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isCompact ? 11.5 : 13,
                fontWeight: FontWeight.w800,
                color: titleColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isCompact ? 10 : 11.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? AppColors.flame : AppColors.outline,
              ),
            ),
          ],
        ),
      );
    }

    Widget connector(bool reached) => SizedBox(
          width: isCompact ? 20 : 68,
          child: Padding(
            padding: EdgeInsets.only(bottom: isCompact ? 34 : 38),
            child: Container(
              height: 3,
              decoration: BoxDecoration(
                color: reached ? AppColors.navyPrimary : AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        );

    return CustomerCard(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 10 : 28,
        vertical: isCompact ? 14 : 18,
      ),
      radius: 16,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          stepNode(
            step: 1,
            title: '1. Giỏ hàng',
            subtitle: step1Sub,
            activeIcon: Icons.shopping_cart_outlined,
          ),
          connector(activeStep >= 2),
          stepNode(
            step: 2,
            title: isCompact
                ? '2. Giao & TT'
                : '2. Giao hàng & Thanh toán',
            subtitle: step2Sub,
            activeIcon: isQrPayment
                ? Icons.qr_code_2_rounded
                : Icons.local_shipping_outlined,
          ),
          connector(activeStep >= 3),
          stepNode(
            step: 3,
            title: isCompact ? '3. Hoàn tất' : '3. Hoàn tất đơn hàng',
            subtitle: step3Sub,
            activeIcon: Icons.verified_outlined,
          ),
        ],
      ),
    );
  }
}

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
                          Expanded(flex: 5, child: summaryCard),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          leftForms,
                          const SizedBox(height: 18),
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

  Widget _cardHeader({
    required IconData icon,
    required String title,
    Widget? trailing,
    bool wrapTrailing = false,
  }) {
    final iconBox = Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 19, color: AppColors.navyPrimary),
    );
    final titleText = Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppColors.onSurface,
      ),
    );

    if (wrapTrailing && trailing != null) {
      return SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconBox,
                const SizedBox(width: 12),
                Flexible(child: titleText),
              ],
            ),
            trailing,
          ],
        ),
      );
    }

    return Row(
      children: [
        iconBox,
        const SizedBox(width: 12),
        Expanded(child: titleText),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing,
        ],
      ],
    );
  }

  InputDecoration _stitchInputDecoration({
    required String label,
    String? hint,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon != null
          ? Icon(icon, size: 19, color: AppColors.navyPrimary)
          : null,
      filled: true,
      fillColor: AppColors.surfaceLow,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.surfaceHigh),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.surfaceHigh),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.navyPrimary, width: 1.5),
      ),
    );
  }

  Widget _vatField({
    required TextEditingController controller,
    required String label,
    String? hint,
    TextInputType? keyboardType,
    required String emptyMessage,
    String? Function(String trimmed)? extraCheck,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: _stitchInputDecoration(label: label, hint: hint),
      validator: (v) {
        if (!_requireInvoice) return null;
        final trimmed = v?.trim() ?? '';
        if (trimmed.isEmpty) return emptyMessage;
        return extraCheck?.call(trimmed);
      },
    );
  }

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
                      onChanged: (val) => setState(() => _requireInvoice = val),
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
                    onChanged: (val) => setState(() => _agreeTerms = val ?? true),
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

  Widget _buildSavedAddressRadioCard({
    required SavedAddress addr,
    required CustomerTier tier,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surfaceLow : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.navyPrimary : AppColors.line,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: isSelected ? AppColors.navyPrimary : AppColors.outline,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              addr.receiverName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: AppColors.onSurface,
                              ),
                            ),
                            Text(
                              '• ${addr.phone}',
                              style: const TextStyle(
                                color: AppColors.navyPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            if (tier != CustomerTier.newbie)
                              CustomerBadge(
                                label: tier.label,
                                bgColor: AppColors.flameSoft,
                                fgColor: AppColors.flame,
                                fontSize: 10.5,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                              ),
                          ],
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
                            horizontal: 8,
                            vertical: 3,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    addr.fullAddress,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.onSurfaceVariant,
                      height: 1.4,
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
          onLocationChanged: () => setState(() => _selectedZone = null),
        ),
        const SizedBox(height: 8),
        Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            activeColor: AppColors.navyPrimary,
            value: _saveNewAddressToBook,
            onChanged: (val) =>
                setState(() => _saveNewAddressToBook = val ?? false),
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
      onTap: () => setState(() => _selectedPayment = method),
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
                if (val != null) setState(() => _selectedPayment = val);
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

  Widget _buildVietQrInlinePreviewCard({
    required num total,
    required StoreSettings? storeSettings,
  }) {
    final bankBin = (storeSettings?.bankBin.isNotEmpty ?? false)
        ? storeSettings!.bankBin
        : '970436';
    final bankAccountNo = (storeSettings?.bankAccountNo.isNotEmpty ?? false)
        ? storeSettings!.bankAccountNo
        : '0000000000';
    final bankAccountName = (storeSettings?.bankAccountName.isNotEmpty ?? false)
        ? storeSettings!.bankAccountName
        : 'DHHSHOP SMART ELECTRONICS';

    final qrUrl = VietQrHelper.buildQuickLink(
      bankBin: bankBin,
      bankAccountNo: bankAccountNo,
      amount: total,
      content: 'DHHTHANHTOAN',
      accountName: bankAccountName,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryFixed),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                size: 20,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Mã thanh toán VietQR (Napas 247)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const CustomerBadge(
                label: 'MIỄN PHÍ GD',
                bgColor: AppColors.emeraldBg,
                fgColor: AppColors.emerald,
                fontSize: 10.5,
                padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 420;
              final qrWidget = Container(
                width: isCompact ? 140 : 160,
                height: isCompact ? 170 : 190,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                  boxShadow: AppTokens.cardShadows,
                ),
                child: Image.network(
                  qrUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Icon(Icons.qr_code_2_rounded, size: 48, color: AppColors.outline),
                  ),
                ),
              );

              final infoWidget = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    runSpacing: 2,
                    children: [
                      const Text(
                        'Số tiền: ',
                        style: TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant),
                      ),
                      Text(
                        formatPrice(total),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.flame,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Chủ TK: $bankAccountName',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'STK: $bankAccountNo',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: bankAccountNo));
                          AppFeedback.showSnackBar(context, 'Đã sao chép STK: $bankAccountNo');
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.copy_rounded, size: 12, color: AppColors.navyPrimary),
                              SizedBox(width: 3),
                              Text('Copy', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.navyPrimary)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Quý khách có thể quét mã QR bằng app ngân hàng bất kỳ. Sau khi bấm "Đặt hàng", mã thanh toán kèm mã đơn hàng chính thức sẽ được kích hoạt.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.outline,
                      height: 1.35,
                    ),
                  ),
                ],
              );

              if (isCompact) {
                return Column(
                  children: [
                    Center(child: qrWidget),
                    const SizedBox(height: 12),
                    infoWidget,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  qrWidget,
                  const SizedBox(width: 14),
                  Expanded(child: infoWidget),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required List<CartLine> items,
    required num subtotal,
    required CustomerTier tier,
    required num tierDiscount,
    required String? voucherCode,
    required num voucherDiscount,
    required num totalDiscount,
    required num deliveryFee,
    required num total,
    required String storeBankAccountNo,
    required String storeBankAccountName,
    bool showSubmitButton = true,
  }) {
    return StitchAccentCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                size: 20,
                color: AppColors.flame,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Tóm tắt đơn hàng',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              CustomerBadge(
                label: '${items.length} mặt hàng',
                bgColor: AppColors.primaryFixed,
                fgColor: AppColors.navyPrimary,
                fontSize: 11.5,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              ),
            ],
          ),
          const Divider(height: 22),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 16),
              itemBuilder: (context, idx) {
                final line = items[idx];
                final p = line.product;
                return Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.surfaceHigh),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: p != null
                            ? ProductImage(
                                product: p,
                                customImageData: line.customImageData,
                              )
                            : AppProductImage(
                                image: line.customImageData,
                                width: 44,
                                height: 44,
                              ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p?.name ?? line.productId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          if (line.selectedOptions.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              line.selectedOptionsSummary,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.navyPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 2),
                          Text(
                            'SL: ${line.effectiveQuantity} × ${formatPrice(line.unitPrice)}',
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
                      formatPrice(line.lineTotal),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 22),
          CustomerKVRow(
            label: 'Tiền hàng',
            value: formatPrice(subtotal),
            labelStyle: const TextStyle(color: AppColors.onSurfaceVariant),
            valueStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          if (tier != CustomerTier.newbie)
            CustomerKVRow(
              label: 'Ưu đãi ${tier.label} (-${tier.formattedDiscountPercent})',
              value: tierDiscount > 0 ? '-${formatPrice(tierDiscount)}' : '0₫',
              labelStyle: TextStyle(
                color: tier.color,
                fontWeight: FontWeight.w600,
              ),
              valueStyle: TextStyle(
                color: tier.color,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (voucherDiscount > 0 && voucherCode != null)
            CustomerKVRow(
              label: 'Voucher ($voucherCode)',
              value: '-${formatPrice(voucherDiscount)}',
              labelStyle: const TextStyle(
                color: AppColors.emerald,
                fontWeight: FontWeight.w600,
              ),
              valueStyle: const TextStyle(
                color: AppColors.emerald,
                fontWeight: FontWeight.w700,
              ),
            ),
          CustomerKVRow(
            label: 'Phí vận chuyển',
            value: deliveryFee == 0
                ? (tier.freeShipThreshold == 0
                    ? 'Miễn phí (${tier.label})'
                    : 'Miễn phí')
                : formatPrice(deliveryFee),
            labelStyle: const TextStyle(color: AppColors.onSurfaceVariant),
            valueStyle: TextStyle(
              fontWeight: FontWeight.w700,
              color: deliveryFee == 0
                  ? AppColors.emerald
                  : AppColors.onSurface,
            ),
          ),
          const Divider(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tổng thanh toán',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatPrice(total),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.flame,
                ),
              ),
            ],
          ),
          if (_selectedPayment == PaymentMethod.bankTransfer) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.flameSoft.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.flame.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 18,
                    color: AppColors.flame,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      storeBankAccountNo.isNotEmpty
                          ? 'Cổng VietQR EMVCo (${storeBankAccountName.isNotEmpty ? storeBankAccountName : 'DHHShop'} • STK $storeBankAccountNo) sẽ sinh mã QR động ngay ở bước tiếp theo.'
                          : 'Hệ thống sẽ tự động sinh mã VietQR EMVCo kèm nội dung chuyển khoản chuẩn ở bước tiếp theo.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.onFlameSoft,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (showSubmitButton) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: _buildPlaceOrderButton(
                items: items,
                deliveryFee: deliveryFee,
                totalDiscount: totalDiscount,
                voucherCode: voucherCode,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPlaceOrderButton({
    required List<CartLine> items,
    required num deliveryFee,
    required num totalDiscount,
    String? voucherCode,
  }) {
    return ElevatedButton(
      onPressed: _isSubmitting || !_agreeTerms
          ? null
          : () => _handlePlaceOrder(
                items: items,
                deliveryFee: deliveryFee,
                tierDiscount: totalDiscount,
                voucherCode: voucherCode,
                defaultCity: _selectedZone?.city ?? 'Hà Nội',
                defaultDistrict: _selectedZone?.district ?? 'Địa chỉ khách',
              ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.flame,
        disabledBackgroundColor: AppColors.line2,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: _isSubmitting
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(
              _selectedPayment == PaymentMethod.bankTransfer
                  ? 'Xác nhận & Thanh toán VietQR →'
                  : 'Xác nhận đặt hàng (COD) →',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
    );
  }

  Widget _buildMobileBottomBar({
    required List<CartLine> items,
    required num deliveryFee,
    required num totalDiscount,
    String? voucherCode,
    required num total,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.line)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tổng thanh toán',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      formatPrice(total),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.flame,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 6,
                child: SizedBox(
                  height: 44,
                  child: _buildPlaceOrderButton(
                    items: items,
                    deliveryFee: deliveryFee,
                    totalDiscount: totalDiscount,
                    voucherCode: voucherCode,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
