// lib/features/account/address_form.dart
// Model SavedAddress + form & dialog dùng chung cho Sổ địa chỉ (Account & Checkout).

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/vn_locations.dart';
import '../../core/widgets/app_ui_components.dart';

/// Địa chỉ nhận hàng trong sổ địa chỉ `users/{uid}/addresses/{addrId}`.
class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.receiverName,
    required this.phone,
    required this.addressLine,
    required this.district,
    required this.city,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String receiverName;
  final String phone;
  final String addressLine;
  final String district;
  final String city;
  final bool isDefault;

  String get fullAddress => [
        if (addressLine.isNotEmpty) addressLine,
        if (district.isNotEmpty) district,
        if (city.isNotEmpty) city,
      ].join(', ');

  factory SavedAddress.fromFirestore(String id, Map<String, dynamic> data) {
    return SavedAddress(
      id: id,
      label: data['label'] as String? ?? 'Nhà riêng',
      receiverName: data['receiver_name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      addressLine: data['address_line'] as String? ?? '',
      district: data['district'] as String? ?? '',
      city: data['city'] as String? ?? '',
      isDefault: data['is_default'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'label': label.trim().isEmpty ? 'Nhà riêng' : label.trim(),
        'receiver_name': receiverName.trim(),
        'phone': phone.trim(),
        'address_line': addressLine.trim(),
        'district': district.trim(),
        'city': city.trim(),
        'is_default': isDefault,
        'updated_at': FieldValue.serverTimestamp(),
      };
}

/// Dialog chọn Tỉnh / Thành phố (63 tỉnh/TP Việt Nam) có ô tìm kiếm nhanh.
Future<String?> showVnProvincePicker(
  BuildContext context, {
  String? currentValue,
}) async {
  final canonicalCurrent =
      currentValue != null ? VnLocations.canonicalProvinceName(currentValue) : '';
  return showDialog<String>(
    context: context,
    builder: (ctx) => _VnLocationPickerDialog(
      title: 'Chọn Tỉnh / Thành phố',
      searchHint: 'Tìm kiếm Tỉnh / Thành phố (VD: Hà Nội, HCM, Đà Nẵng)...',
      items: VnLocations.provinces
          .map(
            (p) => _PickerOption(
              value: p,
              label: p,
              badge: VnLocations.isMajorFreeShipCity(p)
                  ? 'Free ship nội thành'
                  : null,
              badgeIsPositive: true,
            ),
          )
          .toList(),
      selectedValue: canonicalCurrent,
    ),
  );
}

/// Dialog chọn Quận / Huyện / Thị xã phụ thuộc theo [province] đã chọn.
Future<String?> showVnDistrictPicker(
  BuildContext context, {
  required String province,
  String? currentValue,
  List<({String value, String label, String? badge, bool positive})>
      extraOptions = const [],
}) async {
  final canonicalProvince = VnLocations.canonicalProvinceName(province);
  final districts = VnLocations.districtsForProvince(canonicalProvince);
  final options = <_PickerOption>[
    for (final ext in extraOptions)
      _PickerOption(
        value: ext.value,
        label: ext.label,
        badge: ext.badge,
        badgeIsPositive: ext.positive,
      ),
    for (final d in districts)
      _PickerOption(
        value: d.name,
        label: d.name,
        badge: d.isInnerCity ? 'Nội thành' : 'Ngoại thành',
        badgeIsPositive: d.isInnerCity,
      ),
  ];

  return showDialog<String>(
    context: context,
    builder: (ctx) => _VnLocationPickerDialog(
      title: canonicalProvince.isNotEmpty
          ? 'Quận / Huyện — $canonicalProvince'
          : 'Chọn Quận / Huyện',
      searchHint: 'Tìm kiếm Quận / Huyện / Thị xã...',
      items: options,
      selectedValue: currentValue?.trim() ?? '',
      emptyMessage: canonicalProvince.isEmpty
          ? 'Vui lòng chọn Tỉnh / Thành phố trước.'
          : 'Không tìm thấy Quận / Huyện phù hợp.',
    ),
  );
}

class _PickerOption {
  const _PickerOption({
    required this.value,
    required this.label,
    this.badge,
    this.badgeIsPositive = false,
  });

  final String value;
  final String label;
  final String? badge;
  final bool badgeIsPositive;
}

class _VnLocationPickerDialog extends StatefulWidget {
  const _VnLocationPickerDialog({
    required this.title,
    required this.searchHint,
    required this.items,
    required this.selectedValue,
    this.emptyMessage = 'Không tìm thấy kết quả phù hợp.',
  });

  final String title;
  final String searchHint;
  final List<_PickerOption> items;
  final String selectedValue;
  final String emptyMessage;

  @override
  State<_VnLocationPickerDialog> createState() =>
      _VnLocationPickerDialogState();
}

class _VnLocationPickerDialogState extends State<_VnLocationPickerDialog> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normQuery = normalizeSearch(_query).trim();
    final filtered = normQuery.isEmpty
        ? widget.items
        : widget.items
            .where(
              (o) =>
                  normalizeSearch(o.label).contains(normQuery) ||
                  (o.badge != null &&
                      normalizeSearch(o.badge!).contains(normQuery)),
            )
            .toList();

    final normSelected = normalizeSearch(widget.selectedValue).trim();

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 540),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 20,
                    color: AppColors.navyPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: AppColors.outline,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 19,
                    color: AppColors.navyPrimary,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 17),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surfaceLow,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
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
                    borderSide: const BorderSide(
                      color: AppColors.navyPrimary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          widget.emptyMessage,
                          style: const TextStyle(
                            color: AppColors.outline,
                            fontSize: 13,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(
                          height: 1,
                          color: AppColors.surfaceLow,
                        ),
                        itemBuilder: (ctx, i) {
                          final opt = filtered[i];
                          final isSelected = normSelected.isNotEmpty &&
                              normalizeSearch(opt.value).trim() == normSelected;
                          return ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            selected: isSelected,
                            selectedTileColor: AppColors.surfaceLow,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    opt.label,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: isSelected
                                          ? AppColors.navyPrimary
                                          : AppColors.onSurface,
                                    ),
                                  ),
                                ),
                                if (opt.badge != null) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: opt.badgeIsPositive
                                          ? AppColors.emeraldBg
                                          : AppColors.surfaceLow,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: opt.badgeIsPositive
                                            ? AppColors.emerald
                                                .withValues(alpha: 0.3)
                                            : AppColors.line,
                                      ),
                                    ),
                                    child: Text(
                                      opt.badge!,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: opt.badgeIsPositive
                                            ? AppColors.emerald
                                            : AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    size: 18,
                                    color: AppColors.navyPrimary,
                                  )
                                : null,
                            onTap: () => Navigator.of(context).pop(opt.value),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nhóm input chuẩn cho địa chỉ nhận hàng (dùng chung Account dialog & Checkout).
