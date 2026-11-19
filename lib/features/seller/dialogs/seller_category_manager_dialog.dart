// lib/features/seller/dialogs/seller_category_manager_dialog.dart
// Hộp thoại quản lý danh mục sản phẩm (Thêm / Sửa / Xoá danh mục).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../models/category.dart';
import '../../catalog/catalog_providers.dart';
import '../seller_providers.dart';

/// Dialog quản lý Danh mục sản phẩm.
class CategoryManagerDialog extends ConsumerStatefulWidget {
  const CategoryManagerDialog({super.key});

  @override
  ConsumerState<CategoryManagerDialog> createState() =>
      _CategoryManagerDialogState();
}

class _CategoryManagerDialogState extends ConsumerState<CategoryManagerDialog> {
  final _nameCtrl = TextEditingController();
  final _iconCtrl = TextEditingController(text: '📦');
  final _sortCtrl = TextEditingController(text: '10');
  String? _editingCategoryId;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _iconCtrl.dispose();
    _sortCtrl.dispose();
    super.dispose();
  }

  void _resetForm() {
    setState(() {
      _editingCategoryId = null;
      _nameCtrl.clear();
      _iconCtrl.text = '📦';
      _sortCtrl.text = '10';
    });
  }

  void _startEdit(Category c) {
    setState(() {
      _editingCategoryId = c.id;
      _nameCtrl.text = c.name;
      _iconCtrl.text = (c.icon?.isNotEmpty ?? false) ? c.icon! : '📦';
      _sortCtrl.text = '${c.sortOrder}';
    });
  }

  Future<void> _saveCategory() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Vui lòng nhập tên danh mục!',
        backgroundColor: const Color(0xFFD97706),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(sellerRepositoryProvider).saveCategory(
            categoryId: _editingCategoryId,
            name: name,
            sortOrder: int.tryParse(_sortCtrl.text.trim()) ?? 0,
            icon: _iconCtrl.text.trim(),
          );
      ref.invalidate(categoriesProvider);
      _resetForm();
      if (mounted) AppFeedback.showSnackBar(context, 'Đã lưu danh mục thành công!');
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi lưu danh mục: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteCategory(Category c) async {
    final ok = await AppFeedback.confirmDialog(
      context,
      title: 'Xoá danh mục',
      message: 'Bạn có chắc muốn xoá danh mục "${c.name}"?',
      confirmLabel: 'Xoá',
      isDestructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(sellerRepositoryProvider).deleteCategory(c.id);
      ref.invalidate(categoriesProvider);
      if (_editingCategoryId == c.id) _resetForm();
      if (mounted) AppFeedback.showSnackBar(context, 'Đã xoá danh mục "${c.name}".');
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi xoá danh mục: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final products = ref.watch(sellerProductsStreamProvider).value ?? [];
    final productCounts = <String, int>{};
    for (final p in products) {
      productCounts[p.categoryId] = (productCounts[p.categoryId] ?? 0) + 1;
    }

    final isCompact = MediaQuery.sizeOf(context).width < 600;
    final formCard = Container(
      padding: EdgeInsets.all(isCompact ? 12 : 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _editingCategoryId == null
                ? 'Thêm danh mục mới'
                : 'Chỉnh sửa danh mục',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final iconField = TextField(
                controller: _iconCtrl,
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  labelText: 'Icon',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              );
              final nameField = TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên danh mục *',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              );
              final sortField = TextField(
                controller: _sortCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Thứ tự',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              );

              if (constraints.maxWidth < 460) {
                return Column(
                  children: [
                    nameField,
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        SizedBox(width: 80, child: iconField),
                        const SizedBox(width: 10),
                        Expanded(child: sortField),
                      ],
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  SizedBox(width: 72, child: iconField),
                  const SizedBox(width: 10),
                  Expanded(child: nameField),
                  const SizedBox(width: 10),
                  SizedBox(width: 84, child: sortField),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_editingCategoryId != null)
                  TextButton(
                    onPressed: _isSaving ? null : _resetForm,
                    child: const Text('Huỷ sửa'),
                  ),
                ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveCategory,
                  icon: const Icon(Icons.save_outlined, size: 17),
                  label: Text(
                    _editingCategoryId == null ? 'Thêm danh mục' : 'Cập nhật',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    Widget buildCategoryList({bool shrinkWrap = false}) => categoriesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Lỗi tải danh mục: $e')),
          data: (cats) {
            if (cats.isEmpty) {
              return const Center(child: Text('Chưa có danh mục nào.'));
            }
            return ListView.separated(
              shrinkWrap: shrinkWrap,
              physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
              itemCount: cats.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, idx) {
                final c = cats[idx];
                final count = productCounts[c.id] ?? 0;
                return ListTile(
                  visualDensity: isCompact ? VisualDensity.compact : null,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: isCompact ? 4 : 12,
                  ),
                  leading: Text(
                    (c.icon?.isNotEmpty ?? false) ? c.icon! : '📦',
                    style: const TextStyle(fontSize: 22),
                  ),
                  title: Text(
                    c.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'ID: ${c.id} • Thứ tự: ${c.sortOrder} • $count SP',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Sửa danh mục',
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: AppColors.brand600,
                        ),
                        onPressed: () => _startEdit(c),
                      ),
                      IconButton(
                        tooltip: 'Xoá danh mục',
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: Colors.red,
                        ),
                        onPressed: () => _deleteCategory(c),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );

    return Dialog(
      insetPadding: isCompact
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 20)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660, maxHeight: 680),
        child: Padding(
          padding: EdgeInsets.all(isCompact ? 16 : 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.category_outlined, color: AppColors.brand600),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Quản lý Danh mục sản phẩm',
                      style: TextStyle(
                        fontSize: isCompact ? 16.5 : 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxHeight < 360) {
                      return SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            formCard,
                            const SizedBox(height: 14),
                            buildCategoryList(shrinkWrap: true),
                          ],
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        formCard,
                        const SizedBox(height: 14),
                        Expanded(child: buildCategoryList()),
                      ],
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
