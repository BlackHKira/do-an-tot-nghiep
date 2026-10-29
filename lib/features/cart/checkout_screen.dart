// lib/features/cart/checkout_screen.dart
// Màn Đặt hàng (Checkout) — Form nhận hàng, chọn phương thức COD/VietQR,
// tóm tắt đơn và gọi batch placeOrder.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
  final _noteController = TextEditingController();

  DeliveryZone? _selectedZone;
  PaymentMethod _selectedPayment = PaymentMethod.cod;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // Tự động điền thông tin từ profile nếu có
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
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _handlePlaceOrder({
    required List<CartLine> items,
    required num deliveryFee,
    required String defaultCity,
    required String defaultDistrict,
  }) async {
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
          productName: (line.product?.name ?? 'Sản phẩm ${line.productId}') + variantSuffix,
          unitPrice: line.unitPrice,
          quantity: line.effectiveQuantity,
        );
      }).toList();

      final shipping = ShippingInfo(
        receiverName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        addressLine: _addressController.text.trim(),
        district: _selectedZone?.district ?? defaultDistrict,
        city: _selectedZone?.city ?? defaultCity,
        note: _noteController.text.trim(),
      );

      await orderRepo.placeOrder(
        orderId: orderId,
        uid: user.uid,
        items: orderItems,
        shipping: shipping,
        paymentMethod: _selectedPayment,
        deliveryFee: deliveryFee,
      );

      // Cập nhật cart local phía Notifier: xoá các món vừa mua
      for (final line in items) {
        ref.read(cartProvider.notifier).remove(line.cartKey);
      }

      if (!mounted) return;

      if (_selectedPayment == PaymentMethod.bankTransfer) {
        context.go('/qr?orderId=$orderId');
      } else {
        context.go('/order-success?orderId=$orderId');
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
              const Icon(Icons.remove_shopping_cart_outlined,
                  size: 64, color: Color(0xFF94A3B8)),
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
      (sum, line) => sum + line.lineTotal,
    );

    // Tính phí vận chuyển theo khu vực chọn, hoặc phí mặc định cửa hàng
    final fallbackFee = storeSettings?.deliveryFeeFlat ?? 30000;
    final deliveryFee = _selectedZone?.fee ?? fallbackFee;
    final total = subtotal + deliveryFee;

    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Xác nhận đặt hàng'),
        elevation: 0.5,
      ),
      body: ListView(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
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

  Widget _buildSavedAddressesSelector(List<DeliveryZone> zones) {
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    if (uid.isEmpty) return const SizedBox.shrink();
    final addressesAsync = ref.watch(userAddressesProvider(uid));
    return addressesAsync.maybeWhen(
      data: (addresses) {
        if (addresses.isEmpty) return const SizedBox.shrink();
        // Tự điền địa chỉ mặc định nếu ô địa chỉ đang trống
        if (_addressController.text.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _addressController.text.isNotEmpty) return;
            _applySavedAddress(addresses.first, zones);
          });
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Chọn nhanh từ Sổ địa chỉ:',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: addresses.map((addr) {
                  return ActionChip(
                    avatar: const Icon(Icons.place_outlined,
                        size: 16, color: AppColors.brand600),
                    label: Text(
                      '${addr.label}: ${addr.receiverName} (${addr.district}, ${addr.city})',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () => _applySavedAddress(addr, zones),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }

  void _applySavedAddress(SavedAddress addr, List<DeliveryZone> zones) {
    setState(() {
      if (addr.receiverName.isNotEmpty) {
        _nameController.text = addr.receiverName;
      }
      if (addr.phone.isNotEmpty) {
        _phoneController.text = addr.phone;
      }
      _addressController.text = addr.fullAddress;
      for (final z in zones) {
        if (z.city.toLowerCase() == addr.city.toLowerCase() &&
            z.district.toLowerCase() == addr.district.toLowerCase()) {
          _selectedZone = z;
          break;
        }
      }
    });
  }

  Widget _buildFormCard(AsyncValue<List<DeliveryZone>> zonesAsync) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.local_shipping_outlined, color: AppColors.brand600),
                SizedBox(width: 8),
                Text(
                  'Thông tin nhận hàng',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),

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
            _buildSavedAddressesSelector(zonesAsync.value ?? const []),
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
                      labelText: 'Khu vực giao hàng (Tính phí ship)',
                      prefixIcon: Icon(Icons.location_city_outlined, size: 20),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<DeliveryZone>(
                        value: null,
                        child: Text('Khu vực khác (Toàn quốc)'),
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
            const SizedBox(height: 14),
            TextFormField(
              controller: _noteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Ghi chú cho đơn hàng (tuỳ chọn)',
                hintText: 'Ví dụ: Giao giờ hành chính, gọi trước khi giao...',
                prefixIcon: Icon(Icons.note_alt_outlined, size: 20),
                border: OutlineInputBorder(),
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
              subtitle: 'Kiểm tra hàng và thanh toán trực tiếp cho nhân viên giao hàng',
              icon: Icons.money,
            ),
            const SizedBox(height: 10),
            _buildPaymentOption(
              method: PaymentMethod.bankTransfer,
              title: 'Chuyển khoản VietQR (Ngân hàng / Ví điện tử)',
              subtitle: 'Quét mã QR tự động điền số tiền và nội dung chuyển khoản',
              icon: Icons.qr_code_scanner,
            ),
          ],
        ),
      ),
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
            Icon(icon, color: isSelected ? AppColors.brand600 : const Color(0xFF64748B)),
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
                      color: isSelected ? AppColors.brand600 : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
    required num deliveryFee,
    required num total,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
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
              Text(
                '${items.length} món',
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
            ],
          ),
          const Divider(height: 24),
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
                            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
              const Text('Tiền hàng', style: TextStyle(color: Color(0xFF64748B))),
              Text(formatPrice(subtotal), style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Phí vận chuyển', style: TextStyle(color: Color(0xFF64748B))),
              Text(
                formatPrice(deliveryFee),
                style: const TextStyle(fontWeight: FontWeight.w600),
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
              onPressed: _isSubmitting
                  ? null
                  : () => _handlePlaceOrder(
                        items: items,
                        deliveryFee: deliveryFee,
                        defaultCity: _selectedZone?.city ?? 'Toàn quốc',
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
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