class AddressFormFields extends StatefulWidget {
  const AddressFormFields({
    super.key,
    this.labelController,
    required this.nameController,
    required this.phoneController,
    required this.cityController,
    required this.districtController,
    required this.addressLineController,
    this.labelFieldTitle = 'Nhãn địa chỉ (VD: Nhà riêng, Công ty)',
    this.addressLineTitle = 'Số nhà, tên đường, phường/xã *',
    this.addressLineHint,
    this.showIcons = false,
    this.isDense = true,
    this.spacing = 12,
    this.onLocationChanged,
  });

  final TextEditingController? labelController;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController cityController;
  final TextEditingController districtController;
  final TextEditingController addressLineController;
  final String labelFieldTitle;
  final String addressLineTitle;
  final String? addressLineHint;
  final bool showIcons;
  final bool isDense;
  final double spacing;
  final VoidCallback? onLocationChanged;

  @override
  State<AddressFormFields> createState() => _AddressFormFieldsState();
}

class _AddressFormFieldsState extends State<AddressFormFields> {
  Future<void> _pickProvince() async {
    final picked = await showVnProvincePicker(
      context,
      currentValue: widget.cityController.text,
    );
    if (picked == null || !mounted) return;
    final prevCanonical =
        VnLocations.canonicalProvinceName(widget.cityController.text);
    setState(() {
      widget.cityController.text = picked;
      if (prevCanonical != picked) {
        final newDistricts = VnLocations.districtsForProvince(picked);
        final currentDistNorm =
            normalizeSearch(widget.districtController.text).trim();
        final stillValid = newDistricts.any(
          (d) => normalizeSearch(d.name).trim() == currentDistNorm,
        );
        if (!stillValid) {
          widget.districtController.clear();
        }
      }
    });
    widget.onLocationChanged?.call();
  }

