import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

class BrandTile extends StatelessWidget {
  const BrandTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.brandTile,
        borderRadius: BorderRadius.circular(10),
      ),
      child: SvgPicture.asset(
        'assets/images/terava_mark.svg',
        width: 24,
        height: 24,
        semanticsLabel: 'TERAVA',
      ),
    );
  }
}
