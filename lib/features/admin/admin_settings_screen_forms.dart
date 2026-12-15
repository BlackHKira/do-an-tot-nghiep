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

class _ChatTokenUsageSection extends ConsumerStatefulWidget {
  const _ChatTokenUsageSection({required this.dailyLimit});

  final int dailyLimit;

  @override
  ConsumerState<_ChatTokenUsageSection> createState() =>
      _ChatTokenUsageSectionState();
}

class _ChatTokenUsageSectionState extends ConsumerState<_ChatTokenUsageSection> {
  int _weekOffset = 0; // 0: 7 ngày gần nhất, 1: tuần trước, ...
  String? _selectedDateId;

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

  String _formatDateId(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  List<ChatDailyUsage> _buildWeekWindow(
    DateTime vnNow,
    int weekOffset,
    Map<String, ChatDailyUsage> byDate,
  ) {
    return List<ChatDailyUsage>.generate(7, (index) {
      final daysBack = weekOffset * 7 + (6 - index);
      final d = vnNow.subtract(Duration(days: daysBack));
      final id = _formatDateId(d);
      return byDate[id] ?? ChatDailyUsage(dateId: id);
    });
  }

  Widget _buildChartContent(
    List<ChatDailyUsage> items,
    DateTime vnNow,
    String todayId,
    int dailyLimit, {
    String? notice,
  }) {
    final byDate = <String, ChatDailyUsage>{
      for (final item in items) item.dateId: item,
    };
    final days = _buildWeekWindow(vnNow, _weekOffset, byDate);
    final prevWeekDays = _buildWeekWindow(vnNow, _weekOffset + 1, byDate);

    final weekTotalTokens = days.fold<int>(0, (s, d) => s + d.totalTokens);
    final weekTotalRequests = days.fold<int>(0, (s, d) => s + d.requestCount);
    final prevWeekTotalTokens =
        prevWeekDays.fold<int>(0, (s, d) => s + d.totalTokens);
    final prevWeekTotalRequests =
        prevWeekDays.fold<int>(0, (s, d) => s + d.requestCount);

    final todayUsage = byDate[todayId] ?? ChatDailyUsage(dateId: todayId);
    final selectedUsage = _selectedDateId != null
        ? days.cast<ChatDailyUsage?>().firstWhere(
              (d) => d?.dateId == _selectedDateId,
              orElse: () => null,
            )
        : null;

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
    final rangeLabel = _weekOffset == 0
        ? '7 ngày gần nhất'
        : (_weekOffset == 1
            ? 'Tuần trước (${_shortDate(days.first.dateId)}–${_shortDate(days.last.dateId)})'
            : '$_weekOffset tuần trước (${_shortDate(days.first.dateId)}–${_shortDate(days.last.dateId)})');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Icon(
              Icons.bar_chart_rounded,
              size: 18,
              color: AppColors.navyPrimary,
            ),
            Text(
              'Thống kê Token AI ($rangeLabel)',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(width: 4),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                minimumSize: const Size(0, 28),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: _weekOffset < 7
                  ? () => setState(() {
                        _weekOffset++;
                        _selectedDateId = null;
                      })
                  : null,
              icon: const Icon(Icons.chevron_left, size: 16),
              label: const Text(
                'Tuần trước',
                style: TextStyle(fontSize: 11.5),
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                minimumSize: const Size(0, 28),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: _weekOffset > 0
                  ? () => setState(() {
                        _weekOffset--;
                        _selectedDateId = null;
                      })
                  : null,
              icon: const Icon(Icons.chevron_right, size: 16),
              label: const Text(
                'Tuần sau',
                style: TextStyle(fontSize: 11.5),
              ),
            ),
          ],
        ),
        if (notice != null) ...[
          const SizedBox(height: 6),
          Text(
            notice,
            style: const TextStyle(
              fontSize: 11.5,
              color: Colors.orange,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              'Tổng kỳ này: ${_formatCompact(weekTotalTokens)} token ($weekTotalRequests lượt)',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.navyPrimary,
              ),
            ),
            Text(
              'Kỳ liền trước: ${_formatCompact(prevWeekTotalTokens)} token ($prevWeekTotalRequests lượt)',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.outline,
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
            'Hạn mức hôm nay: ${todayUsage.totalTokens} / $dailyLimit token (${(ratio * 100).toStringAsFixed(1)}%) — Nhập: ${todayUsage.promptTokens} • Xuất: ${todayUsage.candidatesTokens}',
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.outline,
            ),
          ),
        ] else ...[
          const SizedBox(height: 4),
          Text(
            'Hôm nay ($todayId): ${todayUsage.totalTokens} token (${todayUsage.requestCount} lượt) — Nhập: ${todayUsage.promptTokens} • Xuất: ${todayUsage.candidatesTokens}',
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.outline,
            ),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: days.map((d) {
              final h = d.totalTokens > 0
                  ? (8 + (d.totalTokens / maxTokens) * 54)
                  : 4.0;
              final isToday = d.dateId == todayId;
              final isSelected = d.dateId == _selectedDateId;
              return Expanded(
                child: Tooltip(
                  message:
                      '${d.dateId} (ấn để xem chi tiết)\nTổng: ${d.totalTokens} token\nPrompt: ${d.promptTokens} • Output: ${d.candidatesTokens}\nSố lượt: ${d.requestCount}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => setState(() {
                      _selectedDateId = isSelected ? null : d.dateId;
                    }),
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
                              fontWeight: (isToday || isSelected)
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: (isToday || isSelected)
                                  ? AppColors.navyPrimary
                                  : AppColors.outline,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            height: h,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.flameBright
                                  : (isToday
                                      ? AppColors.navyPrimary
                                      : AppColors.navyPrimary.withValues(
                                          alpha: 0.45,
                                        )),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _shortDate(d.dateId),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: (isToday || isSelected)
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.flameBright
                                  : AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        if (selectedUsage != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Text(
              'Chi tiết ${selectedUsage.dateId}: Tổng ${selectedUsage.totalTokens} token • Prompt ${selectedUsage.promptTokens} • Output ${selectedUsage.candidatesTokens} • ${selectedUsage.requestCount} lượt hỏi',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final usageAsync = ref.watch(chatDailyUsageProvider);
    final vnNow = DateTime.now().toUtc().add(const Duration(hours: 7));
    final todayId = _formatDateId(vnNow);
    final dailyLimit = widget.dailyLimit;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: usageAsync.when(
        loading: () => _buildChartContent(
          const [],
          vnNow,
          todayId,
          dailyLimit,
          notice: 'Đang đồng bộ dữ liệu thống kê token từ Firestore...',
        ),
        error: (e, _) => _buildChartContent(
          const [],
          vnNow,
          todayId,
          dailyLimit,
          notice: e.toString().contains('permission-denied')
              ? 'Cần deploy firestore.rules mới để Admin đọc collection chat_usage.'
              : 'Chưa đọc được dữ liệu chat_usage: $e',
        ),
        data: (items) => _buildChartContent(items, vnNow, todayId, dailyLimit),
      ),
    );
  }
}