  Future<void> _pickDistrict() async {
    final currentCity = widget.cityController.text.trim();
    if (currentCity.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Vui lòng chọn Tỉnh / Thành phố trước',
        isError: true,
      );
      return;
    }
    final picked = await showVnDistrictPicker(
      context,
      province: currentCity,
      currentValue: widget.districtController.text,
    );
    if (picked == null || !mounted) return;
    setState(() {
      widget.districtController.text = picked;
    });
    widget.onLocationChanged?.call();
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? icon,
    TextInputType? keyboardType,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      readOnly: readOnly,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: widget.showIcons && icon != null
            ? Icon(icon, size: 19, color: AppColors.navyPrimary)
            : null,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: AppColors.surfaceLow,
        isDense: widget.isDense,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: widget.isDense ? 12 : 14,
        ),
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
      ),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    final gap = SizedBox(height: widget.spacing);
    final hasCity = widget.cityController.text.trim().isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.labelController != null) ...[
          _field(
            controller: widget.labelController!,
            label: widget.labelFieldTitle,
            icon: Icons.label_outline_rounded,
          ),
          gap,
        ],
        _field(
          controller: widget.nameController,
          label: 'Họ và tên người nhận *',
          icon: Icons.person_outline,
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên người nhận' : null,
        ),
        gap,
        _field(
          controller: widget.phoneController,
          label: 'Số điện thoại *',
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          validator: (v) =>
              (v == null || v.trim().length < 9) ? 'Số điện thoại không hợp lệ' : null,
        ),
        gap,
        Builder(
          builder: (context) {
            final stackCityDistrict = MediaQuery.sizeOf(context).width < 460;
            final cityField = _field(
              controller: widget.cityController,
              label: 'Tỉnh / Thành phố *',
              hint: 'Chọn Tỉnh / TP',
              readOnly: true,
              onTap: _pickProvince,
              suffixIcon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: AppColors.navyPrimary,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Vui lòng chọn Tỉnh/TP' : null,
            );
            final districtField = _field(
              controller: widget.districtController,
              label: 'Quận / Huyện *',
              hint: hasCity ? 'Chọn Quận / Huyện' : 'Chọn Tỉnh/TP trước',
              readOnly: true,
              onTap: _pickDistrict,
              suffixIcon: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: hasCity ? AppColors.navyPrimary : AppColors.outline,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Vui lòng chọn Quận/Huyện' : null,
            );
            if (stackCityDistrict) {
              return Column(
                children: [
                  cityField,
                  gap,
                  districtField,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: cityField),
                const SizedBox(width: 10),
                Expanded(child: districtField),
              ],
            );
          },
        ),
        gap,
        _field(
          controller: widget.addressLineController,
          label: widget.addressLineTitle,
          hint: widget.addressLineHint,
          icon: Icons.home_outlined,
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Vui lòng nhập địa chỉ cụ thể' : null,
        ),
      ],
    );
  }
}

