part of 'info_screen.dart';

extension _InfoScreenSections on _InfoScreenState {
  Widget _buildMainContent(InfoTopicData data, {required bool isDesktop}) {
    final storeSettings = ref.watch(storeSettingsProvider).value;
    final dynamicJobs = ref.watch(careersStreamProvider).value;
    final hasDynamicJobs = dynamicJobs != null && dynamicJobs.isNotEmpty;
    final stores = ref.watch(_infoStoresStreamProvider).value;

    final leadText = (data.id == 'about' &&
            storeSettings != null &&
            storeSettings.aboutIntro.isNotEmpty)
        ? storeSettings.aboutIntro
        : data.lead;

    final effectiveBlocks = (data.id == 'about' &&
            storeSettings != null &&
            storeSettings.commitments.isNotEmpty)
        ? [
            InfoBlock(
              header: 'Cam kết của chúng tôi',
              items: storeSettings.commitments,
            ),
          ]
        : data.blocks;

    final totalJobCount =
        hasDynamicJobs ? dynamicJobs.length : (data.jobs?.length ?? 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeroCard(data, leadText: leadText, isDesktop: isDesktop),
        if (data.id == 'careers') ...[
          const SizedBox(height: 16),
          _buildCareerPerksStrip(isDesktop: isDesktop),
        ],
        if (effectiveBlocks != null)
          for (final block in effectiveBlocks)
            _buildSectionCard(
              title: block.header,
              child: Column(
                children: [
                  for (final item in block.items)
                    _CheckRow(text: item, isPositive: true, verticalPadding: 6),
                ],
              ),
            ),
        if (data.id == 'careers') ...[
          const SizedBox(height: 20),
          _buildCareersSectionHeader(totalJobCount),
          if (hasDynamicJobs)
            for (final job in dynamicJobs)
              _buildJobCard(
                title: job.title,
                pay: job.pay,
                description: job.description,
                requirements: job.requirements,
                isDynamic: true,
                isActive: job.isActive,
              )
          else if (data.jobs != null)
            for (final job in data.jobs!)
              _buildJobCard(
                title: job.title,
                pay: job.pay,
                description: job.description,
                requirements: job.requirements,
              ),
          _buildHiringProcessCard(isDesktop: isDesktop),
          _buildCareersFaqCard(),
        ],
        if (data.contactRows != null)
          _buildKeyValueSection(
            title: 'Thông tin liên hệ',
            rows: data.contactRows!,
            keyFontSize: 13.5,
            verticalPadding: 8,
          ),
        if (data.id == 'contact' && stores != null) ...[
          Builder(
            builder: (_) {
              final activeStores =
                  stores.where((s) => !s.isDeleted && s.isActive).toList();
              if (activeStores.isEmpty) return const SizedBox.shrink();
              return _buildStoresDirectoryCard(activeStores);
            },
          ),
        ],
        if (data.tableHead != null && data.tableRows != null)
          _buildSectionCard(
            title: 'Thời hạn bảo hành theo nhóm hàng',
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(12),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor:
                      WidgetStateProperty.all(AppColors.surfaceLow),
                  columnSpacing: 26,
                  columns: [
                    for (final head in data.tableHead!)
                      DataColumn(
                        label: Text(
                          head,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                  ],
                  rows: [
                    for (final row in data.tableRows!)
                      DataRow(
                        cells: [
                          DataCell(Text(
                            row[0],
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          )),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.emeraldBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                row[1],
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ),
                          ),
                          DataCell(Text(
                            row[2],
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.onSurfaceVariant,
                            ),
                          )),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        if (data.okConditions != null)
          _buildSectionCard(
            title: '✅ Được đổi trả khi',
            child: Column(
              children: [
                for (final item in data.okConditions!)
                  _CheckRow(text: item, isPositive: true, verticalPadding: 5),
              ],
            ),
          ),
        if (data.noConditions != null)
          _buildSectionCard(
            title: '⛔ Không áp dụng khi',
            child: Column(
              children: [
                for (final item in data.noConditions!)
                  _CheckRow(
                    text: item,
                    isPositive: false,
                    textColor: AppColors.onSurface,
                    verticalPadding: 5,
                  ),
              ],
            ),
          ),
        if (data.payMethods != null)
          _buildSectionCard(
            title: 'Hai hình thức thanh toán',
            child: Column(
              children: [
                for (final p in data.payMethods!)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.surfaceContainer),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (data.bankRows != null)
          _buildKeyValueSection(
            title: 'Thông tin tài khoản thụ hưởng',
            rows: data.bankRows!,
            keyFontSize: 13,
            verticalPadding: 7,
          ),
        if (data.id == 'track') _buildTrackOrderCard(),
        if (data.orderStatuses != null)
          _buildOrderStatusesCard(data.orderStatuses!),
        if (data.steps != null && data.orderStatuses == null)
          _buildStepsCard(data.steps!),
      ],
    );
  }

  Widget _buildStoresDirectoryCard(List<StoreItem> stores) {
    return _buildSectionCard(
      title: 'Hệ thống cửa hàng & chi nhánh',
      child: Column(
        children: [
          for (var i = 0; i < stores.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.surfaceContainer),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (stores[i].code.isNotEmpty) ...[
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
                            stores[i].code,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          stores[i].name,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Đang mở cửa',
                          style: TextStyle(
                            color: AppColors.emerald,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (stores[i].address.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '📍 ${stores[i].address}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      if (stores[i].phone.isNotEmpty)
                        Text(
                          '📞 ${stores[i].phone}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      if (stores[i].openingHours.isNotEmpty)
                        Text(
                          '🕒 ${stores[i].openingHours}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildKeyValueSection({
    required String title,
    required List<InfoKeyValue> rows,
    required double keyFontSize,
    required double verticalPadding,
  }) {
    return _buildSectionCard(
      title: title,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.surfaceLow),
            CustomerKVRow(
              label: rows[i].key,
              value: rows[i].value,
              labelStyle: TextStyle(
                fontSize: keyFontSize,
                color: AppColors.onSurfaceVariant,
              ),
              valueStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
              padding: EdgeInsets.symmetric(vertical: verticalPadding),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrackOrderCard() {
    void submit(String raw) {
      final code = raw.trim();
      GoRouter.maybeOf(context)?.go(
        code.isNotEmpty
            ? '/orders?q=${Uri.encodeComponent(code)}'
            : '/orders',
      );
    }

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: AppColors.line),
    );

    return _buildSectionCard(
      title: 'Nhập mã đơn hàng để tra cứu',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _trackController,
                  decoration: InputDecoration(
                    hintText: 'Ví dụ: DH2405',
                    hintStyle:
                        const TextStyle(fontSize: 13.5, color: AppColors.ink4),
                    filled: true,
                    fillColor: AppColors.surfaceLow,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: border,
                    enabledBorder: border,
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(
                        color: AppColors.navyPrimary,
                        width: 1.5,
                      ),
                    ),
                  ),
                  onSubmitted: (val) {
                    if (val.trim().isNotEmpty) submit(val);
                  },
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(120, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                onPressed: () => submit(_trackController.text),
                icon: const Icon(Icons.search_rounded, size: 18),
                label: const Text(
                  'Tra cứu',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Mã đơn hàng được hiển thị trong mục "Tài khoản ➔ Đơn hàng của tôi".',
            style: TextStyle(fontSize: 12, color: AppColors.ink3),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderStatusesCard(List<InfoOrderStatus> statuses) {
    return _buildSectionCard(
      title: 'Các giai đoạn của đơn hàng',
      child: Column(
        children: [
          for (final (i, st) in statuses.indexed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StepBadge(number: i + 1, size: 28, bordered: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            st.label,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            '(${st.code})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontFamily: 'monospace',
                              color: AppColors.ink4,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        st.description,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStepsCard(List<String> steps) {
    return _buildSectionCard(
      title: 'Quy trình thực hiện',
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StepBadge(number: i + 1, size: 24, bordered: false),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: AppColors.onSurface,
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

  Widget _buildSidebar(InfoTopicData current) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomerCard(
          padding: const EdgeInsets.all(18),
          radius: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'NỘI DUNG KHÁC',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink3,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 10),
              for (final topic in kInfoTopicOrder
                  .where((id) => id != current.id)
                  .map((id) => kInfoTopics[id]!)) ...[
                InkWell(
                  onTap: () => _goToTopic(topic.id),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 9,
                      horizontal: 6,
                    ),
                    child: Row(
                      children: [
                        Text(topic.icon, style: const TextStyle(fontSize: 16)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            topic.title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: AppColors.ink4,
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, thickness: 0.6, color: AppColors.line),
              ],
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(46),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  elevation: 0,
                ),
                onPressed: () => _handleCta(current),
                child: Text(
                  current.ctaLabel,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (current.note != null) ...[
                const SizedBox(height: 14),
                CustomerBanner(
                  bgColor: AppColors.surfaceLow,
                  borderColor: AppColors.primaryFixed,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: AppColors.navyPrimary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          current.note!,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.navyPrimary, AppColors.brand700],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.smart_toy_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Trợ lý AI 24/7',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Cần tư vấn sản phẩm, bảo hành hoặc kiểm tra tồn kho tức thì?',
                style: TextStyle(
                  color: Color(0xFFDDE1FF),
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => GoRouter.maybeOf(context)?.go('/chat'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.navyPrimary,
                    minimumSize: const Size.fromHeight(40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Mở AI Assistant',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
