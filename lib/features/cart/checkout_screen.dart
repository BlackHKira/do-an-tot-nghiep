// lib/features/cart/checkout_screen.dart
// Màn Đặt hàng (Checkout) — Form nhận hàng, sổ địa chỉ, ghi chú, hoá đơn VAT và thanh toán.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_product_image.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../../repositories/order_repository.dart';
import '../account/account_screen.dart';
import '../account/address_form.dart';
import '../catalog/catalog_providers.dart';
import '../catalog/widgets/product_card.dart';
import '../orders/order_providers.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'cart_controller.dart';
import 'cart_screen.dart';

const _kServicePromises = [
  (
    Icons.verified_outlined,
    AppColors.okDark,
    '100% Linh kiện & Thiết bị điện tử chính hãng',
  ),
  (
    Icons.inventory_2_outlined,
    AppColors.brand600,
    'Đồng kiểm khi nhận hàng — Được mở kiểm tra cùng shipper',
  ),
  (
    Icons.published_with_changes_outlined,
    Color(0xFFEA580C),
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
  PaymentMethod _selectedPayment = PaymentMethod.cod;
  SavedAddress? _selectedAddress;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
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

      _selectedZone = zones.cast<DeliveryZone?>().firstWhere(
            (z) =>
                z != null &&
                z.city.toLowerCase() == addr.city.toLowerCase() &&
                z.district.toLowerCase() == addr.district.toLowerCase(),
            orElse: () => null,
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
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isCurrent ? AppColors.brand50 : AppColors.bg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isCurrent ? AppColors.brand600 : AppColors.line,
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
                              activeColor: AppColors.brand600,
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
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        addr.phone,
                                        style: const TextStyle(
                                          color: AppColors.ink3,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (addr.isDefault)
                                        const CustomerBadge(
                                          label: 'Mặc định',
                                          bgColor: AppColors.okLight,
                                          borderColor: Color(0xFF86EFAC),
                                          fgColor: AppColors.okDark,
                                          fontSize: 10,
                                          radius: 4,
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    addr.fullAddress,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.ink2,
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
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
    required String defaultCity,
    required String defaultDistrict,
  }) async {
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

      final shipping = ShippingInfo(
        receiverName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        addressLine: _addressController.text.trim(),
        district: district,
        city: city,
        note: _noteController.text.trim(),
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
        invoiceInfo: invoiceInfo,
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

      for (final line in items) {
        ref.read(cartProvider.notifier).remove(line.cartKey);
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
    final selectedLines = ref.watch(selectedCartLinesProvider);
    final storeSettings = ref.watch(storeSettingsProvider).value;
    final zonesAsync = ref.watch(deliveryZonesProvider);

    if (selectedLines.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(title: const Text('Thanh toán')),
        body: Center(
          child: AppEmptyState(
            icon: Icons.remove_shopping_cart_outlined,
            title: 'Không có sản phẩm nào được chọn',
            subtitle: 'Vui lòng quay lại giỏ hàng và chọn sản phẩm cần mua',
            action: ElevatedButton(
              onPressed: () => context.go('/cart'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand600,
                foregroundColor: Colors.white,
              ),
              child: const Text('Quay lại Giỏ hàng'),
            ),
          ),
        ),
      );
    }

    final subtotal = selectedLines.fold<num>(0, (acc, l) => acc + l.lineTotal);
    final tier = ref.watch(currentCustomerLoyaltyProvider).currentTier;
    final tierDiscount = tier.calculateTierDiscount(subtotal);
    final activeVoucher = findShopVoucherByCode(ref.watch(selectedVoucherCodeProvider));
    final voucherDiscount =
        activeVoucher != null ? activeVoucher.calculateDiscount(subtotal) : 0;
    final totalDiscount = (tierDiscount + voucherDiscount) > subtotal
        ? subtotal
        : (tierDiscount + voucherDiscount);

    final fallbackFee = storeSettings?.deliveryFeeFlat ?? 30000;
    final deliveryFee =
        tier.isFreeShipping(subtotal) ? 0 : (_selectedZone?.fee ?? fallbackFee);
    final netSubtotal =
        (subtotal - totalDiscount) > 0 ? (subtotal - totalDiscount) : 0;
    final total = netSubtotal + deliveryFee;

    final isWide = MediaQuery.of(context).size.width >= 920;
    final formCard = _buildFormCard(zonesAsync);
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
      showSubmitButton: isWide,
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Xác nhận đặt hàng & Thanh toán'),
        elevation: 0.5,
      ),
      bottomNavigationBar: isWide
          ? null
          : _buildMobileBottomBar(
              items: selectedLines,
              deliveryFee: deliveryFee,
              totalDiscount: totalDiscount,
              total: total,
            ),
      body: ListView(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: formCard),
                          const SizedBox(width: 24),
                          Expanded(flex: 5, child: summaryCard),
                        ],
                      )
                    : Column(
                        children: [
                          formCard,
                          const SizedBox(height: 20),
                          summaryCard,
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 40),
          const WebFooter(),
        ],
      ),
    );
  }

  Widget _sectionHeader(IconData icon, String title) => Row(
        children: [
          Icon(icon, color: AppColors.brand600),
          const SizedBox(width: 8),
          Text(title,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      );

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
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      validator: (v) {
        if (!_requireInvoice) return null;
        final trimmed = v?.trim() ?? '';
        if (trimmed.isEmpty) return emptyMessage;
        return extraCheck?.call(trimmed);
      },
    );
  }

  Widget _buildFormCard(AsyncValue<List<DeliveryZone>> zonesAsync) {
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final addressesAsync = uid.isNotEmpty
        ? ref.watch(userAddressesProvider(uid))
        : const AsyncValue.data(<SavedAddress>[]);
    final zones = zonesAsync.value ?? const <DeliveryZone>[];

    return CustomerCard(
      padding: const EdgeInsets.all(22),
      radius: 14,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(Icons.location_on_outlined, 'Địa chỉ nhận hàng'),
            const Divider(height: 20),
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
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.bg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    _nameController.text.isNotEmpty
                                        ? _nameController.text
                                        : 'Chưa có tên',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _phoneController.text,
                                    style: const TextStyle(
                                      color: AppColors.ink3,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  if (_selectedAddress != null) ...[
                                    const SizedBox(width: 8),
                                    CustomerBadge(
                                      label: _selectedAddress!.label,
                                      bgColor: AppColors.brand50,
                                      borderColor: AppColors.brand200,
                                      fgColor: AppColors.brand600,
                                      fontWeight: FontWeight.w600,
                                      radius: 4,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                    ),
                                  ],
                                ],
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    _showAddressSelectionModal(addresses, zones),
                                icon: const Icon(Icons.edit_location_alt_outlined,
                                    size: 16),
                                label: const Text('Thay đổi'),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _addressController.text.isNotEmpty
                                ? _addressController.text
                                : 'Vui lòng chọn hoặc cập nhật địa chỉ giao hàng',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.ink2,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                );
              },
              orElse: _buildManualAddressInputs,
            ),
            zonesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const SizedBox.shrink(),
              data: (zones) {
                if (zones.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: DropdownButtonFormField<DeliveryZone>(
                    value: _selectedZone,
                    decoration: const InputDecoration(
                      labelText: 'Khu vực giao hàng (Cập nhật phí vận chuyển)',
                      prefixIcon: Icon(Icons.location_city_outlined, size: 20),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<DeliveryZone>(
                        value: null,
                        child: Text('Khu vực tiêu chuẩn (Toàn quốc)'),
                      ),
                      ...zones.map(
                        (z) => DropdownMenuItem(
                          value: z,
                          child: Text('${z.label} (+${formatPrice(z.fee)})'),
                        ),
                      ),
                    ],
                    onChanged: (val) => setState(() => _selectedZone = val),
                  ),
                );
              },
            ),
            TextFormField(
              controller: _noteController,
              maxLines: 2,
              maxLength: 250,
              decoration: const InputDecoration(
                labelText: 'Lời nhắn / Ghi chú cho Shop (tuỳ chọn)',
                hintText:
                    'Ví dụ: Giao giờ hành chính, gọi trước khi đến 15 phút, test kỹ chân socket giúp mình...',
                prefixIcon: Icon(Icons.note_alt_outlined, size: 20),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color:
                      _requireInvoice ? AppColors.brand600 : AppColors.line,
                ),
              ),
              child: Column(
                children: [
                  CheckboxListTile(
                    value: _requireInvoice,
                    onChanged: (val) =>
                        setState(() => _requireInvoice = val ?? false),
                    title: const Text(
                      'Yêu cầu xuất hoá đơn điện tử (VAT / GTGT)',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Dành cho công ty, doanh nghiệp hoặc cá nhân cần quyết toán',
                      style: TextStyle(fontSize: 12, color: AppColors.ink3),
                    ),
                    secondary: const Icon(Icons.receipt_long_outlined,
                        color: AppColors.brand600),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  if (_requireInvoice) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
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
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            _sectionHeader(Icons.payment_outlined, 'Phương thức thanh toán'),
            const Divider(height: 24),
            _buildPaymentOption(
              method: PaymentMethod.cod,
              title: 'Thanh toán tiền mặt khi nhận hàng (COD)',
              subtitle:
                  'Kiểm tra hàng và thanh toán trực tiếp cho nhân viên giao hàng',
              icon: Icons.money,
            ),
            const SizedBox(height: 10),
            _buildPaymentOption(
              method: PaymentMethod.bankTransfer,
              title: 'Chuyển khoản VietQR (Ngân hàng / Ví điện tử)',
              subtitle:
                  'Quét mã QR tự động điền số tiền và nội dung chuyển khoản 24/7',
              icon: Icons.qr_code_scanner,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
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
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _agreeTerms,
              onChanged: (val) => setState(() => _agreeTerms = val ?? true),
              title: const Text(
                'Tôi đồng ý với Quy chế hoạt động và Chính sách bảo hành của DHHShop',
                style: TextStyle(fontSize: 13, color: AppColors.ink2),
              ),
              controlAffinity: ListTileControlAffinity.leading,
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
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _saveNewAddressToBook,
          onChanged: (val) =>
              setState(() => _saveNewAddressToBook = val ?? false),
          title: const Text(
            'Lưu địa chỉ này vào Sổ địa chỉ để dùng cho các đơn hàng sau',
            style: TextStyle(fontSize: 12.5),
          ),
          controlAffinity: ListTileControlAffinity.leading,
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
  }) {
    final isSelected = _selectedPayment == method;
    return InkWell(
      onTap: () => setState(() => _selectedPayment = method),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.brand50 : Colors.white,
          border: Border.all(
            color: isSelected ? AppColors.brand600 : AppColors.line,
            width: isSelected ? 1.5 : 1.0,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Radio<PaymentMethod>(
              value: method,
              groupValue: _selectedPayment,
              activeColor: AppColors.brand600,
              onChanged: (val) {
                if (val != null) setState(() => _selectedPayment = val);
              },
            ),
            Icon(icon,
                color: isSelected ? AppColors.brand600 : AppColors.ink3),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: isSelected ? AppColors.brand600 : AppColors.ink1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style:
                          const TextStyle(fontSize: 12, color: AppColors.ink3)),
                ],
              ),
            ),
          ],
        ),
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
    bool showSubmitButton = true,
  }) {
    return CustomerCard(
      padding: const EdgeInsets.all(22),
      radius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Tóm tắt đơn hàng',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${items.length} mặt hàng',
                  style: const TextStyle(
                    color: AppColors.ink2,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 16),
              itemBuilder: (context, idx) {
                final line = items[idx];
                final p = line.product;
                return Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: p != null
                            ? ProductImage(
                                product: p,
                                customImageData: line.customImageData,
                              )
                            : AppProductImage(
                                image: line.customImageData,
                                width: 48,
                                height: 48,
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
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (line.selectedOptions.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(
                              line.selectedOptionsSummary,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.ink2,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                          const SizedBox(height: 2),
                          Text(
                            'SL: ${line.effectiveQuantity} × ${formatPrice(line.unitPrice)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.ink3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatPrice(line.lineTotal),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                        color: AppColors.ink1,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 24),
          CustomerKVRow(
            label: 'Tiền hàng',
            value: formatPrice(subtotal),
            labelStyle: const TextStyle(color: AppColors.ink3),
            valueStyle: const TextStyle(fontWeight: FontWeight.w600),
            padding: const EdgeInsets.symmetric(vertical: 4),
          ),
          if (tier != CustomerTier.newbie)
            CustomerKVRow(
              label: 'Ưu đãi ${tier.label} (-${tier.formattedDiscountPercent})',
              value: tierDiscount > 0 ? '-${formatPrice(tierDiscount)}' : '0₫',
              labelStyle: TextStyle(color: tier.color, fontWeight: FontWeight.w600),
              valueStyle: TextStyle(color: tier.color, fontWeight: FontWeight.w700),
              padding: const EdgeInsets.symmetric(vertical: 4),
            ),
          if (voucherDiscount > 0 && voucherCode != null)
            CustomerKVRow(
              label: 'Voucher ($voucherCode)',
              value: '-${formatPrice(voucherDiscount)}',
              labelStyle: const TextStyle(
                  color: AppColors.okDark, fontWeight: FontWeight.w600),
              valueStyle: const TextStyle(
                  color: AppColors.okDark, fontWeight: FontWeight.w700),
              padding: const EdgeInsets.symmetric(vertical: 4),
            ),
          CustomerKVRow(
            label: 'Phí vận chuyển',
            value: deliveryFee == 0
                ? (tier.freeShipThreshold == 0
                    ? 'Miễn phí (${tier.label})'
                    : 'Miễn phí')
                : formatPrice(deliveryFee),
            labelStyle: const TextStyle(color: AppColors.ink3),
            valueStyle: TextStyle(
              fontWeight: FontWeight.w600,
              color: deliveryFee == 0 ? AppColors.okDark : AppColors.ink1,
            ),
            padding: const EdgeInsets.symmetric(vertical: 4),
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tổng thanh toán',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              Text(
                formatPrice(total),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.errDark,
                ),
              ),
            ],
          ),
          if (showSubmitButton) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: _buildPlaceOrderButton(
                items: items,
                deliveryFee: deliveryFee,
                totalDiscount: totalDiscount,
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
  }) {
    return ElevatedButton(
      onPressed: _isSubmitting || !_agreeTerms
          ? null
          : () => _handlePlaceOrder(
                items: items,
                deliveryFee: deliveryFee,
                tierDiscount: totalDiscount,
                defaultCity: _selectedZone?.city ?? 'Hà Nội',
                defaultDistrict: _selectedZone?.district ?? 'Địa chỉ khách',
              ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.brand600,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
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
                  ? 'Tiếp tục thanh toán VietQR'
                  : 'Xác nhận đặt hàng (COD)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
    );
  }

  Widget _buildMobileBottomBar({
    required List<CartLine> items,
    required num deliveryFee,
    required num totalDiscount,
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
                      style: TextStyle(fontSize: 11, color: AppColors.ink3),
                    ),
                    Text(
                      formatPrice(total),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.errDark,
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
