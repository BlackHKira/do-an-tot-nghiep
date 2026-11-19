// lib/features/seller/widgets/seller_option_groups_editor.dart
// Trình chỉnh sửa các nhóm biến thể tuỳ chọn (Options & Choices) trong Form sản phẩm.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';

/// Controller tạm cho một lựa chọn biến thể.
class SellerOptionChoiceData {
  SellerOptionChoiceData({required String label, required double priceDiff})
      : labelCtrl = TextEditingController(text: label),
        priceDiffCtrl = TextEditingController(
          text: priceDiff == 0 ? '0' : formatThousands(priceDiff),
        );

  final TextEditingController labelCtrl;
  final TextEditingController priceDiffCtrl;

  void dispose() {
    labelCtrl.dispose();
    priceDiffCtrl.dispose();
  }

  ProductOptionChoice toChoice() {
    final diff =
        double.tryParse(priceDiffCtrl.text.replaceAll(RegExp(r'[^0-9-]'), '')) ??
            0;
    return ProductOptionChoice(label: labelCtrl.text.trim(), priceDiff: diff);
  }
}

/// Controller tạm cho một nhóm biến thể.
class SellerOptionGroupData {
  SellerOptionGroupData({
    required String name,
    List<SellerOptionChoiceData>? choices,
  })  : nameCtrl = TextEditingController(text: name),
        choices = choices ?? [];

  final TextEditingController nameCtrl;
  final List<SellerOptionChoiceData> choices;

  void dispose() {
    nameCtrl.dispose();
    for (final c in choices) {
      c.dispose();
    }
  }

  ProductOption toProductOption() => ProductOption(
        name: nameCtrl.text.trim(),
        choices: choices
            .where((c) => c.labelCtrl.text.trim().isNotEmpty)
            .map((c) => c.toChoice())
            .toList(),
      );
}

/// Tab chỉnh sửa nhóm biến thể tuỳ chọn + mẫu cấu hình nhanh ĐT / Laptop.
class SellerOptionGroupsEditor extends StatelessWidget {
  const SellerOptionGroupsEditor({
    super.key,
    required this.groups,
    required this.basePrice,
    required this.onMutated,
  });

  final List<SellerOptionGroupData> groups;
  final num basePrice;
  final ValueChanged<VoidCallback> onMutated;

  static const _phonePreset = [
    ('Phiên bản', [('128GB', 0.0), ('256GB', 2000000.0), ('512GB', 5000000.0)]),
    ('Màu sắc', [('Trắng', 0.0), ('Đen', 0.0), ('Tím', 0.0)]),
  ];

  static const _laptopPreset = [
    ('RAM', [('16GB', 0.0), ('32GB', 1500000.0)]),
    ('Ổ cứng SSD', [('512GB SSD', 0.0), ('1TB SSD', 1200000.0)]),
  ];

  void _applyPreset(List<(String, List<(String, double)>)> preset) {
    onMutated(() {
      for (final (groupName, items) in preset) {
        groups.add(
          SellerOptionGroupData(
            name: groupName,
            choices: [
              for (final (label, diff) in items)
                SellerOptionChoiceData(label: label, priceDiff: diff),
            ],
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 600;
    return SingleChildScrollView(
      padding: EdgeInsets.all(isCompact ? 14 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.smartphone, size: 16),
                label: const Text('Mẫu ĐT (Phiên bản + Màu)'),
                onPressed: () => _applyPreset(_phonePreset),
              ),
              ActionChip(
                avatar: const Icon(Icons.laptop_mac, size: 16),
                label: const Text('Mẫu Laptop (Cấu hình)'),
                onPressed: () => _applyPreset(_laptopPreset),
              ),
              OutlinedButton.icon(
                onPressed: () => onMutated(() {
                  groups.add(
                    SellerOptionGroupData(
                      name: '',
                      choices: [SellerOptionChoiceData(label: '', priceDiff: 0)],
                    ),
                  );
                }),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Thêm nhóm tuỳ chọn'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (int gi = 0; gi < groups.length; gi++) ...[
            _buildGroupCard(gi, groups[gi]),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _buildGroupCard(int gi, SellerOptionGroupData group) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: group.nameCtrl,
                  onChanged: (_) => onMutated(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Tên nhóm tuỳ chọn (vd: Màu sắc, RAM, Dung lượng...)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () => onMutated(() {
                  group.dispose();
                  groups.removeAt(gi);
                }),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (int ci = 0; ci < group.choices.length; ci++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildChoiceRow(group, ci),
            ),
          TextButton.icon(
            onPressed: () => onMutated(() {
              group.choices.add(SellerOptionChoiceData(label: '', priceDiff: 0));
            }),
            icon: const Icon(Icons.add, size: 17),
            label: const Text('Thêm lựa chọn'),
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceRow(SellerOptionGroupData group, int ci) {
    final choice = group.choices[ci];
    final labelField = TextField(
      controller: choice.labelCtrl,
      onChanged: (_) => onMutated(() {}),
      decoration: const InputDecoration(
        labelText: 'Tuỳ chọn',
        isDense: true,
        border: OutlineInputBorder(),
      ),
    );

    final diff = double.tryParse(
          choice.priceDiffCtrl.text.replaceAll(RegExp(r'[^0-9-]'), ''),
        ) ??
        0;
    final priceField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: choice.priceDiffCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            ThousandsSeparatorInputFormatter(),
          ],
          onChanged: (_) => onMutated(() {}),
          decoration: const InputDecoration(
            labelText: 'Chênh lệch giá (+đ)',
            isDense: true,
            border: OutlineInputBorder(),
          ),
        ),
        if (basePrice > 0)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              'Thành tiền: ${formatThousands(basePrice + diff)}đ',
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF059669),
              ),
            ),
          ),
      ],
    );

    final removeBtn = IconButton(
      icon: const Icon(
        Icons.remove_circle_outline,
        color: Colors.red,
        size: 20,
      ),
      onPressed: () => onMutated(() {
        choice.dispose();
        group.choices.removeAt(ci);
      }),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 460) {
          return Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: labelField),
                    const SizedBox(width: 4),
                    removeBtn,
                  ],
                ),
                const SizedBox(height: 8),
                priceField,
              ],
            ),
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 5, child: labelField),
            const SizedBox(width: 8),
            Expanded(flex: 4, child: priceField),
            removeBtn,
          ],
        );
      },
    );
  }
}
