// lib/features/seller/dialogs/seller_product_form_dialog.dart
// Hộp thoại Thêm / Sửa sản phẩm (Thông tin & Album ảnh, Thông số kỹ thuật, Biến thể tuỳ chọn).

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/file_picker.dart';
import '../../../core/firebase_providers.dart';
import '../../../core/format.dart';
import '../../../core/image_cache_helper.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/app_product_image.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../repositories/seller_repository.dart';
import '../../catalog/catalog_providers.dart';
import '../seller_providers.dart';
import '../widgets/seller_option_groups_editor.dart';

/// Modal Thêm mới / Chỉnh sửa thông tin sản phẩm.
class SellerProductFormDialog extends ConsumerStatefulWidget {
  const SellerProductFormDialog({
    super.key,
    this.item,
    this.initialCategoryId,
  });

  final SellerStockItem? item;
  final String? initialCategoryId;

  @override
  ConsumerState<SellerProductFormDialog> createState() =>
      _SellerProductFormDialogState();
}

class _SellerProductFormDialogState
    extends ConsumerState<SellerProductFormDialog>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late TabController _tabCtrl;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _descCtrl;
  final _newImageCtrl = TextEditingController();
  final _customSpecKeyCtrl = TextEditingController();
  final _customSpecValCtrl = TextEditingController();

  late String _selectedCategoryId;
  late bool _isAvailable;
  bool _isSaving = false;
  bool _isDirty = false;
  bool _specsLoaded = false;

  final List<String> _albumImages = [];
  final Map<String, TextEditingController> _specCtrls = {};
  final Set<String> _initialSpecKeys = {};
  final Set<String> _removedSpecKeys = {};
  final List<SellerOptionGroupData> _optionGroups = [];

  static const _urlErrorTooltip =
      'Không tải được ảnh từ URL này (có thể link không phải file ảnh trực tiếp hoặc bị chặn CORS). Hãy dùng nút "Tải ảnh từ máy" để chuyển sang Base64 ổn định 100%.';
  static const _base64ErrorTooltip =
      'Dữ liệu Base64 bị cắt cụt hoặc không đúng định dạng ảnh (PNG/JPG/WebP).';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    final p = widget.item;

    _nameCtrl = TextEditingController(text: p?.productName ?? '');
    _skuCtrl = TextEditingController(text: p?.sku ?? '');
    _priceCtrl = TextEditingController(
      text: p != null ? formatThousands(p.price) : '',
    );
    _stockCtrl = TextEditingController(
      text: p != null ? '${p.stockOnHand}' : '20',
    );
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _selectedCategoryId = p?.categoryId ?? widget.initialCategoryId ?? '';
    _isAvailable = p?.isAvailable ?? true;

    if (p != null) {
      if (p.imageData != null && p.imageData!.trim().isNotEmpty) {
        _albumImages.add(p.imageData!.trim());
      }
      for (final img in p.images) {
        final t = img.trim();
        if (t.isNotEmpty && !_albumImages.contains(t)) {
          _albumImages.add(t);
        }
      }
      for (final opt in p.options) {
        _optionGroups.add(
          SellerOptionGroupData(
            name: opt.name,
            choices: [
              for (final c in opt.choices)
                SellerOptionChoiceData(label: c.label, priceDiff: c.priceDiff),
            ],
          ),
        );
      }
    }

    for (final k in const ['ram', 'rom', 'screen', 'battery', 'os', 'chip']) {
      _specCtrls[k] = TextEditingController();
    }
    if (p != null) {
      _loadExistingSpecs(p.productId);
    } else {
      _specsLoaded = true;
    }
  }

  Future<void> _loadExistingSpecs(String productId) async {
    try {
      final specs = await ref.read(productSpecsProvider(productId).future);
      if (!mounted) return;
      setState(() {
        for (final s in specs) {
          _initialSpecKeys.add(s.key);
          _specCtrls.putIfAbsent(s.key, () => TextEditingController()).text =
              s.value;
        }
        _specsLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _specsLoaded = true);
    }
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _descCtrl.dispose();
    _newImageCtrl.dispose();
    _customSpecKeyCtrl.dispose();
    _customSpecValCtrl.dispose();
    for (final c in _specCtrls.values) {
      c.dispose();
    }
    for (final g in _optionGroups) {
      g.dispose();
    }
    super.dispose();
  }

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  Future<void> _handleCancel() async {
    if (!_isDirty) {
      Navigator.pop(context);
      return;
    }
    final ok = await AppFeedback.confirmDialog(
      context,
      title: 'Huỷ bỏ thay đổi?',
      message: 'Dữ liệu bạn vừa chỉnh sửa chưa được lưu. Bạn có chắc muốn đóng?',
      confirmLabel: 'Đóng không lưu',
      cancelLabel: 'Tiếp tục sửa',
      isDestructive: true,
    );
    if (ok && mounted) Navigator.pop(context);
  }

  void _generateSkuAutomatically() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Vui lòng nhập Tên sản phẩm trước khi tạo SKU tự động!',
        isError: true,
      );
      return;
    }
    final words = name
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9\s]'), '')
        .split(RegExp(r'\s+'));
    String prefix =
        words.take(3).map((w) => w.isNotEmpty ? w[0] : '').join();
    if (prefix.length < 2) {
      prefix = (name.length >= 3 ? name.substring(0, 3) : name).toUpperCase();
    }
    final rand = Random().nextInt(900) + 100;
    setState(() {
      _skuCtrl.text = '$prefix-$rand';
      _isDirty = true;
    });
  }

  Future<bool> _validateAndAppendImage(String rawInput) async {
    final text = Base64ImageCache.normalizeImageInput(rawInput);
    if (text.isEmpty) return false;

    final isUrl = text.startsWith('http://') ||
        text.startsWith('https://') ||
        text.startsWith('assets/') ||
        text.startsWith('/assets/');

    if (!isUrl) {
      final diagError = Base64ImageCache.diagnoseBase64Error(text);
      final decoded = diagError == null ? Base64ImageCache.decode(text) : null;
      if (diagError != null || decoded == null || decoded.isEmpty) {
        if (mounted) {
          AppFeedback.showSnackBar(
            context,
            diagError ?? 'Dữ liệu Base64 không hợp lệ.',
            isError: true,
            duration: const Duration(seconds: 5),
          );
        }
        return false;
      }
      try {
        final codec = await ui.instantiateImageCodec(decoded);
        final frame = await codec.getNextFrame();
        frame.image.dispose();
        codec.dispose();
      } catch (_) {
        if (mounted) {
          AppFeedback.showSnackBar(
            context,
            '⚠️ Trình duyệt không giải mã được dữ liệu Base64 này (ảnh bị lỗi hoặc bị cắt cụt). Hãy dùng nút "Tải ảnh từ máy" để đảm bảo 100% hiển thị.',
            backgroundColor: const Color(0xFFDC2626),
            duration: const Duration(seconds: 5),
          );
        }
        return false;
      }
    }

    if (!mounted) return false;
    setState(() {
      if (!_albumImages.contains(text)) {
        _albumImages.add(text);
        _isDirty = true;
      }
    });
    return true;
  }

  Future<void> _addImageToAlbum() async {
    final ok = await _validateAndAppendImage(_newImageCtrl.text);
    if (ok && mounted) _newImageCtrl.clear();
  }

  Future<void> _pickLocalImage() async {
    try {
      final dataUrl = await pickImageFileAsDataUrl();
      if (dataUrl == null || dataUrl.isEmpty || !mounted) return;
      await _validateAndAppendImage(dataUrl);
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi tải ảnh từ máy: $e', isError: true);
      }
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      _tabCtrl.animateTo(0);
      return;
    }
    if (_selectedCategoryId.isEmpty) {
      _tabCtrl.animateTo(0);
      AppFeedback.showSnackBar(context, 'Vui lòng chọn Danh mục sản phẩm!', isError: true);
      return;
    }
    final price =
        num.tryParse(_priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (price <= 0) {
      _tabCtrl.animateTo(0);
      AppFeedback.showSnackBar(context, 'Giá bán phải lớn hơn 0!', isError: true);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final specs = <String, String>{};
      final removedSpecs = <String>{..._removedSpecKeys};
      for (final e in _specCtrls.entries) {
        final v = e.value.text.trim();
        if (v.isNotEmpty) {
          specs[e.key] = v;
          removedSpecs.remove(e.key);
        } else if (_initialSpecKeys.contains(e.key)) {
          removedSpecs.add(e.key);
        }
      }

      final options = _optionGroups
          .map((g) => g.toProductOption())
          .where((o) => o.name.isNotEmpty && o.choices.isNotEmpty)
          .toList();

      final staffUid = ref.read(firebaseAuthProvider).currentUser?.uid ?? 'seller';
      await ref.read(sellerRepositoryProvider).saveProduct(
            productId: widget.item?.productId,
            name: _nameCtrl.text.trim(),
            sku: _skuCtrl.text.trim(),
            categoryId: _selectedCategoryId,
            price: price,
            isAvailable: _isAvailable,
            description: _descCtrl.text.trim(),
            imageData: _albumImages.isEmpty ? null : _albumImages.first,
            images: _albumImages,
            specs: specs,
            options: options,
            removedSpecKeys: removedSpecs,
            initialStock: int.tryParse(_stockCtrl.text.trim()) ?? 0,
            staffUid: staffUid,
          );

      ref.read(catalogRepositoryProvider).invalidateProductCache();
      if (mounted) {
        Navigator.pop(context);
        AppFeedback.showSnackBar(
          context,
          widget.item == null
              ? 'Đã thêm sản phẩm "${_nameCtrl.text.trim()}"!'
              : 'Đã cập nhật sản phẩm "${_nameCtrl.text.trim()}"!',
        );
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi lưu sản phẩm: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? [];
    if (_selectedCategoryId.isEmpty && categories.isNotEmpty) {
      _selectedCategoryId = categories.first.id;
    }

    final isCompact = MediaQuery.sizeOf(context).width < 600;
    return Dialog(
      insetPadding: isCompact
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 16)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 760),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                isCompact ? 16 : 22,
                isCompact ? 12 : 16,
                12,
                isCompact ? 4 : 8,
              ),
              child: Row(
                children: [
                  Icon(
                    widget.item == null ? Icons.add_box_rounded : Icons.edit_rounded,
                    color: AppColors.navyPrimary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.item == null
                          ? 'Thêm sản phẩm mới'
                          : 'Chỉnh sửa: ${widget.item!.productName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isCompact ? 16 : 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSaving ? null : _handleCancel,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            TabBar(
              controller: _tabCtrl,
              isScrollable: isCompact,
              tabAlignment: isCompact ? TabAlignment.start : null,
              labelColor: AppColors.navyPrimary,
              indicatorColor: AppColors.navyPrimary,
              unselectedLabelColor: AppColors.onSurfaceVariant,
              onTap: (_) => setState(() {}),
              tabs: const [
                Tab(text: 'Thông tin & Ảnh'),
                Tab(text: 'Thông số kỹ thuật'),
                Tab(text: 'Biến thể tuỳ chọn'),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: Form(
                key: _formKey,
                child: AnimatedBuilder(
                  animation: _tabCtrl,
                  builder: (context, _) => IndexedStack(
                    index: _tabCtrl.index,
                    sizing: StackFit.expand,
                    children: [
                      _buildBasicInfoTab(categories),
                      _buildSpecsTab(),
                      _buildOptionsTab(),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 16 : 22,
                vertical: isCompact ? 12 : 14,
              ),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: _isSaving ? null : _handleCancel,
                      child: const Text('Huỷ bỏ'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : _submit,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_rounded, size: 18),
                      label: Text(widget.item == null ? 'Tạo sản phẩm' : 'Lưu thay đổi'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicInfoTab(List categories) {
    final validCatId =
        categories.any((c) => c.id == _selectedCategoryId) ? _selectedCategoryId : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 520;
        final skuField = TextFormField(
          controller: _skuCtrl,
          onChanged: (_) => _markDirty(),
          decoration: InputDecoration(
            labelText: 'Mã SKU *',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: 'Tạo mã SKU tự động',
              icon: const Icon(Icons.auto_awesome, color: AppColors.brand600),
              onPressed: _generateSkuAutomatically,
            ),
          ),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Vui lòng nhập mã SKU' : null,
        );
        final categoryField = DropdownButtonFormField<String>(
          value: validCatId,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Danh mục *',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final c in categories)
              DropdownMenuItem<String>(
                value: c.id,
                child: Text(c.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _selectedCategoryId = val;
                _isDirty = true;
              });
            }
          },
        );
        final priceField = TextFormField(
          controller: _priceCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            ThousandsSeparatorInputFormatter(),
          ],
          onChanged: (_) => _markDirty(),
          decoration: const InputDecoration(
            labelText: 'Giá bán niêm yết (VNĐ) *',
            suffixText: 'đ',
            border: OutlineInputBorder(),
          ),
          validator: (v) {
            final n =
                num.tryParse((v ?? '').replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
            return n <= 0 ? 'Giá bán phải > 0' : null;
          },
        );
        final stockWidget = widget.item == null
            ? TextFormField(
                controller: _stockCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => _markDirty(),
                decoration: const InputDecoration(
                  labelText: 'Tồn kho ban đầu',
                  border: OutlineInputBorder(),
                ),
              )
            : Container(
                width: isNarrow ? double.infinity : null,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  'Tồn hiện tại: ${widget.item!.stockOnHand} (Khả dụng: ${widget.item!.stockAvailable})',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                ),
              );

        final imageUrlField = TextField(
          controller: _newImageCtrl,
          onSubmitted: (_) => _addImageToAlbum(),
          decoration: const InputDecoration(
            labelText: 'Dán URL ảnh hoặc chuỗi Base64',
            isDense: true,
            border: OutlineInputBorder(),
          ),
        );
        final addImageBtn = OutlinedButton.icon(
          onPressed: _addImageToAlbum,
          icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
          label: const Text('Thêm'),
        );
        final pickImageBtn = ElevatedButton.icon(
          onPressed: _pickLocalImage,
          icon: const Icon(Icons.upload_rounded, size: 18),
          label: const Text('Tải ảnh từ máy'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.navyPrimary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );

        return SingleChildScrollView(
          padding: EdgeInsets.all(isNarrow ? 14 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameCtrl,
                onChanged: (_) => _markDirty(),
                decoration: const InputDecoration(
                  labelText: 'Tên sản phẩm *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên sản phẩm' : null,
              ),
              const SizedBox(height: 14),
              if (isNarrow) ...[
                skuField,
                const SizedBox(height: 14),
                categoryField,
              ] else
                Row(
                  children: [
                    Expanded(child: skuField),
                    const SizedBox(width: 12),
                    Expanded(child: categoryField),
                  ],
                ),
              const SizedBox(height: 14),
              if (isNarrow) ...[
                priceField,
                const SizedBox(height: 14),
                stockWidget,
              ] else
                Row(
                  children: [
                    Expanded(child: priceField),
                    const SizedBox(width: 12),
                    Expanded(child: stockWidget),
                  ],
                ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Đang mở bán (hiển thị trên gian hàng)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                value: _isAvailable,
                onChanged: (v) => setState(() {
                  _isAvailable = v;
                  _isDirty = true;
                }),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                onChanged: (_) => _markDirty(),
                decoration: const InputDecoration(
                  labelText: 'Mô tả sản phẩm',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Album ảnh sản phẩm (Chạm vào ảnh để đặt làm Ảnh bìa)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              const SizedBox(height: 10),
              if (constraints.maxWidth < 560) ...[
                imageUrlField,
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [addImageBtn, pickImageBtn],
                ),
              ] else
                Row(
                  children: [
                    Expanded(child: imageUrlField),
                    const SizedBox(width: 8),
                    addImageBtn,
                    const SizedBox(width: 8),
                    pickImageBtn,
                  ],
                ),
              const SizedBox(height: 12),
              if (_albumImages.isEmpty)
                const Text(
                  'Chưa có ảnh nào. Hãy tải ảnh từ máy hoặc dán URL để thêm ảnh bìa.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                )
              else
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (int i = 0; i < _albumImages.length; i++)
                      _AlbumThumbnailTile(
                        raw: _albumImages[i],
                        isCover: i == 0,
                        urlErrorTooltip: _urlErrorTooltip,
                        base64ErrorTooltip: _base64ErrorTooltip,
                        onTap: () {
                          if (i == 0) return;
                          setState(() {
                            final picked = _albumImages.removeAt(i);
                            _albumImages.insert(0, picked);
                            _isDirty = true;
                          });
                        },
                        onRemove: () => setState(() {
                          _albumImages.removeAt(i);
                          _isDirty = true;
                        }),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSpecsTab() {
    if (!_specsLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 520;
        final addCustomBtn = ElevatedButton(
          onPressed: () {
            final k = _customSpecKeyCtrl.text.trim();
            final v = _customSpecValCtrl.text.trim();
            if (k.isEmpty) return;
            setState(() {
              _removedSpecKeys.remove(k);
              _specCtrls.putIfAbsent(k, () => TextEditingController()).text = v;
              _customSpecKeyCtrl.clear();
              _customSpecValCtrl.clear();
              _isDirty = true;
            });
          },
          child: const Text('Thêm'),
        );

        return SingleChildScrollView(
          padding: EdgeInsets.all(isNarrow ? 14 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in _specCtrls.entries.toList())
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: isNarrow
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    specKeyLabels[entry.key] ?? entry.key,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                                  tooltip: 'Xoá thông số này',
                                  onPressed: () => setState(() {
                                    _removedSpecKeys.add(entry.key);
                                    entry.value.dispose();
                                    _specCtrls.remove(entry.key);
                                    _isDirty = true;
                                  }),
                                ),
                              ],
                            ),
                            TextFormField(
                              controller: entry.value,
                              onChanged: (_) => _markDirty(),
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: 'Nhập ${specKeyLabels[entry.key] ?? entry.key}...',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            SizedBox(
                              width: 150,
                              child: Text(
                                specKeyLabels[entry.key] ?? entry.key,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            Expanded(
                              child: TextFormField(
                                controller: entry.value,
                                onChanged: (_) => _markDirty(),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: 'Nhập ${specKeyLabels[entry.key] ?? entry.key}...',
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                              tooltip: 'Xoá thông số này',
                              onPressed: () => setState(() {
                                _removedSpecKeys.add(entry.key);
                                entry.value.dispose();
                                _specCtrls.remove(entry.key);
                                _isDirty = true;
                              }),
                            ),
                          ],
                        ),
                ),
              const Divider(height: 24),
              const Text(
                'Thêm thông số kỹ thuật tuỳ chỉnh',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              const SizedBox(height: 8),
              if (isNarrow) ...[
                TextField(
                  controller: _customSpecKeyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên thông số (vd: Trọng lượng)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customSpecValCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Giá trị (vd: 1.4 kg)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    addCustomBtn,
                  ],
                ),
              ] else
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customSpecKeyCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Tên thông số (vd: Trọng lượng)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _customSpecValCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Giá trị (vd: 1.4 kg)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    addCustomBtn,
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOptionsTab() {
    final basePrice =
        num.tryParse(_priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    return SellerOptionGroupsEditor(
      groups: _optionGroups,
      basePrice: basePrice,
      onMutated: (fn) => setState(() {
        fn();
        _isDirty = true;
      }),
    );
  }
}

class _AlbumThumbnailTile extends StatelessWidget {
  const _AlbumThumbnailTile({
    required this.raw,
    required this.isCover,
    required this.urlErrorTooltip,
    required this.base64ErrorTooltip,
    required this.onTap,
    required this.onRemove,
  });

  final String raw;
  final bool isCover;
  final String urlErrorTooltip;
  final String base64ErrorTooltip;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: AppProductImage(
            image: raw,
            width: 88,
            height: 88,
            borderRadius: BorderRadius.circular(10),
            borderColor: isCover ? AppColors.brand600 : const Color(0xFFE2E8F0),
            backgroundColor: const Color(0xFFF1F5F9),
            networkErrorTooltip: urlErrorTooltip,
            errorTooltip: base64ErrorTooltip,
          ),
        ),
        if (isCover)
          Positioned(
            left: 4,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.brand600,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'Ảnh bìa',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        Positioned(
          top: -6,
          right: -6,
          child: InkWell(
            onTap: onRemove,
            child: const CircleAvatar(
              radius: 11,
              backgroundColor: Colors.red,
              child: Icon(Icons.close, size: 13, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}
