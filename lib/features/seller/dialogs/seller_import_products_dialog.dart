// lib/features/seller/dialogs/seller_import_products_dialog.dart
// Hộp thoại nhập hàng loạt sản phẩm từ Excel / CSV.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/csv_exporter.dart';
import '../../../core/file_picker.dart';
import '../../../core/firebase_providers.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../catalog/catalog_providers.dart';
import '../seller_providers.dart';

typedef _ImportProductRow = ({
  String name,
  String sku,
  String categoryId,
  num price,
  int stock,
  String? description,
  String? imageData,
});

/// Dialog nhập sản phẩm hàng loạt từ file CSV/Excel.
class ImportProductsDialog extends ConsumerStatefulWidget {
  const ImportProductsDialog({super.key});

  @override
  ConsumerState<ImportProductsDialog> createState() =>
      _ImportProductsDialogState();
}

class _ImportProductsDialogState extends ConsumerState<ImportProductsDialog> {
  final _csvCtrl = TextEditingController();
  bool _isImporting = false;
  List<_ImportProductRow> _parsedItems = [];
  List<String> _parseErrors = [];

  @override
  void dispose() {
    _csvCtrl.dispose();
    super.dispose();
  }

  Future<void> _downloadTemplate() async {
    await CsvExporter.exportCsv(
      filename: 'Mau_Nhap_San_Pham.csv',
      headers: const [
        'Tên sản phẩm',
        'Mã SKU',
        'Mã danh mục',
        'Giá bán',
        'Tồn kho',
        'Mô tả',
        'Ảnh URL hoặc Base64',
      ],
      rows: const [
        [
          'Laptop Dell XPS 14 9440',
          'XPS14-U7',
          'laptop',
          '52990000',
          '10',
          'Màn hình 3.2K OLED 120Hz Core Ultra 7',
          '',
        ],
        [
          'Điện thoại ASUS ROG Phone 7',
          'ROG-P7-256',
          'phone',
          '18990000',
          '15',
          'Snapdragon 8 Gen 2 Pin 6000mAh',
          '',
        ],
      ],
    );
    if (!mounted) return;
    AppFeedback.showSnackBar(context, 'Đã tải xuống file mẫu Mau_Nhap_San_Pham.csv');
  }

  Future<void> _pickFile() async {
    try {
      final text = await pickCsvOrTextFile();
      if (text != null && text.trim().isNotEmpty) {
        _csvCtrl.text = text;
        _parseCsvContent(text);
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi đọc file: $e', isError: true);
      }
    }
  }

