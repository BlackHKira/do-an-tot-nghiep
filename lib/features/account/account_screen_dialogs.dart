part of 'account_screen.dart';

class _ProfileEditCard extends ConsumerStatefulWidget {
  const _ProfileEditCard({
    required this.uid,
    required this.profile,
    required this.fallbackEmail,
    required this.isSignedIn,
  });

  final String uid;
  final UserProfile? profile;
  final String fallbackEmail;
  final bool isSignedIn;

  @override
  ConsumerState<_ProfileEditCard> createState() => _ProfileEditCardState();
}

class _ProfileEditCardState extends ConsumerState<_ProfileEditCard> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _seeded = false;
  bool _saving = false;

  void _syncFromProfile() {
    if (_seeded) return;
    if (widget.profile != null) {
      _nameCtrl.text = widget.profile!.displayName;
      _phoneCtrl.text = widget.profile!.phone;
      _seeded = true;
    }
  }

  @override
  void initState() {
    super.initState();
    _syncFromProfile();
  }

  @override
  void didUpdateWidget(covariant _ProfileEditCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _seeded = false;
    }
    _syncFromProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || widget.uid.isEmpty) return;
    setState(() => _saving = true);
    try {
      final db = ref.read(firestoreProvider);
      final userRef = db.collection('users').doc(widget.uid);
      final doc = await userRef.get();
      if (doc.exists) {
        await userRef.update({
          'display_name': _nameCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      } else {
        await userRef.set({
          'email': widget.fallbackEmail,
          'role': 'customer',
          'is_active': true,
          'display_name': _nameCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'created_at': FieldValue.serverTimestamp(),
        });
      }
      ref.invalidate(userProfileProvider(widget.uid));
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đã cập nhật thông tin cá nhân thành công!',
          backgroundColor: AppColors.emerald,
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi lưu hồ sơ: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = (widget.profile?.email.isNotEmpty ?? false)
        ? widget.profile!.email
        : widget.fallbackEmail;

    return CustomerCard(
      padding: const EdgeInsets.all(20),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.badge_outlined, size: 20, color: AppColors.navyPrimary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Thông Tin Cá Nhân',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          if (!widget.isSignedIn)
            const Text(
              'Đăng nhập để xem và chỉnh sửa thông tin cá nhân, số điện thoại liên hệ.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            )
          else
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: ValueKey('profile-email-$email'),
                    initialValue: email,
                    enabled: false,
                    decoration: InputDecoration(
                      labelText: 'Email đăng nhập',
                      prefixIcon: const Icon(Icons.email_outlined, size: 19),
                      filled: true,
                      fillColor: AppColors.surfaceLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.surfaceHigh),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final twoCols = constraints.maxWidth >= 520;
                      final nameField = TextFormField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(
                          labelText: 'Họ và tên hiển thị *',
                          hintText: 'Nhập họ và tên của bạn...',
                          prefixIcon: const Icon(
                            Icons.person_outline,
                            size: 19,
                            color: AppColors.navyPrimary,
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Vui lòng nhập họ và tên'
                            : null,
                      );
                      final phoneField = TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Số điện thoại liên hệ',
                          hintText: 'VD: 0987654321',
                          prefixIcon: const Icon(
                            Icons.phone_outlined,
                            size: 19,
                            color: AppColors.navyPrimary,
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                      if (twoCols) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: nameField),
                            const SizedBox(width: 12),
                            Expanded(child: phoneField),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          nameField,
                          const SizedBox(height: 12),
                          phoneField,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 18),
                      label: const Text(
                        'Lưu thay đổi hồ sơ',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SavedAddressesCard extends ConsumerWidget {
  const _SavedAddressesCard({
    required this.uid,
    required this.profile,
    required this.addresses,
    required this.isSignedIn,
  });

  final String uid;
  final UserProfile? profile;
  final List<SavedAddress> addresses;
  final bool isSignedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void openForm([SavedAddress? existing]) => showAddressFormDialog(
          context,
          firestore: ref.read(firestoreProvider),
          uid: uid,
          existing: existing,
          defaultName: profile?.displayName ?? '',
          defaultPhone: profile?.phone ?? '',
        );

    return CustomerCard(
      padding: const EdgeInsets.all(20),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 20,
                    color: AppColors.navyPrimary,
                  ),
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text(
                      'Sổ Địa Chỉ Nhận Hàng',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  if (addresses.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    CustomerBadge(
                      label: '${addresses.length}',
                      bgColor: AppColors.primaryFixed,
                      fgColor: AppColors.navyPrimary,
                      fontSize: 11,
                    ),
                  ],
                ],
              ),
              if (isSignedIn)
                ElevatedButton.icon(
                  onPressed: () => openForm(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Thêm địa chỉ mới',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
            ],
          ),
          const Divider(height: 22),
          if (!isSignedIn)
            const Text(
              'Đăng nhập để lưu và quản lý các địa chỉ nhận hàng mặc định.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            )
          else if (addresses.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Bạn chưa lưu địa chỉ nhận hàng nào. Thêm địa chỉ để thanh toán nhanh chỉ với 1 chạm.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < addresses.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _AddressItemRow(
                    addr: addresses[i],
                    onEdit: () => openForm(addresses[i]),
                    onDelete: () => ref
                        .read(firestoreProvider)
                        .collection('users')
                        .doc(uid)
                        .collection('addresses')
                        .doc(addresses[i].id)
                        .delete(),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _AddressItemRow extends StatelessWidget {
  const _AddressItemRow({
    required this.addr,
    required this.onEdit,
    required this.onDelete,
  });

  final SavedAddress addr;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: addr.isDefault ? AppColors.surfaceLow : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: addr.isDefault ? AppColors.navyPrimary : AppColors.line,
          width: addr.isDefault ? 1.3 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    CustomerBadge(
                      label: addr.label,
                      bgColor: Colors.white,
                      borderColor: AppColors.line2,
                      fgColor: AppColors.onSurface,
                      radius: 6,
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
                          vertical: 2,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${addr.receiverName} • ${addr.phone}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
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
          IconButton(
            tooltip: 'Sửa địa chỉ',
            icon: const Icon(
              Icons.edit_outlined,
              size: 18,
              color: AppColors.navyPrimary,
            ),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Xoá địa chỉ',
            icon: const Icon(
              Icons.delete_outline,
              size: 18,
              color: AppColors.crimson,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _TierBenefitsDialog extends StatelessWidget {
  const _TierBenefitsDialog({required this.loyalty});

  final CustomerLoyaltyProgress loyalty;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Bảng Hạng Thành Viên & Đặc Quyền',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tích lũy hiện tại của bạn: ${formatPrice(loyalty.validSpent)} (${loyalty.validOrders} đơn hợp lệ)',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                loyalty.progressCalloutText,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              for (final t in CustomerTier.values) ...[
                _buildTierRow(t, isCurrent: t == loyalty.currentTier),
                if (t != CustomerTier.values.last) const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.navyPrimary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đã hiểu'),
        ),
      ],
    );
  }

  Widget _buildTierRow(CustomerTier t, {required bool isCurrent}) {
    final condition = t == CustomerTier.newbie
        ? 'Tài khoản mới đăng ký'
        : t == CustomerTier.member
            ? 'Có từ 1 đơn hàng hợp lệ trở lên'
            : 'Chi tiêu tích lũy từ ${formatPrice(t.minSpent)}';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCurrent ? t.bgColor : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrent ? t.color : AppColors.line,
          width: isCurrent ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: t.bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(t.badgeIcon, color: t.color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      t.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: t.color,
                      ),
                    ),
                    if (isCurrent)
                      CustomerBadge(
                        label: 'Hạng hiện tại',
                        bgColor: t.color,
                        borderColor: t.color,
                        fgColor: Colors.white,
                        radius: 12,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Điều kiện: $condition',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Quyền lợi: ${t.benefitSummary}',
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
    );
  }
}
