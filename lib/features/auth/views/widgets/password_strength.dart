import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';

class PasswordStrength extends StatelessWidget {
  const PasswordStrength({super.key, required this.password});

  final TextEditingController password;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: password,
      builder: (_, _) {
        final int score = _score(password.text);
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  ...List<Widget>.generate(4, (int index) {
                    final Color targetColor = index < score
                        ? AppColors.success
                        : AppColors.stone;
                    return Expanded(
                      child: AnimatedContainer(
                        height: 4,
                        margin: EdgeInsets.only(right: index == 3 ? 0 : 4),
                        duration: AppMotion.duration(context, AppMotion.fast),
                        curve: AppMotion.standard,
                        decoration: BoxDecoration(
                          color: targetColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      'Ít nhất 12 ký tự · Không dùng thông tin dễ đoán',
                      style: AppTextStyles.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (score > 0) ...<Widget>[
                    const SizedBox(width: 8),
                    Text(_strengthLabel(score), style: AppTextStyles.caption),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  int _score(String value) {
    if (value.isEmpty) {
      return 0;
    }
    if (value.length < 12) {
      return 1;
    }
    int score = 1;
    if (RegExp('[A-Z]').hasMatch(value)) {
      score++;
    }
    if (RegExp('[0-9]').hasMatch(value)) {
      score++;
    }
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(value)) {
      score++;
    }
    return score;
  }

  String _strengthLabel(int score) {
    switch (score) {
      case 1:
        return 'Yếu';
      case 2:
        return 'Trung bình';
      case 3:
        return 'Khá mạnh';
      default:
        return 'Mạnh';
    }
  }
}