  List<String> _splitCsvLine(String line) {
    final result = <String>[];
    final buf = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          buf.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (ch == ',' && !inQuotes) {
        result.add(buf.toString().trim());
        buf.clear();
      } else {
        buf.write(ch);
      }
    }
    result.add(buf.toString().trim());
    return result;
  }

  void _parseCsvContent(String content) {
    final lines = content
        .split(RegExp(r'\r?\n'))
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lines.length <= 1) {
      setState(() {
        _parsedItems = [];
        _parseErrors = ['File rỗng hoặc chỉ có dòng tiêu đề.'];
      });
      return;
    }

    final items = <_ImportProductRow>[];
    final errors = <String>[];

    for (int i = 1; i < lines.length; i++) {
      final cols = _splitCsvLine(lines[i]);
      if (cols.length < 5) {
        errors.add('Dòng ${i + 1}: Thiếu cột bắt buộc (cần tối thiểu 5 cột).');
        continue;
      }
      final name = cols[0];
      final sku = cols[1];
      final categoryId = cols[2];
      final price = num.tryParse(cols[3].replaceAll(RegExp(r'[^0-9.]'), ''));
      final stock = int.tryParse(cols[4].replaceAll(RegExp(r'[^0-9]'), ''));
      final desc = cols.length > 5 && cols[5].isNotEmpty ? cols[5] : null;
      final img = cols.length > 6 && cols[6].isNotEmpty ? cols[6] : null;

      if (name.isEmpty || sku.isEmpty || categoryId.isEmpty) {
        errors.add('Dòng ${i + 1}: Tên, Mã SKU và Mã danh mục không được trống.');
        continue;
      }
      if (price == null || price <= 0) {
        errors.add('Dòng ${i + 1} ($sku): Giá bán "${cols[3]}" không hợp lệ.');
        continue;
      }
      if (stock == null || stock < 0) {
        errors.add('Dòng ${i + 1} ($sku): Tồn kho "${cols[4]}" không hợp lệ.');
        continue;
      }

      items.add((
        name: name,
        sku: sku,
        categoryId: categoryId,
        price: price,
        stock: stock,
        description: desc,
        imageData: img,
      ));
    }

    setState(() {
      _parsedItems = items;
      _parseErrors = errors;
    });
  }

  Future<void> _submitImport() async {
    if (_parsedItems.isEmpty || _isImporting) return;
    setState(() => _isImporting = true);
    try {
      final staffUid = ref.read(firebaseAuthProvider).currentUser?.uid ?? 'seller';
      final count = await ref.read(sellerRepositoryProvider).batchImportProducts(
            items: _parsedItems,
            staffUid: staffUid,
          );
      ref.read(catalogRepositoryProvider).invalidateProductCache();
      ref.invalidate(allCatalogProductsProvider);
      ref.invalidate(sellerProductsStreamProvider);
      if (mounted) {
        Navigator.pop(context);
        AppFeedback.showSnackBar(
          context,
          'Đã nhập thành công $count sản phẩm mới vào hệ thống!',
        );
      }
    } catch (e) {
      setState(() => _isImporting = false);
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi nhập sản phẩm: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 600;
    return Dialog(
      insetPadding: isCompact
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 20)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 700),
        child: Padding(
          padding: EdgeInsets.all(isCompact ? 16 : 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.upload_file_rounded, color: AppColors.brand600),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Nhập sản phẩm hàng loạt từ Excel / CSV',
                      style: TextStyle(
                        fontSize: isCompact ? 16 : 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isImporting ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isImporting ? null : _downloadTemplate,
                    icon: const Icon(Icons.download_rounded, size: 17),
                    label: const Text('Tải file mẫu (Mau_Nhap_San_Pham.csv)'),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isImporting ? null : _pickFile,
                    icon: const Icon(Icons.folder_open_rounded, size: 17),
                    label: const Text('Chọn file CSV từ máy'),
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
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _csvCtrl,
                        maxLines: 8,
                        onChanged: _parseCsvContent,
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                        decoration: const InputDecoration(
                          labelText: 'Nội dung CSV (có thể dán trực tiếp từ Excel/Notepad)',
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_parsedItems.isNotEmpty || _parseErrors.isNotEmpty) ...[
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            if (_parsedItems.isNotEmpty)
                              Chip(
                                backgroundColor: const Color(0xFFDCFCE7),
                                side: const BorderSide(color: Color(0xFF86EFAC)),
                                avatar: const Icon(
                                  Icons.check_circle,
                                  size: 16,
                                  color: Color(0xFF16A34A),
                                ),
                                label: Text(
                                  'Hợp lệ: ${_parsedItems.length} sản phẩm',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF166534),
                                  ),
                                ),
                              ),
                            if (_parseErrors.isNotEmpty)
                              Chip(
                                backgroundColor: const Color(0xFFFEE2E2),
                                side: const BorderSide(color: Color(0xFFFCA5A5)),
                                avatar: const Icon(
                                  Icons.error_outline,
                                  size: 16,
                                  color: Color(0xFFDC2626),
                                ),
                                label: Text(
                                  'Lỗi: ${_parseErrors.length} dòng',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF991B1B),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (_parseErrors.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _parseErrors.take(6).join('\n'),
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF991B1B),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: _isImporting ? null : () => Navigator.pop(context),
                      child: const Text('Huỷ'),
                    ),
                    ElevatedButton.icon(
                      onPressed:
                          _isImporting || _parsedItems.isEmpty ? null : _submitImport,
                      icon: const Icon(Icons.publish_rounded, size: 18),
                      label: Text('Nhập ${_parsedItems.length} sản phẩm'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
