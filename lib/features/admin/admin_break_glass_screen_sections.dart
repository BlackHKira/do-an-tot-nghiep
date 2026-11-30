part of 'admin_break_glass_screen.dart';

class _ComparisonPair extends StatelessWidget {
  const _ComparisonPair({
    required this.beforeLabel,
    required this.beforeValue,
    required this.afterLabel,
    required this.afterValue,
    required this.afterColor,
  });

  final String beforeLabel;
  final String beforeValue;
  final String afterLabel;
  final String afterValue;
  final Color afterColor;

  @override
  Widget build(BuildContext context) {
    Widget card(String label, String val, Color fg, Color bg, Color border) {
      return Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppColors.outline,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              val,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: card(
            beforeLabel,
            beforeValue,
            AppColors.onSurface,
            AppColors.surfaceLow,
            AppColors.line,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Icon(
            Icons.arrow_forward_rounded,
            size: 16,
            color: AppColors.outline,
          ),
        ),
        Expanded(
          child: card(
            afterLabel,
            afterValue,
            afterColor,
            AppColors.crimsonBg.withValues(alpha: 0.45),
            AppColors.crimson.withValues(alpha: 0.3),
          ),
        ),
      ],
    );
  }
}

class _SecurityBadge extends StatelessWidget {
  const _SecurityBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.crimsonBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.crimson.withValues(alpha: 0.3)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shield_rounded, color: AppColors.crimson, size: 14),
          SizedBox(width: 4),
          Text(
            'Admin Override',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: AppColors.crimson,
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakGlassSplitPane<T> extends StatefulWidget {
  const _BreakGlassSplitPane({
    super.key,
    required this.asyncItems,
    required this.errorPrefix,
    required this.leftTitle,
    required this.searchHint,
    required this.emptySelectionHint,
    required this.rightTitle,
    required this.reasonLabel,
    required this.reasonHint,
    required this.buttonColor,
    required this.buttonIcon,
    required this.buttonLabel,
    required this.clearSelectionOnSuccess,
    required this.itemId,
    required this.matchesSearch,
    required this.itemTitle,
    required this.itemSubtitle,
    required this.initialValueText,
    required this.buildSelectionSummary,
    required this.buildInputField,
    required this.onExecute,
    this.validateValue,
  });

  final AsyncValue<List<T>> asyncItems;
  final String errorPrefix;
  final String leftTitle;
  final String searchHint;
  final String emptySelectionHint;
  final String rightTitle;
  final String reasonLabel;
  final String reasonHint;
  final Color buttonColor;
  final IconData buttonIcon;
  final String buttonLabel;
  final bool clearSelectionOnSuccess;
  final String Function(T) itemId;
  final bool Function(T, String query) matchesSearch;
  final String Function(T) itemTitle;
  final String Function(T) itemSubtitle;
  final String Function(T) initialValueText;
  final List<Widget> Function(T, String currentValueText) buildSelectionSummary;
  final Widget Function(TextEditingController ctrl, ValueChanged<String> setVal)
      buildInputField;
  final String? Function(String value)? validateValue;
  final Future<String> Function(T item, String valueText, String reason) onExecute;

  @override
  State<_BreakGlassSplitPane<T>> createState() =>
      _BreakGlassSplitPaneState<T>();
}

class _BreakGlassSplitPaneState<T> extends State<_BreakGlassSplitPane<T>> {
  String _searchQuery = '';
  T? _selected;
  final _valueCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _valueCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, Color bg) {
    AppFeedback.showSnackBar(
      context,
      msg,
      isError: bg == AppColors.crimson,
      backgroundColor: bg == AppColors.crimson ? null : bg,
    );
  }

  Future<void> _submit() async {
    final item = _selected;
    if (item == null) return;
    final valErr = widget.validateValue?.call(_valueCtrl.text);
    if (valErr != null) {
      _showSnack(valErr, AppColors.crimson);
      return;
    }
    final reason = _reasonCtrl.text.trim();
    if (reason.isEmpty) {
      _showSnack(
        'BẮT BUỘC nhập lý do can thiệp Break-Glass!',
        AppColors.crimson,
      );
      return;
    }
    try {
      final successMsg = await widget.onExecute(item, _valueCtrl.text, reason);
      if (!mounted) return;
      _showSnack(successMsg, AppColors.emerald);
      setState(() {
        _reasonCtrl.clear();
        if (widget.clearSelectionOnSuccess) _selected = null;
      });
    } catch (e) {
      if (mounted) _showSnack('Lỗi: $e', AppColors.crimson);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.asyncItems.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(color: AppColors.navyPrimary),
        ),
      ),
      error: (e, _) => Center(
        child: Text(
          '${widget.errorPrefix}: $e',
          style: const TextStyle(color: AppColors.crimson),
        ),
      ),
      data: (all) {
        final q = _searchQuery.toLowerCase();
        final filtered = all.where((it) => widget.matchesSearch(it, q)).toList();

        final boxDeco = adminCardDecoration(radius: 14);

        return LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 760;
            final leftPane = Container(
              padding: EdgeInsets.all(isCompact ? 14 : 18),
              decoration: boxDeco,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.leftTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: adminInputDecoration(
                      hint: widget.searchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      isDense: true,
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: isCompact ? 260 : 380,
                    child: Material(
                      color: Colors.white,
                      child: ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final it = filtered[idx];
                          final isChosen = _selected != null &&
                              widget.itemId(_selected as T) == widget.itemId(it);
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            selected: isChosen,
                            selectedTileColor: AppColors.surfaceLow,
                            title: Text(
                              widget.itemTitle(it),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isChosen
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isChosen
                                    ? AppColors.navyPrimary
                                    : AppColors.onSurface,
                              ),
                            ),
                            subtitle: Text(
                              widget.itemSubtitle(it),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            onTap: () => setState(() {
                              _selected = it;
                              _valueCtrl.text = widget.initialValueText(it);
                            }),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );

            final rightPane = Container(
              padding: EdgeInsets.all(isCompact ? 14 : 20),
              decoration: boxDeco,
              child: _selected == null
                  ? Padding(
                      padding: EdgeInsets.all(isCompact ? 20 : 40),
                      child: Center(
                        child: Text(
                          widget.emptySelectionHint,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.rightTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _valueCtrl,
                          builder: (_, val, __) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: widget.buildSelectionSummary(
                              _selected as T,
                              val.text,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        widget.buildInputField(_valueCtrl, (val) {
                          setState(() => _valueCtrl.text = val);
                        }),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _reasonCtrl,
                          maxLines: 3,
                          decoration: adminInputDecoration(
                            label: widget.reasonLabel,
                            hint: widget.reasonHint,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: adminPrimaryButtonStyle(
                              backgroundColor: widget.buttonColor,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _submit,
                            icon: Icon(widget.buttonIcon),
                            label: Text(
                              widget.buttonLabel,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
            );

            if (isCompact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [leftPane, const SizedBox(height: 16), rightPane],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: leftPane),
                const SizedBox(width: 20),
                Expanded(flex: 4, child: rightPane),
              ],
            );
          },
        );
      },
    );
  }
}

class _BreakGlassAuditTrailSection extends ConsumerWidget {
  const _BreakGlassAuditTrailSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(breakGlassAuditLogsProvider);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: adminCardDecoration(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: const BoxDecoration(
              color: AppColors.canvas,
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.history_edu_rounded,
                      size: 19,
                      color: AppColors.crimson,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Nhật ký Break-Glass gần đây (Audit Trail)',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                adminPillBadge(
                  'Immutable / Append-only',
                  fg: AppColors.navyPrimary,
                  bg: AppColors.primaryFixed,
                  borderColor: Colors.transparent,
                  icon: Icons.lock_outline_rounded,
                  fontSize: 11,
                ),
              ],
            ),
          ),
          logsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.navyPrimary),
              ),
            ),
            error: (_, __) => const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Không tải được nhật ký Break-Glass.',
                style: TextStyle(fontSize: 12.5, color: AppColors.outline),
              ),
            ),
            data: (logs) {
              if (logs.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Chưa ghi nhận thao tác can thiệp Break-Glass nào gần đây.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < logs.take(8).length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: AppColors.crimsonBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.gavel_rounded,
                              size: 16,
                              color: AppColors.crimson,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      logs[i].action.toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.crimson,
                                      ),
                                    ),
                                    Text(
                                      logs[i].createdAt != null
                                          ? formatDateTime(logs[i].createdAt!)
                                          : 'Vừa xong',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.outline,
                                      ),
                                    ),
                                  ],
                                ),
                                if (logs[i].details != null &&
                                    logs[i].details!.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    logs[i].details!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                ],
                                if (logs[i].reason != null &&
                                    logs[i].reason!.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Lý do: "${logs[i].reason}" • ${logs[i].actorEmail ?? logs[i].userId}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
