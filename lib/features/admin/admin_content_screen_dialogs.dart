part of 'admin_content_screen.dart';

// ═════════════════════════════════════════════════════════════════════════════
// DIALOG: TẠO / SỬA TIN TUYỂN DỤNG
// ═════════════════════════════════════════════════════════════════════════════

class _CareerFormDialog extends StatefulWidget {
  const _CareerFormDialog({this.existing, required this.onSave});

  final CareerItem? existing;
  final Future<void> Function(
    String title,
    String pay,
    String description,
    List<String> requirements,
    String status,
  ) onSave;

  @override
  State<_CareerFormDialog> createState() => _CareerFormDialogState();
}

class _CareerFormDialogState extends State<_CareerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _payCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _newReqCtrl;
  late final TextEditingController _bulkPasteCtrl;
  late List<CareerRequirement> _reqList;
  bool _newReqIsPositive = true;
  bool _showBulkPaste = false;
  late String _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _titleCtrl = TextEditingController(text: ex?.title ?? '');
    _payCtrl = TextEditingController(text: ex?.pay ?? '4 – 5 triệu/tháng');
    _descCtrl = TextEditingController(text: ex?.description ?? '');
    _newReqCtrl = TextEditingController();
    _bulkPasteCtrl = TextEditingController();
    _reqList = (ex?.requirements ?? []).map(CareerRequirement.parse).toList();
    _status = ex?.status ?? 'active';
  }

  @override
  void dispose() {
    for (final c in [
      _titleCtrl,
      _payCtrl,
      _descCtrl,
      _newReqCtrl,
      _bulkPasteCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _addRequirement() {
    final text = _newReqCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _reqList.add(CareerRequirement(text: text, isPositive: _newReqIsPositive));
      _newReqCtrl.clear();
    });
  }

  void _importBulkPaste() {
    final text = _bulkPasteCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      for (final line
          in text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty)) {
        _reqList.add(CareerRequirement.parse(line));
      }
      _bulkPasteCtrl.clear();
      _showBulkPaste = false;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_newReqCtrl.text.trim().isNotEmpty) {
      _reqList.add(CareerRequirement(
        text: _newReqCtrl.text.trim(),
        isPositive: _newReqIsPositive,
      ));
      _newReqCtrl.clear();
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(
        _titleCtrl.text.trim(),
        _payCtrl.text.trim(),
        _descCtrl.text.trim(),
        _reqList.map((r) => r.toRawString()).toList(),
        _status,
      );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existing == null;
    return AlertDialog(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      insetPadding: adminDialogInsetPadding(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: adminDialogTitle(
        isNew ? Icons.add_circle_outline_rounded : Icons.edit_note_rounded,
        AppColors.navyPrimary,
        isNew ? 'Đăng Tin Tuyển Dụng Mới' : 'Chỉnh Sửa Tin Tuyển Dụng',
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _titleCtrl,
                  decoration: adminInputDecoration(
                    label: 'Vị trí / Chức danh tuyển dụng *',
                    hint: 'Ví dụ: Nhân viên bán hàng, Kỹ thuật viên IT',
                    prefixIcon: const Icon(Icons.badge_outlined),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Vui lòng nhập vị trí tuyển dụng'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _payCtrl,
                  decoration: adminInputDecoration(
                    label: 'Mức lương / Thu nhập *',
                    hint: 'Ví dụ: 4 – 5 triệu/tháng, Thỏa thuận',
                    prefixIcon: const Icon(Icons.payments_outlined),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Vui lòng nhập mức lương'
                      : null,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: adminCardDecoration(
                    color: AppColors.surfaceLow,
                    radius: 10,
                    shadow: false,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      const Text(
                        'Trạng thái tiếp nhận:',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final (key, label, selBg, selFg) in [
                            ('active', 'Đang tuyển', AppColors.emeraldBg, AppColors.emerald),
                            ('paused', 'Tạm dừng', AppColors.amberBg, AppColors.amberWarn),
                          ])
                            ChoiceChip(
                              label: Text(label),
                              selected: _status == key,
                              selectedColor: selBg,
                              labelStyle: TextStyle(
                                color: _status == key
                                    ? selFg
                                    : AppColors.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                              onSelected: (val) {
                                if (val) setState(() => _status = key);
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration: adminInputDecoration(
                    label: 'Mô tả công việc',
                    hint:
                        'Tư vấn khách tại quầy, gói hàng, hướng dẫn kiểm tra tem bảo hành...',
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: adminCardDecoration(
                    color: AppColors.surfaceLow,
                    radius: 10,
                    shadow: false,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Yêu cầu ứng viên (Bấm ✓ hoặc ✗ để đổi):',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () =>
                                setState(() => _showBulkPaste = !_showBulkPaste),
                            icon: Icon(
                              _showBulkPaste ? Icons.close : Icons.playlist_add,
                              size: 16,
                            ),
                            label: Text(
                              _showBulkPaste ? 'Đóng' : 'Dán nhiều dòng',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_showBulkPaste) ...[
                        TextFormField(
                          controller: _bulkPasteCtrl,
                          maxLines: 3,
                          decoration: adminInputDecoration(
                            hint:
                                'Dán nhiều dòng (Mỗi dòng một tiêu chí; có "!" hoặc "[x]" tự thành ✗ Đỏ)',
                            fillColor: Colors.white,
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            style: adminPrimaryButtonStyle(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            onPressed: _importBulkPaste,
                            child: const Text(
                              'Thêm các dòng này',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          InkWell(
                            onTap: () => setState(
                                () => _newReqIsPositive = !_newReqIsPositive),
                            borderRadius: BorderRadius.circular(8),
                            child: Tooltip(
                              message: _newReqIsPositive
                                  ? 'Đang chọn: ✓ Được làm / Nên có (Bấm để đổi thành ✗ Không nên có)'
                                  : 'Đang chọn: ✗ Không nên có / Tránh (Bấm để đổi thành ✓ Được làm)',
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: _newReqIsPositive
                                      ? AppColors.emeraldBg
                                      : AppColors.crimsonBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _newReqIsPositive
                                        ? AppColors.emerald.withValues(alpha: 0.3)
                                        : AppColors.crimson.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _newReqIsPositive
                                          ? Icons.check_circle_rounded
                                          : Icons.cancel_rounded,
                                      size: 16,
                                      color: _newReqIsPositive
                                          ? AppColors.emerald
                                          : AppColors.crimson,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _newReqIsPositive ? '✓ Nên có' : '✗ Tránh',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: _newReqIsPositive
                                            ? AppColors.emerald
                                            : AppColors.crimson,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _newReqCtrl,
                              decoration: adminInputDecoration(
                                hint: _newReqIsPositive
                                    ? 'Ví dụ: Có xe máy, Biết dùng vi tính...'
                                    : 'Ví dụ: Không được ngồi nhìn, Tránh đi muộn...',
                                fillColor: Colors.white,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                              onFieldSubmitted: (_) => _addRequirement(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: adminPrimaryButtonStyle(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                            ),
                            onPressed: _addRequirement,
                            child: const Text('Thêm'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_reqList.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Chưa có yêu cầu nào. Nhập vào ô trên và bấm "Thêm".',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.outline,
                            ),
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < _reqList.length; i++)
                              _CareerReqChip(
                                req: _reqList[i],
                                onToggle: () => setState(
                                  () => _reqList[i] = _reqList[i].toggle(),
                                ),
                                onDelete: () =>
                                    setState(() => _reqList.removeAt(i)),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          style: adminPrimaryButtonStyle(),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Text(isNew ? 'Đăng Bài' : 'Lưu Thay Đổi'),
        ),
      ],
    );
  }
}

