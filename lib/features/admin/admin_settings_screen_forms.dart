part of 'admin_settings_screen.dart';

// ═════════════════════════════════════════════════════════════════════════════
// CARD 4: CẤU HÌNH CHATBOT AI (SETTINGS/CHATBOT)
// ═════════════════════════════════════════════════════════════════════════════

class _ChatbotSettingsCard extends ConsumerStatefulWidget {
  const _ChatbotSettingsCard();

  @override
  ConsumerState<_ChatbotSettingsCard> createState() =>
      _ChatbotSettingsCardState();
}

class _ChatbotSettingsCardState extends ConsumerState<_ChatbotSettingsCard> {
  final _apiKeyCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _ragTopKCtrl = TextEditingController();
  final _maxTokensCtrl = TextEditingController();
  final _dailyTokenLimitCtrl = TextEditingController();
  final _welcomeCtrl = TextEditingController();
  final _suggestionsCtrl = TextEditingController();
  final _promptCtrl = TextEditingController();
  bool _enabled = true;
  bool _obscureApiKey = true;
  double _temperature = 0.7;
  bool _loaded = false;
  bool _geminiSecretLoaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _modelCtrl.dispose();
    _ragTopKCtrl.dispose();
    _maxTokensCtrl.dispose();
    _dailyTokenLimitCtrl.dispose();
    _welcomeCtrl.dispose();
    _suggestionsCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  void _populate(ChatbotSettings s, {String secretGeminiKey = ''}) {
    if (!_loaded) {
      _enabled = s.enabled;
      _apiKeyCtrl.text = secretGeminiKey.isNotEmpty ? secretGeminiKey : s.apiKey;
      if (secretGeminiKey.isNotEmpty) _geminiSecretLoaded = true;
      _modelCtrl.text = s.model;
      _temperature = s.temperature;
      _ragTopKCtrl.text = '${s.ragTopK}';
      _maxTokensCtrl.text = '${s.maxOutputTokens}';
      _dailyTokenLimitCtrl.text = '${s.dailyTokenLimit}';
      _welcomeCtrl.text = s.welcomeMessage;
      _suggestionsCtrl.text = s.suggestions.join('\n');
      _promptCtrl.text = s.systemPrompt;
      _loaded = true;
    } else if (!_geminiSecretLoaded && secretGeminiKey.isNotEmpty) {
      _apiKeyCtrl.text = secretGeminiKey;
      _geminiSecretLoaded = true;
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final suggestions = _suggestionsCtrl.text
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final updated = ChatbotSettings(
        enabled: _enabled,
        apiKey: _apiKeyCtrl.text.trim(),
        model: _modelCtrl.text.trim().isNotEmpty
            ? _modelCtrl.text.trim()
            : 'gemini-3.8-flash',
        temperature: _temperature,
        ragTopK: (int.tryParse(_ragTopKCtrl.text.trim()) ?? 5).clamp(1, 20),
        maxOutputTokens:
            (int.tryParse(_maxTokensCtrl.text.trim()) ?? 2048).clamp(128, 8192),
        dailyTokenLimit:
            (int.tryParse(_dailyTokenLimitCtrl.text.trim()) ?? 0)
                .clamp(0, 100000000),
        welcomeMessage: _welcomeCtrl.text.trim(),
        suggestions: suggestions,
        systemPrompt: _promptCtrl.text.trim(),
      );
      await runAdminActorAction<void>(
        ref: ref,
        context: context,
        successMessage: 'Đã lưu cấu hình Trợ lý Mua sắm AI (Chatbot).',
        action: (uid, email) async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.updateChatbotSettings(
            settings: updated,
            adminUid: uid,
            adminEmail: email,
            reason: 'Admin cập nhật cấu hình Chatbot AI',
          );
          await repo.updateIntegrationSecrets(
            geminiApiKey: _apiKeyCtrl.text.trim(),
            adminUid: uid,
            adminEmail: email,
            reason: 'Admin cập nhật Gemini API Key',
          );
          final proxyBase = normalizeGeminiProxyUrl(geminiProxyUrl);
          if (proxyBase.isNotEmpty) {
            try {
              final idToken =
                  await ref.read(firebaseAuthProvider).currentUser?.getIdToken();
              if (idToken != null && idToken.isNotEmpty) {
                await GeminiChatService.refreshProxyKeyCache(
                  proxyBaseUrl: proxyBase,
                  idToken: idToken,
                );
              }
            } catch (_) {}
          }
        },
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatAsync = ref.watch(chatbotSettingsProvider);
    final secretsAsync = ref.watch(integrationsSecretsProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 640;

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: adminCardDecoration(radius: 14),
      child: chatAsync.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(color: AppColors.navyPrimary),
          ),
        ),
        error: (e, _) => Text('Lỗi tải cấu hình Chatbot: $e'),
        data: (chat) {
          _populate(
            chat,
            secretGeminiKey: secretsAsync.value?.geminiApiKey ?? '',
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeading(
                Icons.smart_toy_outlined,
                AppColors.tertiary,
                '5. Cấu hình Trợ lý Mua sắm AI (settings/chatbot)',
                trailing: Switch(
                  value: _enabled,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.navyPrimary,
                  onChanged: (v) => setState(() => _enabled = v),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _apiKeyCtrl,
                obscureText: _obscureApiKey,
                decoration: adminInputDecoration(
                  label: 'Google Gemini API Key *',
                  hint: 'AIzaSy...',
                  isDense: true,
                ).copyWith(
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureApiKey
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                      color: AppColors.outline,
                    ),
                    onPressed: () =>
                        setState(() => _obscureApiKey = !_obscureApiKey),
                  ),
                  helperText:
                      'Lấy API Key miễn phí tại: https://aistudio.google.com/app/apikey',
                ),
              ),
              const SizedBox(height: 12),
              _responsiveFields(isMobile, [
                (
                  child: TextField(
                    controller: _modelCtrl,
                    decoration: adminInputDecoration(
                      label: 'Model LLM',
                      hint: 'VD: gemini-3.8-flash',
                      isDense: true,
                    ),
                  ),
                  flex: 2,
                ),
                (
                  child: TextField(
                    controller: _ragTopKCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: adminInputDecoration(
                      label: 'RAG Top-K sản phẩm',
                      isDense: true,
                    ),
                  ),
                  flex: 1,
                ),
                (
                  child: TextField(
                    controller: _maxTokensCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: adminInputDecoration(
                      label: 'Max Output Tokens',
                      hint: '128 – 8192',
                      isDense: true,
                    ),
                  ),
                  flex: 1,
                ),
                (
                  child: TextField(
                    controller: _dailyTokenLimitCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: adminInputDecoration(
                      label: 'Hạn mức Token/ngày',
                      hint: '0 = không giới hạn',
                      isDense: true,
                    ),
                  ),
                  flex: 1,
                ),
              ]),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Temperature: ${_temperature.toStringAsFixed(1)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: _temperature.clamp(0.0, 2.0),
                      min: 0.0,
                      max: 2.0,
                      divisions: 20,
                      activeColor: AppColors.navyPrimary,
                      onChanged: (v) => setState(() => _temperature = v),
                    ),
                  ),
                ],
              ),
              TextField(
                controller: _welcomeCtrl,
                maxLines: 2,
                decoration: adminInputDecoration(
                  label: 'Lời chào mặc định',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _suggestionsCtrl,
                maxLines: 3,
                decoration: adminInputDecoration(
                  label: 'Gợi ý câu hỏi nhanh (mỗi dòng 1 câu)',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _promptCtrl,
                maxLines: 2,
                decoration: adminInputDecoration(
                  label: 'System Prompt bổ sung (tuỳ chọn)',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  style: adminPrimaryButtonStyle(),
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(
                    _saving ? 'Đang lưu...' : 'Lưu cấu hình Chatbot',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: AppColors.outlineVariant),
              const SizedBox(height: 14),
              _ChatTokenUsageSection(
                dailyLimit:
                    int.tryParse(_dailyTokenLimitCtrl.text.trim()) ??
                        chat.dailyTokenLimit,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChatTokenUsageSection extends ConsumerWidget {
  const _ChatTokenUsageSection({required this.dailyLimit});

  final int dailyLimit;

  String _formatCompact(int value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}k';
    return '$value';
  }

  String _shortDate(String dateId) {
    final parts = dateId.split('-');
    if (parts.length == 3) return '${parts[2]}/${parts[1]}';
    return dateId;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usageAsync = ref.watch(chatDailyUsageProvider);
    final vnNow = DateTime.now().toUtc().add(const Duration(hours: 7));
    final todayId =
        '${vnNow.year.toString().padLeft(4, '0')}-${vnNow.month.toString().padLeft(2, '0')}-${vnNow.day.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: usageAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        error: (e, _) => Text(
          'Chưa đọc được thống kê token (chat_usage): $e',
          style: const TextStyle(fontSize: 12, color: AppColors.outline),
        ),
        data: (items) {
          final byDate = <String, ChatDailyUsage>{
            for (final item in items) item.dateId: item,
          };
          final days = List<ChatDailyUsage>.generate(7, (index) {
            final d = vnNow.subtract(Duration(days: 6 - index));
            final id =
                '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
            return byDate[id] ?? ChatDailyUsage(dateId: id);
          });

          final todayUsage = byDate[todayId] ?? ChatDailyUsage(dateId: todayId);
          final maxTokens = days.fold<int>(
            1,
            (prev, e) => e.totalTokens > prev ? e.totalTokens : prev,
          );
          final ratio = dailyLimit > 0
              ? (todayUsage.totalTokens / dailyLimit).clamp(0.0, 1.0)
              : 0.0;
          final barColor = ratio >= 0.9
              ? AppColors.err
              : (ratio >= 0.75 ? Colors.orange.shade700 : AppColors.navyPrimary);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.bar_chart_rounded,
                    size: 18,
                    color: AppColors.navyPrimary,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Thống kê Token AI (chat_usage • 7 ngày gần nhất)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    'Hôm nay: ${_formatCompact(todayUsage.totalTokens)} token (${todayUsage.requestCount} lượt)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: barColor,
                    ),
                  ),
                ],
              ),
              if (dailyLimit > 0) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 7,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hạn mức ngày: ${todayUsage.totalTokens} / $dailyLimit token (${(ratio * 100).toStringAsFixed(1)}%) — Nhập: ${todayUsage.promptTokens} • Xuất: ${todayUsage.candidatesTokens}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.outline,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 4),
                Text(
                  'Hạn mức ngày: Không giới hạn (nhập > 0 để bật chốt chặn) — Hôm nay: Nhập ${todayUsage.promptTokens} • Xuất ${todayUsage.candidatesTokens}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.outline,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                height: 96,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: days.map((d) {
                    final h = d.totalTokens > 0
                        ? (8 + (d.totalTokens / maxTokens) * 54)
                        : 4.0;
                    final isToday = d.dateId == todayId;
                    return Expanded(
                      child: Tooltip(
                        message:
                            '${d.dateId}\nTổng: ${d.totalTokens} token\nPrompt: ${d.promptTokens} • Output: ${d.candidatesTokens}\nSố lượt: ${d.requestCount}',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                d.totalTokens > 0
                                    ? _formatCompact(d.totalTokens)
                                    : '0',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: isToday
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isToday
                                      ? AppColors.navyPrimary
                                      : AppColors.outline,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                height: h,
                                decoration: BoxDecoration(
                                  color: isToday
                                      ? AppColors.navyPrimary
                                      : AppColors.navyPrimary.withValues(
                                          alpha: 0.45,
                                        ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _shortDate(d.dateId),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: isToday
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// CARD 5: CHIẾN DỊCH VOUCHER (SETTINGS/VOUCHERS)
// ═════════════════════════════════════════════════════════════════════════════

class _VoucherSettingsCard extends ConsumerStatefulWidget {
  const _VoucherSettingsCard();

  @override
  ConsumerState<_VoucherSettingsCard> createState() =>
      _VoucherSettingsCardState();
}

class _VoucherSettingsCardState extends ConsumerState<_VoucherSettingsCard> {
  bool _enabled = true;
  String? _defaultCode;
  List<VoucherItemConfig> _items = [];
  bool _loaded = false;
  bool _saving = false;

  void _populate(VoucherSettings s) {
    if (_loaded) return;
    _enabled = s.enabled;
    _defaultCode = s.defaultVoucherCode;
    _items = List<VoucherItemConfig>.from(s.items);
    _loaded = true;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final updated = VoucherSettings(
        enabled: _enabled,
        defaultVoucherCode: _defaultCode,
        items: _items,
      );
      await runAdminActorAction<void>(
        ref: ref,
        context: context,
        successMessage: 'Đã lưu cấu hình Voucher (${_items.length} mã).',
        action: (uid, email) =>
            ref.read(adminRepositoryProvider).updateVoucherSettings(
                  settings: updated,
                  adminUid: uid,
                  adminEmail: email,
                  reason: 'Admin cập nhật danh sách Voucher khuyến mãi',
                ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openVoucherDialog({VoucherItemConfig? existing, int? index}) {
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final badgeCtrl = TextEditingController(text: existing?.badge ?? 'Ưu đãi');
    final discountCtrl = TextEditingController(
      text: existing != null ? '${existing.discountAmount.round()}' : '100000',
    );
    final minOrderCtrl = TextEditingController(
      text: existing != null ? '${existing.minOrderAmount.round()}' : '0',
    );
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: adminDialogTitle(
          Icons.confirmation_number_outlined,
          AppColors.flame,
          existing == null ? 'Thêm mã Voucher' : 'Sửa mã ${existing.code}',
        ),
        content: adminDialogBody(
          maxWidth: 440,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: codeCtrl,
                  decoration: adminInputDecoration(
                    label: 'Mã Voucher *',
                    hint: 'VD: DHHFLASH2026',
                    isDense: true,
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Nhập mã voucher'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: titleCtrl,
                  decoration: adminInputDecoration(
                    label: 'Tiêu đề hiển thị *',
                    hint: 'VD: Giảm 100.000₫',
                    isDense: true,
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Nhập tiêu đề'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: subCtrl,
                  decoration: adminInputDecoration(
                    label: 'Mô tả điều kiện',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: discountCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: adminInputDecoration(
                          label: 'Mức giảm (₫)',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: minOrderCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: adminInputDecoration(
                          label: 'Đơn tối thiểu (₫)',
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: badgeCtrl,
                  decoration: adminInputDecoration(
                    label: 'Nhãn Badge',
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: adminPrimaryButtonStyle(),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final item = VoucherItemConfig(
                code: codeCtrl.text.trim().toUpperCase(),
                title: titleCtrl.text.trim(),
                subtitle: subCtrl.text.trim(),
                badge: badgeCtrl.text.trim(),
                discountAmount: num.tryParse(discountCtrl.text.trim()) ?? 0,
                minOrderAmount: num.tryParse(minOrderCtrl.text.trim()) ?? 0,
                enabled: existing?.enabled ?? true,
              );
              setState(() {
                if (index != null) {
                  _items[index] = item;
                } else {
                  _items.add(item);
                }
              });
              Navigator.pop(ctx);
              _save();
            },
            child: const Text('Lưu Voucher'),
          ),
        ],
      ),
    ).whenComplete(() {
      for (final c in [
        codeCtrl,
        titleCtrl,
        subCtrl,
        badgeCtrl,
        discountCtrl,
        minOrderCtrl,
      ]) {
        c.dispose();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final voucherAsync = ref.watch(voucherSettingsProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 640;

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: adminCardDecoration(radius: 14),
      child: voucherAsync.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(color: AppColors.navyPrimary),
          ),
        ),
        error: (e, _) => Text('Lỗi tải Voucher: $e'),
        data: (vouchers) {
          _populate(vouchers);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeading(
                Icons.confirmation_number_outlined,
                AppColors.flame,
                '6. Chiến dịch Voucher & Mã giảm giá (settings/vouchers)',
                trailing: Switch(
                  value: _enabled,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.navyPrimary,
                  onChanged: (v) => setState(() => _enabled = v),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _openVoucherDialog(),
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('Thêm mã Voucher'),
                    style: adminOutlinedButtonStyle(
                      foregroundColor: AppColors.navyPrimary,
                      backgroundColor: AppColors.surfaceLow,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: adminPrimaryButtonStyle(),
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(
                      _saving ? 'Đang lưu...' : 'Lưu danh sách Voucher',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Container(
                      width: isMobile ? double.infinity : 280,
                      padding: const EdgeInsets.all(12),
                      decoration: adminCardDecoration(
                        color: AppColors.surfaceLow,
                        radius: 12,
                        shadow: false,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.navyPrimary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _items[i].code,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Switch(
                                value: _items[i].enabled,
                                activeThumbColor: Colors.white,
                                activeTrackColor: AppColors.emerald,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                onChanged: (val) => setState(
                                  () => _items[i] =
                                      _items[i].copyWith(enabled: val),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _items[i].title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: AppColors.flame,
                            ),
                          ),
                          if (_items[i].subtitle.isNotEmpty)
                            Text(
                              _items[i].subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => setState(() {
                                  _defaultCode = _defaultCode == _items[i].code
                                      ? null
                                      : _items[i].code;
                                }),
                                child: adminPillBadge(
                                  _defaultCode == _items[i].code
                                      ? '★ Mặc định'
                                      : 'Đặt mặc định',
                                  fg: _defaultCode == _items[i].code
                                      ? AppColors.navyPrimary
                                      : AppColors.outline,
                                  bg: _defaultCode == _items[i].code
                                      ? AppColors.primaryFixed
                                      : Colors.white,
                                  fontSize: 10.5,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton(
                                    onPressed: () => _openVoucherDialog(
                                      existing: _items[i],
                                      index: i,
                                    ),
                                    child: const Text(
                                      'Sửa',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        setState(() => _items.removeAt(i)),
                                    child: const Text(
                                      'Xoá',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.crimson,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
