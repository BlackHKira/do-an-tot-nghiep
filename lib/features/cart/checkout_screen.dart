// lib/features/cart/checkout_screen.dart
// Màn Đặt hàng (Checkout) — Form nhận hàng, sổ địa chỉ nhận hàng (Address Book),
// ghi chú cho người bán, xuất hoá đơn VAT, cam kết dịch vụ và đặt hàng.

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../repositories/order_repository.dart';
import '../account/account_screen.dart';
import '../catalog/catalog_providers.dart';
import '../catalog/widgets/product_card.dart';
import '../orders/order_providers.dart';
import '../shell/web_footer.dart';
import 'cart_controller.dart';
import 'cart_screen.dart';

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

  // Yêu cầu xuất hoá đơn GTGT (VAT)
  bool _requireInvoice = false;
  final _taxCodeController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _companyAddressController = TextEditingController();
  final _invoiceEmailController = TextEditingController();

  // Lưu địa chỉ mới vào sổ địa chỉ
  bool _saveNewAddressToBook = false;

  // Điều khoản mua hàng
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
      if (user != null) {
        final profileAsync = ref.read(userProfileProvider(user.uid));
        profileAsync.whenData((profile) {
          if (profile != null) {
            if (_nameController.text.isEmpty && profile.displayName.isNotEmpty) {
              _nameController.text = profile.displayName;
            }
            if (_phoneController.text.isEmpty && profile.phone.isNotEmpty) {
              _phoneController.text = profile.phone;
            }
            if (_invoiceEmailController.text.isEmpty && profile.email.isNotEmpty) {
              _invoiceEmailController.text = profile.email;
            }
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _districtController.dispose();
    _noteController.dispose();
    _taxCodeController.dispose();
    _companyNameController.dispose();
    _companyAddressController.dispose();
    _invoiceEmailController.dispose();
    super.dispose();
  }

  void _applySavedAddress(SavedAddress addr, List<DeliveryZone> zones) {
    setState(() {
      _selectedAddress = addr;
      if (addr.receiverName.isNotEmpty) {
        _nameController.text = addr.receiverName;
      }
      if (addr.phone.isNotEmpty) {
        _phoneController.text = addr.phone;
      }
      if (addr.city.isNotEmpty) {
        _cityController.text = addr.city;
      }
      if (addr.district.isNotEmpty) {
        _districtController.text = addr.district;
      }
      _addressController.text = addr.addressLine.isNotEmpty
          ? addr.addressLine
          : addr.fullAddress;

      // Tìm khu vực giao hàng tương ứng để tính phí ship
      _selectedZone = null;
      for (final z in zones) {
        if (z.city.toLowerCase() == addr.city.toLowerCase() &&
            z.district.toLowerCase() == addr.district.toLowerCase()) {
          _selectedZone = z;
          break;
        }
      }
    });
  }

  Future<void> _showAddressSelectionModal(
    List<SavedAddress> addresses,
    List<DeliveryZone> zones,
  ) async {
    final uid = ref.read(authStateProvider).value?.uid ?? '';
    await showModalBottomSheet(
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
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
                          color: isCurrent
                              ? const Color(0xFFEFF6FF)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isCurrent
                                ? AppColors.brand600
                                : const Color(0xFFE2E8F0),
                            width: isCurrent ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Radio<String>(
                              value: addr.id,
                              groupValue: _selectedAddress?.id ?? addresses.first.id,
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
                                  Row(
                                    children: [
                                      Text(
                                        addr.receiverName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        addr.phone,
                                        style: const TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (addr.isDefault) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCFCE7),
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(
                                              color: const Color(0xFF86EFAC),
                                            ),
                                          ),
                                          child: const Text(
                                            'Mặc định',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF16A34A),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    addr.fullAddress,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF334155),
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

  Future<void> _showCreateAddressDialog(
    String uid,
    List<DeliveryZone> zones,
  ) async {
    final labelCtrl = TextEditingController(text: 'Nhà riêng');
    final nameCtrl = TextEditingController(text: _nameController.text);
    final phoneCtrl = TextEditingController(text: _phoneController.text);
    final cityCtrl = TextEditingController(text: 'Hà Nội');
    final districtCtrl = TextEditingController();
    final lineCtrl = TextEditingController();
    bool isDefault = false;
    final dialogFormKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Thêm địa chỉ nhận hàng mới'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              child: Form(
                key: dialogFormKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: labelCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tên gợi nhớ (VD: Nhà riêng, Công ty)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Họ và tên người nhận *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Vui lòng nhập tên người nhận'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Số điện thoại *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) => (v == null || v.trim().length < 9)
                          ? 'Số điện thoại không hợp lệ'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: cityCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Tỉnh / Thành phố *',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Vui lòng nhập Tỉnh/TP'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: districtCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Quận / Huyện *',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Vui lòng nhập Quận/Huyện'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: lineCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Địa chỉ cụ thể (Số nhà, đường...) *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Vui lòng nhập số nhà, tên đường'
                          : null,
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: isDefault,
                      onChanged: (val) =>
                          setDialogState(() => isDefault = val ?? false),
                      title: const Text('Đặt làm địa chỉ mặc định',
                          style: TextStyle(fontSize: 13)),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Huỷ'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!dialogFormKey.currentState!.validate()) return;
                try {
                  final newAddrDoc = ref
                      .read(firestoreProvider)
                      .collection('users')
                      .doc(uid)
                      .collection('addresses')
                      .doc();

                  final newAddr = SavedAddress(
                    id: newAddrDoc.id,
                    label: labelCtrl.text.trim().isEmpty
                        ? 'Nhà riêng'
                        : labelCtrl.text.trim(),
                    receiverName: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    city: cityCtrl.text.trim(),
                    district: districtCtrl.text.trim(),
                    addressLine: lineCtrl.text.trim(),
                    isDefault: isDefault,
                  );

                  await newAddrDoc.set(newAddr.toFirestore());

                  if (!mounted) return;
                  _applySavedAddress(newAddr, zones);
                  Navigator.of(ctx).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đã lưu và chọn địa chỉ mới!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Lỗi lưu địa chỉ: $e')),
                  );
                }
              },
              child: const Text('Lưu & Chọn'),
            ),
          ],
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng đồng ý với Điều khoản và Quy chế của DHHShop'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng đăng nhập để đặt hàng')),
      );
      context.push('/login');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final orderRepo = ref.read(orderRepositoryProvider);
      final orderId = orderRepo.newOrderId();

      final orderItems = items.map((line) {
        final variantSuffix = line.selectedOptions.isNotEmpty
            ? ' (${line.selectedOptions.values.join(', ')})'
            : '';
        return OrderItem(
          productId: line.productId,
          itemKey: line.cartKey,
          productName: (line.product?.name ?? 'Sản phẩm ${line.productId}') +
              variantSuffix,
          unitPrice: line.unitPrice,
          quantity: line.effectiveQuantity,
        );
      }).toList();

      final city = _selectedZone?.city.isNotEmpty ?? false
          ? _selectedZone!.city
          : (_cityController.text.trim().isNotEmpty
              ? _cityController.text.trim()
              : defaultCity);

      final district = _selectedZone?.district.isNotEmpty ?? false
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

      // Nếu khách chọn lưu địa chỉ mới vào sổ địa chỉ
      if (_saveNewAddressToBook && _selectedAddress == null) {
        try {
          final addrRef = ref
              .read(firestoreProvider)
              .collection('users')
              .doc(user.uid)
              .collection('addresses')
              .doc();
          await addrRef.set({
            'label': 'Địa chỉ đặt hàng',
            'receiver_name': shipping.receiverName,
            'phone': shipping.phone,
            'address_line': shipping.addressLine,
            'district': shipping.district,
            'city': shipping.city,
            'is_default': false,
            'updated_at': FieldValue.serverTimestamp(),
          });
        } catch (_) {}
      }

      // Xoá các món vừa mua khỏi cart local Notifier
      for (final line in items) {
        ref.read(cartProvider.notifier).remove(line.cartKey);
      }

      if (!mounted) return;

      if (_selectedPayment == PaymentMethod.bankTransfer) {
        context.go('/qr?orderId=$orderId');
      } else {
        context.go('/order-success?orderId=$orderId&method=cod');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đặt hàng thất bại: $e'),
          backgroundColor: const Color(0xFFB91C1C),
        ),
      );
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
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(title: const Text('Thanh toán')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.remove_shopping_cart_outlined,
                size: 64,
                color: Color(0xFF94A3B8),
              ),
              const SizedBox(height: 16),
              const Text(
                'Không có sản phẩm nào được chọn',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Vui lòng quay lại giỏ hàng và chọn sản phẩm cần mua',
                style: TextStyle(color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.go('/cart'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand600,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Quay lại Giỏ hàng'),
              ),
            ],
          ),
        ),
      );
    }

    final subtotal = selectedLines.fold<num>(
      0,
      (acc, line) => acc + line.lineTotal,
    );
    final loyalty = ref.watch(currentCustomerLoyaltyProvider);
    final tier = loyalty.currentTier;
    final tierDiscount = tier.calculateTierDiscount(subtotal);
    final selectedVoucherCode = ref.watch(selectedVoucherCodeProvider);
    final activeVoucher = findShopVoucherByCode(selectedVoucherCode);
    final voucherDiscount = activeVoucher != null
        ? activeVoucher.calculateDiscount(subtotal)
        : 0;
    final totalDiscount = (tierDiscount + voucherDiscount) > subtotal
        ? subtotal
        : (tierDiscount + voucherDiscount);

    // Tính phí vận chuyển theo khu vực chọn + đặc quyền Freeship theo Hạng thành viên
    final fallbackFee = storeSettings?.deliveryFeeFlat ?? 30000;
    final rawDeliveryFee = _selectedZone?.fee ?? fallbackFee;
    final deliveryFee = tier.isFreeShipping(subtotal) ? 0 : rawDeliveryFee;
    final netSubtotal =
        (subtotal - totalDiscount) > 0 ? (subtotal - totalDiscount) : 0;
    final total = netSubtotal + deliveryFee;

    final isWide = MediaQuery.of(context).size.width >= 920;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Xác nhận đặt hàng & Thanh toán'),
        elevation: 0.5,
      ),
      body: ListView(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 6,
                            child: _buildFormCard(zonesAsync),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 5,
                            child: _buildSummaryCard(
                              items: selectedLines,
                              subtotal: subtotal,
                              tier: tier,
                              tierDiscount: tierDiscount,
                              voucherCode:
                                  voucherDiscount > 0 ? activeVoucher?.code : null,
                              voucherDiscount: voucherDiscount,
                              totalDiscount: totalDiscount,
                              deliveryFee: deliveryFee,
                              total: total,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          _buildFormCard(zonesAsync),
                          const SizedBox(height: 20),
                          _buildSummaryCard(
                            items: selectedLines,
                            subtotal: subtotal,
                            tier: tier,
                            tierDiscount: tierDiscount,
                            voucherCode:
                                voucherDiscount > 0 ? activeVoucher?.code : null,
                            voucherDiscount: voucherDiscount,
                            totalDiscount: totalDiscount,
                            deliveryFee: deliveryFee,
                            total: total,
                          ),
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

  Widget _buildFormCard(AsyncValue<List<DeliveryZone>> zonesAsync) {
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final addressesAsync = uid.isNotEmpty
        ? ref.watch(userAddressesProvider(uid))
        : const AsyncValue.data(<SavedAddress>[]);

    final zones = zonesAsync.value ?? const [];

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Địa chỉ nhận hàng
            Row(
              children: const [
                Icon(Icons.location_on_outlined, color: AppColors.brand600),
                SizedBox(width: 8),
                Text(
                  'Địa chỉ nhận hàng',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 20),

            // Sổ địa chỉ đã lưu
            addressesAsync.maybeWhen(
              data: (addresses) {
                if (addresses.isEmpty) {
                  return _buildManualAddressInputs(zonesAsync);
                }

                // Tự động chọn địa chỉ mặc định đầu tiên nếu chưa chọn
                if (_selectedAddress == null && _addressController.text.isEmpty) {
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
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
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
                                    _phoneController.text.isNotEmpty
                                        ? _phoneController.text
                                        : '',
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  if (_selectedAddress != null) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEFF6FF),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: const Color(0xFFBFDBFE),
                                        ),
                                      ),
                                      child: Text(
                                        _selectedAddress!.label,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.brand600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              TextButton.icon(
                                onPressed: () => _showAddressSelectionModal(
                                  addresses,
                                  zones,
                                ),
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
                              color: Color(0xFF334155),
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
              orElse: () => _buildManualAddressInputs(zonesAsync),
            ),

            // Dropdown chọn khu vực tính phí ship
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
                      ...zones.map((z) => DropdownMenuItem(
                            value: z,
                            child: Text('${z.label} (+${formatPrice(z.fee)})'),
                          )),
                    ],
                    onChanged: (val) => setState(() => _selectedZone = val),
                  ),
                );
              },
            ),

            // Ghi chú cho người bán (Buyer Note)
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

            // Yêu cầu xuất hoá đơn VAT
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _requireInvoice
                      ? AppColors.brand600
                      : const Color(0xFFE2E8F0),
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
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'Dành cho công ty, doanh nghiệp hoặc cá nhân cần quyết toán',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    secondary: const Icon(
                      Icons.receipt_long_outlined,
                      color: AppColors.brand600,
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  if (_requireInvoice) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _taxCodeController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Mã số thuế (MST) *',
                              hintText: 'Nhập mã số thuế 10 hoặc 13 số',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (v) {
                              if (!_requireInvoice) return null;
                              if (v == null || v.trim().isEmpty) {
                                return 'Vui lòng nhập mã số thuế';
                              }
                              if (v.trim().length < 10) {
                                return 'Mã số thuế không hợp lệ';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _companyNameController,
                            decoration: const InputDecoration(
                              labelText: 'Tên công ty / Đơn vị mua hàng *',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (v) {
                              if (!_requireInvoice) return null;
                              if (v == null || v.trim().isEmpty) {
                                return 'Vui lòng nhập tên công ty';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _companyAddressController,
                            decoration: const InputDecoration(
                              labelText: 'Địa chỉ công ty (theo ĐKKD) *',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (v) {
                              if (!_requireInvoice) return null;
                              if (v == null || v.trim().isEmpty) {
                                return 'Vui lòng nhập địa chỉ công ty';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _invoiceEmailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email nhận hoá đơn điện tử *',
                              hintText: 'ketoan@company.com',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (v) {
                              if (!_requireInvoice) return null;
                              if (v == null || v.trim().isEmpty) {
                                return 'Vui lòng nhập email nhận hoá đơn';
                              }
                              if (!v.contains('@')) {
                                return 'Email nhận hoá đơn không hợp lệ';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 24),
            Row(
              children: const [
                Icon(Icons.payment_outlined, color: AppColors.brand600),
                SizedBox(width: 8),
                Text(
                  'Phương thức thanh toán',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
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
            // Cam kết dịch vụ
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Row(
                    children: const [
                      Icon(Icons.verified_outlined,
                          size: 18, color: Color(0xFF16A34A)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '100% Linh kiện & Thiết bị điện tử chính hãng',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: const [
                      Icon(Icons.inventory_2_outlined,
                          size: 18, color: AppColors.brand600),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Đồng kiểm khi nhận hàng — Được mở kiểm tra cùng shipper',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: const [
                      Icon(Icons.published_with_changes_outlined,
                          size: 18, color: Color(0xFFEA580C)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Bảo hành đổi mới 30 ngày nếu có lỗi kỹ thuật từ nhà sản xuất',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),
            // Checkbox đồng ý điều khoản
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _agreeTerms,
              onChanged: (val) => setState(() => _agreeTerms = val ?? true),
              title: const Text(
                'Tôi đồng ý với Quy chế hoạt động và Chính sách bảo hành của DHHShop',
                style: TextStyle(fontSize: 13, color: Color(0xFF334155)),
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildManualAddressInputs(AsyncValue<List<DeliveryZone>> zonesAsync) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Họ và tên người nhận *',
            prefixIcon: Icon(Icons.person_outline, size: 20),
            border: OutlineInputBorder(),
          ),
          validator: (v) => (v == null || v.trim().isEmpty)
              ? 'Vui lòng nhập tên người nhận'
              : null,
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Số điện thoại liên hệ *',
            prefixIcon: Icon(Icons.phone_outlined, size: 20),
            border: OutlineInputBorder(),
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Vui lòng nhập SĐT';
            if (v.trim().length < 9) return 'Số điện thoại không hợp lệ';
            return null;
          },
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _cityController,
                decoration: const InputDecoration(
                  labelText: 'Tỉnh / Thành phố *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nhập Tỉnh/Thành'
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: _districtController,
                decoration: const InputDecoration(
                  labelText: 'Quận / Huyện *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nhập Quận/Huyện'
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _addressController,
          decoration: const InputDecoration(
            labelText: 'Địa chỉ nhận hàng chi tiết *',
            hintText: 'Số nhà, ngõ/ngách, tên đường, phường/xã...',
            prefixIcon: Icon(Icons.home_outlined, size: 20),
            border: OutlineInputBorder(),
          ),
          validator: (v) => (v == null || v.trim().isEmpty)
              ? 'Vui lòng nhập địa chỉ cụ thể'
              : null,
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
          color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
          border: Border.all(
            color: isSelected ? AppColors.brand600 : const Color(0xFFE2E8F0),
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
            Icon(
              icon,
              color: isSelected ? AppColors.brand600 : const Color(0xFF64748B),
            ),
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
                      color: isSelected
                          ? AppColors.brand600
                          : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style:
                        const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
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
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tóm tắt đơn hàng',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${items.length} mặt hàng',
                  style: const TextStyle(
                    color: Color(0xFF475569),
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
                            : const ColoredBox(color: Color(0xFFF1F5F9)),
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
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                          const SizedBox(height: 2),
                          Text(
                            'SL: ${line.effectiveQuantity} × ${formatPrice(line.unitPrice)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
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
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Tiền hàng',
                  style: TextStyle(color: Color(0xFF64748B))),
              Text(formatPrice(subtotal),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
          if (tier != CustomerTier.newbie) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Ưu đãi ${tier.label} (-${tier.formattedDiscountPercent})',
                    style: TextStyle(
                      color: tier.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  tierDiscount > 0 ? '-${formatPrice(tierDiscount)}' : '0₫',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tier.color,
                  ),
                ),
              ],
            ),
          ],
          if (voucherDiscount > 0 && voucherCode != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Voucher ($voucherCode)',
                    style: const TextStyle(
                      color: Color(0xFF16A34A),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '-${formatPrice(voucherDiscount)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF16A34A),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Phí vận chuyển',
                  style: TextStyle(color: Color(0xFF64748B))),
              Text(
                deliveryFee == 0
                    ? (tier.freeShipThreshold == 0
                        ? 'Miễn phí (${tier.label})'
                        : 'Miễn phí')
                    : formatPrice(deliveryFee),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: deliveryFee == 0
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF0F172A),
                ),
              ),
            ],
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
                  color: Color(0xFFB91C1C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _isSubmitting || !_agreeTerms
                  ? null
                  : () => _handlePlaceOrder(
                        items: items,
                        deliveryFee: deliveryFee,
                        tierDiscount: totalDiscount,
                        defaultCity: _selectedZone?.city ?? 'Hà Nội',
                        defaultDistrict:
                            _selectedZone?.district ?? 'Địa chỉ khách',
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
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
