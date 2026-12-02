part of 'info_screen.dart';

extension _InfoScreenCareers on _InfoScreenState {
  Widget _buildCareerPerksStrip({required bool isDesktop}) {
    const perks = [
      (
        Icons.payments_outlined,
        AppColors.flameSoft,
        AppColors.flame,
        'Thu nhập cạnh tranh',
        'Thưởng KPI minh bạch theo năng lực & doanh số',
      ),
      (
        Icons.verified_user_outlined,
        AppColors.primaryFixed,
        AppColors.navyPrimary,
        '100% Đóng bảo hiểm',
        'Đào tạo chuẩn Apple AASP & chứng chỉ toàn cầu',
      ),
      (
        Icons.laptop_mac_rounded,
        AppColors.flameSoft,
        AppColors.flame,
        'Môi trường hiện đại',
        'Trang bị thiết bị làm việc, văn hóa trẻ trung',
      ),
      (
        Icons.celebration_outlined,
        AppColors.surfaceContainer,
        AppColors.navyPrimary,
        'Thưởng lễ & Tháng 13',
        'Review lương định kỳ & du lịch team hằng năm',
      ),
    ];

    if (isDesktop) {
      return Row(
        children: [
          for (var i = 0; i < perks.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: _perkTile(perks[i])),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _perkTile(perks[0])),
            const SizedBox(width: 10),
            Expanded(child: _perkTile(perks[1])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _perkTile(perks[2])),
            const SizedBox(width: 10),
            Expanded(child: _perkTile(perks[3])),
          ],
        ),
      ],
    );
  }

  Widget _perkTile(
    (IconData icon, Color bg, Color fg, String title, String desc) perk,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceContainer),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: perk.$2,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(perk.$1, size: 17, color: perk.$3),
          ),
          const SizedBox(height: 8),
          Text(
            perk.$4,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            perk.$5,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCareersSectionHeader(int totalCount) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Vị Trí Đang Mở Tuyển Dụng',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
              letterSpacing: -0.3,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primaryFixed,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            'Tất cả ($totalCount)',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.navyPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildJobCard({
    required String title,
    required String pay,
    required String description,
    required List<String> requirements,
    bool isDynamic = false,
    bool isActive = true,
  }) {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isDynamic) ...[
                      CustomerBadge(
                        label: isActive
                            ? 'Đang nhận hồ sơ'
                            : 'Tạm dừng nhận hồ sơ',
                        bgColor: isActive
                            ? AppColors.emeraldBg
                            : AppColors.amberBg,
                        borderColor: isActive
                            ? AppColors.emerald.withValues(alpha: 0.25)
                            : AppColors.amberWarn.withValues(alpha: 0.3),
                        fgColor: isActive
                            ? AppColors.emerald
                            : AppColors.amberWarn,
                        fontSize: 11,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              CustomerBadge(
                label: pay,
                bgColor: AppColors.flameSoft,
                fgColor: AppColors.flame,
                fontSize: 12,
                radius: 999,
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
          if (requirements.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'YÊU CẦU',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink3,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final rawReq in requirements)
                    _buildRequirementRow(CareerRequirement.parse(rawReq)),
                ],
              ),
            ),
          ],
          if (isDynamic) ...[
            const SizedBox(height: 12),
            if (isActive)
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: () => _showApplyDialog(jobTitle: title),
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Ứng tuyển vị trí này'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              )
            else
              const Text(
                '(Vị trí này tạm ngưng nhận hồ sơ hoặc đã tuyển đủ)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                  color: AppColors.ink3,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildRequirementRow(CareerRequirement req) {
    return _CheckRow(
      text: req.text,
      isPositive: req.isPositive,
      verticalPadding: 3,
      iconSize: 14,
      textSize: 13,
      lineHeight: 1.4,
      textColor: req.isPositive ? AppColors.onSurface : AppColors.crimson,
    );
  }

  Widget _buildHiringProcessCard({required bool isDesktop}) {
    const flowSteps = [
      ('01', 'Nộp hồ sơ nhanh', 'Gửi CV qua email hoặc gọi trực tiếp hotline'),
      ('02', 'Phỏng vấn 1:1', 'Trao đổi trực tiếp tại cửa hàng trong 24–48h'),
      ('03', 'Nhận việc & Đào tạo', 'Onboarding bài bản, hưởng lương ngay từ ngày 1'),
    ];

    return _buildSectionCard(
      title: 'Quy trình ứng tuyển 3 bước',
      child: isDesktop
          ? Row(
              children: [
                for (var i = 0; i < flowSteps.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: _hiringStepTile(flowSteps[i])),
                ],
              ],
            )
          : Column(
              children: [
                for (var i = 0; i < flowSteps.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _hiringStepTile(flowSteps[i]),
                ],
              ],
            ),
    );
  }

  Widget _hiringStepTile((String num, String title, String desc) step) {
    return Container(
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.navyPrimary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'BƯỚC ${step.$1}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            step.$2,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            step.$3,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCareersFaqCard() {
    const faqs = [
      (
        'Thời gian phản hồi kết quả hồ sơ là bao lâu?',
        'Bộ phận nhân sự xem xét hồ sơ hằng ngày và liên hệ hẹn phỏng vấn trong vòng 24 giờ làm việc.',
      ),
      (
        'Chưa có kinh nghiệm bán lẻ công nghệ có ứng tuyển được không?',
        'Hoàn toàn được! DHHShop có lộ trình đào tạo kiến thức sản phẩm & kỹ năng tư vấn từ cơ bản đến nâng cao.',
      ),
      (
        'Ứng viên cần chuẩn bị gì khi tới phỏng vấn trực tiếp?',
        'Bạn chỉ cần mang theo CCCD bản gốc để đối chiếu thông tin và tinh thần cầu tiến, nhiệt huyết.',
      ),
    ];

    return _buildSectionCard(
      title: 'Câu hỏi thường gặp (FAQ)',
      child: Material(
        color: Colors.white,
        child: Column(
          children: [
            for (var i = 0; i < faqs.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: AppColors.line),
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 10),
                  title: Text(
                    faqs[i].$1,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        faqs[i].$2,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.onSurfaceVariant,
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
    );
  }

}

class _ApplyInfoRow extends StatelessWidget {
  const _ApplyInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.navyPrimary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.text,
    required this.isPositive,
    required this.verticalPadding,
    this.iconSize = 15,
    this.textSize = 13.5,
    this.lineHeight = 1.45,
    this.textColor = AppColors.onSurface,
  });

  final String text;
  final bool isPositive;
  final double verticalPadding;
  final double iconSize;
  final double textSize;
  final double lineHeight;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isPositive ? '✓ ' : '✗ ',
            style: TextStyle(
              color: isPositive ? AppColors.emerald : AppColors.crimson,
              fontWeight: FontWeight.w800,
              fontSize: iconSize,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: textSize,
                height: lineHeight,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({
    required this.number,
    required this.size,
    required this.bordered,
  });

  final int number;
  final double size;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryFixed,
        shape: BoxShape.circle,
        border: bordered ? Border.all(color: AppColors.navyPrimary) : null,
      ),
      child: Text(
        '$number',
        style: TextStyle(
          fontSize: bordered ? 12.5 : 12,
          fontWeight: FontWeight.w800,
          color: AppColors.navyPrimary,
        ),
      ),
    );
  }
}