/// Mở dialog thêm / sửa [SavedAddress] và lưu trực tiếp lên Firestore.
Future<SavedAddress?> showAddressFormDialog(
  BuildContext context, {
  required FirebaseFirestore firestore,
  required String uid,
  SavedAddress? existing,
  String defaultName = '',
  String defaultPhone = '',
  bool defaultIsDefault = true,
  String? title,
  String confirmLabel = 'Lưu địa chỉ',
  String labelFieldTitle = 'Nhãn địa chỉ (VD: Nhà riêng, Công ty)',
}) async {
  return showDialog<SavedAddress>(
    context: context,
    builder: (_) => _AddressFormDialog(
      firestore: firestore,
      uid: uid,
      existing: existing,
      defaultName: defaultName,
      defaultPhone: defaultPhone,
      defaultIsDefault: defaultIsDefault,
      title: title,
      confirmLabel: confirmLabel,
      labelFieldTitle: labelFieldTitle,
    ),
  );
}

class _AddressFormDialog extends StatefulWidget {
  const _AddressFormDialog({
    required this.firestore,
    required this.uid,
    this.existing,
    required this.defaultName,
    required this.defaultPhone,
    required this.defaultIsDefault,
    this.title,
    required this.confirmLabel,
    required this.labelFieldTitle,
  });

  final FirebaseFirestore firestore;
  final String uid;
  final SavedAddress? existing;
  final String defaultName;
  final String defaultPhone;
  final bool defaultIsDefault;
  final String? title;
  final String confirmLabel;
  final String labelFieldTitle;

  @override
  State<_AddressFormDialog> createState() => _AddressFormDialogState();
}

class _AddressFormDialogState extends State<_AddressFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _districtCtrl;
  late final TextEditingController _lineCtrl;
  late bool _isDefault;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _labelCtrl = TextEditingController(text: e?.label ?? 'Nhà riêng');
    _nameCtrl = TextEditingController(text: e?.receiverName ?? widget.defaultName);
    _phoneCtrl = TextEditingController(text: e?.phone ?? widget.defaultPhone);
    _cityCtrl = TextEditingController(text: e?.city ?? 'Hà Nội');
    _districtCtrl = TextEditingController(text: e?.district ?? '');
    _lineCtrl = TextEditingController(text: e?.addressLine ?? '');
    _isDefault = e?.isDefault ?? widget.defaultIsDefault;
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _districtCtrl.dispose();
    _lineCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final col = widget.firestore
          .collection('users')
          .doc(widget.uid)
          .collection('addresses');
      final docRef =
          widget.existing == null ? col.doc() : col.doc(widget.existing!.id);

      final batch = widget.firestore.batch();
      if (_isDefault) {
        final snap = await col.get();
        for (final d in snap.docs) {
          if (d.id != docRef.id && d.data()['is_default'] == true) {
            batch.update(d.reference, {'is_default': false});
          }
        }
      }

      final saved = SavedAddress(
        id: docRef.id,
        label: _labelCtrl.text.trim().isEmpty
            ? 'Nhà riêng'
            : _labelCtrl.text.trim(),
        receiverName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        addressLine: _lineCtrl.text.trim(),
        district: _districtCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        isDefault: _isDefault,
      );
      batch.set(docRef, saved.toFirestore());
      await batch.commit();
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Lỗi lưu địa chỉ: $e',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedTitle = widget.title ??
        (widget.existing == null ? 'Thêm địa chỉ nhận hàng' : 'Sửa địa chỉ');
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return AlertDialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 40,
        vertical: 24,
      ),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.location_on_outlined,
              size: 20,
              color: AppColors.navyPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              resolvedTitle,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AddressFormFields(
                  labelController: _labelCtrl,
                  labelFieldTitle: widget.labelFieldTitle,
                  nameController: _nameCtrl,
                  phoneController: _phoneCtrl,
                  cityController: _cityCtrl,
                  districtController: _districtCtrl,
                  addressLineController: _lineCtrl,
                  showIcons: true,
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: CheckboxListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: AppColors.navyPrimary,
                      value: _isDefault,
                      title: const Text(
                        'Đặt làm địa chỉ mặc định',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      onChanged: (val) => setState(() => _isDefault = val ?? false),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Huỷ',
            style: TextStyle(color: AppColors.onSurfaceVariant),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.navyPrimary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
          onPressed: _save,
          child: Text(
            widget.confirmLabel,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
