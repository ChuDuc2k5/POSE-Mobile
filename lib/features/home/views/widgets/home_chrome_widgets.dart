import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/router/property_navigation.dart';
import '../../../property/models/property_filters.dart';
import '../../../search/views/filter_sheet.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({
    super.key,
    required this.initials,
    required this.onAccount,
  });

  final String initials;
  final VoidCallback onAccount;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: preferredSize.height,
      backgroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: 20,
      title: Text(
        'TERAVA',
        style: AppTextStyles.label.copyWith(
          fontSize: 17,
          letterSpacing: 2.8,
          fontWeight: FontWeight.w800,
        ),
      ),
      actions: <Widget>[
        Semantics(
          button: true,
          label: 'Tài khoản',
          child: IconButton(
            onPressed: onAccount,
            tooltip: 'Tài khoản',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.stone,
                border: Border.all(color: AppColors.line, width: .7),
                shape: BoxShape.circle,
              ),
              child: Text(
                initials,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
      ],
    );
  }
}

class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.onSearch,
    required this.onAssistant,
  });

  final VoidCallback onSearch;
  final VoidCallback onAssistant;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: _HeroSurface(onSearch: onSearch, onAssistant: onAssistant),
            ),
            const SizedBox(height: 34),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: HomeSearchBar(onSearch: onSearch),
        ),
      ],
    );
  }
}

class _HeroSurface extends StatelessWidget {
  const _HeroSurface({required this.onSearch, required this.onAssistant});

  final VoidCallback onSearch;
  final VoidCallback onAssistant;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: Image.asset('assets/images/apartment.webp', fit: BoxFit.cover),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  AppColors.heroOverlay,
                  Colors.transparent,
                  AppColors.heroOverlay,
                ],
                stops: <double>[0, .32, 1],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          top: 28,
          bottom: 28,
          child: Container(width: 3, color: AppColors.accent),
        ),
        IntrinsicHeight(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 348),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 27, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'HỆ THỐNG BẤT ĐỘNG SẢN / 001',
                    style: AppTextStyles.mono(
                      color: AppColors.onDarkMuted,
                      fontSize: 9,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Khám phá bất động sản cao cấp với TERAVA.',
                    style: AppTextStyles.heading.copyWith(
                      color: AppColors.onDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Thông tin minh bạch, tư vấn tận tâm.',
                    style: TextStyle(
                      color: AppColors.onDarkMuted,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _HeroButton(
                          label: 'Tìm bất động sản',
                          onPressed: onSearch,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _HeroButton(
                          label: 'Nhận tư vấn',
                          onPressed: onAssistant,
                          outline: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key, required this.onSearch});

  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 3,
      shadowColor: AppColors.ink.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 56,
        child: Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                button: true,
                label: 'Tìm theo khu vực, dự án',
                child: SizedBox.expand(
                  child: InkWell(
                    onTap: onSearch,
                    borderRadius: BorderRadius.circular(14),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            LucideIcons.search,
                            size: 19,
                            color: AppColors.muted,
                          ),
                          SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Tìm theo khu vực, dự án…',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'Mở bộ lọc bất động sản',
              child: IconButton(
                onPressed: () => _showFilters(context),
                tooltip: 'Bộ lọc',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.ink,
                  foregroundColor: AppColors.onDark,
                  minimumSize: const Size(44, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(LucideIcons.slidersHorizontal, size: 19),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }

  Future<void> _showFilters(BuildContext context) async {
    final Object? result = await showPropertyFilters(
      context,
      const PropertyFilters(),
    );
    if (result is PropertyFilters && context.mounted) {
      openResults(context, result);
    }
  }
}

class HomeFacts extends StatelessWidget {
  const HomeFacts({super.key, required this.typeCount, required this.total});

  final int? typeCount;
  final int? total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.line, width: .7),
          bottom: BorderSide(color: AppColors.line, width: .7),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: <Widget>[
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _Fact(label: 'LOẠI HÌNH', value: _typeValue),
              ),
            ),
            const _FactDivider(),
            const Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: _Fact(label: 'TRỢ LÝ AI', value: '24/7'),
              ),
            ),
            const _FactDivider(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _Fact(label: 'ĐANG ĐĂNG', value: _totalValue),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get _typeValue => typeCount == null ? '—' : '$typeCount loại hình';

  String get _totalValue => total == null ? '—' : '$total tin';
}

class HomeAssistantCard extends StatelessWidget {
  const HomeAssistantCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _DarkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            button: true,
            label: 'Mở Trợ lý AI',
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'TRỢ LÝ AI / 24/7',
                      style: AppTextStyles.mono(color: AppColors.onDarkMuted),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Hỏi Trợ lý AI về căn bạn quan tâm',
                      style: AppTextStyles.heading.copyWith(
                        color: AppColors.onDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                <String>[
                  'Căn hộ dưới 3 tỷ',
                  'Gần trung tâm Q.1',
                  'Đặt lịch xem nhà',
                ].map((String value) {
                  return _AssistantChip(label: value, onTap: onTap);
                }).toList(),
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            label: 'Mở Trợ lý AI',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.only(left: 14, right: 6),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: AppColors.onDarkMuted.withValues(alpha: .5),
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Nhập câu hỏi của bạn…',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.onDarkMuted,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          LucideIcons.arrowUp,
                          size: 17,
                          color: AppColors.onDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HomeBenefits extends StatelessWidget {
  const HomeBenefits({super.key});

  @override
  Widget build(BuildContext context) {
    const List<_Benefit> benefits = <_Benefit>[
      _Benefit(
        number: '01',
        icon: LucideIcons.fileCheck2,
        title: 'Thông tin minh bạch',
        body:
            'Tra cứu thông tin và tình trạng bất động sản trong cùng một nơi.',
      ),
      _Benefit(
        number: '02',
        icon: LucideIcons.handshake,
        title: 'Tư vấn chuyên nghiệp',
        body: 'Chia sẻ nhu cầu để đội ngũ tư vấn đồng hành cùng bạn.',
      ),
      _Benefit(
        number: '03',
        icon: LucideIcons.link,
        title: 'Chủ động kết nối',
        body: 'Hỏi Trợ lý AI và chọn lịch đi xem khi phù hợp.',
      ),
      _Benefit(
        number: '04',
        icon: LucideIcons.clock3,
        title: 'Đồng hành mọi lúc',
        body: 'Gợi ý bất động sản và đối chiếu ngân sách 24/7.',
      ),
    ];
    return Column(
      children: benefits
          .map((_Benefit benefit) => _BenefitRow(benefit: benefit))
          .toList(),
    );
  }
}

class HomeConsultationCard extends StatelessWidget {
  const HomeConsultationCard({
    super.key,
    required this.sectionNumber,
    required this.onTap,
  });

  final int sectionNumber;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _DarkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'PRIVATE ENQUIRY / ${sectionNumber.toString().padLeft(2, '0')}',
            style: AppTextStyles.mono(color: AppColors.onDarkMuted),
          ),
          const SizedBox(height: 10),
          Text(
            'Cần tư vấn dự án phù hợp?',
            style: AppTextStyles.heading.copyWith(color: AppColors.onDark),
          ),
          const SizedBox(height: 8),
          const Text(
            'Để lại nhu cầu, TERAVA sẽ kết nối bạn với bước tiếp theo phù hợp.',
            style: TextStyle(color: AppColors.onDarkMuted, height: 1.45),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.onDark,
                foregroundColor: AppColors.ink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Đăng ký tư vấn'),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.label,
    required this.onPressed,
    this.outline = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: outline ? Colors.transparent : AppColors.accent,
          foregroundColor: AppColors.onDark,
          side: outline ? const BorderSide(color: AppColors.onDark) : null,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label.copyWith(color: AppColors.onDark),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppTextStyles.mono(fontSize: 9)),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label.copyWith(fontSize: 14),
        ),
      ],
    );
  }
}

class _FactDivider extends StatelessWidget {
  const _FactDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, color: AppColors.line);
  }
}

class _DarkCard extends StatelessWidget {
  const _DarkCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Widget content = Padding(
      padding: const EdgeInsets.all(18),
      child: child,
    );
    return Material(
      color: AppColors.deep,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}

class _AssistantChip extends StatelessWidget {
  const _AssistantChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      onPressed: onTap,
      label: Text(label),
      labelStyle: const TextStyle(color: AppColors.onDark, fontSize: 12),
      side: BorderSide(color: AppColors.onDarkMuted.withValues(alpha: .55)),
      color: const WidgetStatePropertyAll<Color>(AppColors.deep),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    );
  }
}

class _Benefit {
  const _Benefit({
    required this.number,
    required this.icon,
    required this.title,
    required this.body,
  });

  final String number;
  final IconData icon;
  final String title;
  final String body;
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.benefit});

  final _Benefit benefit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line, width: .7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 28,
            child: Text(
              benefit.number,
              style: AppTextStyles.mono(color: AppColors.accent),
            ),
          ),
          Icon(benefit.icon, size: 20, color: AppColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(benefit.title, style: AppTextStyles.label),
                const SizedBox(height: 3),
                Text(benefit.body, style: AppTextStyles.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
