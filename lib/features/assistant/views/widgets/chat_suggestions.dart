import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/link_button.dart';
import '../../controllers/chat_controller.dart';

class ChatSuggestions extends StatelessWidget {
  const ChatSuggestions({super.key, required this.chat});

  final ChatController chat;

  @override
  Widget build(BuildContext context) {
    const List<Map<String, Object>> data = <Map<String, Object>>[
      <String, Object>{
        'text': 'Căn hộ dưới 3,5 tỷ ở Thủ Đức',
        'icon': LucideIcons.building2,
      },
      <String, Object>{
        'text': 'Cho thuê căn hộ 2 phòng ngủ Quận 7',
        'icon': LucideIcons.keyRound,
      },
      <String, Object>{
        'text': 'Tư vấn đất nền TP.HCM',
        'icon': LucideIcons.landmark,
      },
      <String, Object>{
        'text': 'Mua nhà phố Quận 10',
        'icon': LucideIcons.house,
      },
    ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool oneColumn =
            constraints.maxWidth <= 320 &&
            MediaQuery.textScalerOf(context).scale(1) > 1.2;
        final List<Widget> cards = <Widget>[
          for (final Map<String, Object> item in data)
            _Suggestion(
              label: item['text']! as String,
              icon: item['icon']! as IconData,
              onTap: () => chat.send(item['text']! as String),
            ),
        ];
        if (oneColumn) {
          return Column(
            children: <Widget>[
              for (final Widget card in cards) ...<Widget>[
                card,
                const SizedBox(height: 10),
              ],
            ],
          );
        }
        return Column(
          children: <Widget>[
            for (int index = 0; index < cards.length; index += 2)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(child: cards[index]),
                      const SizedBox(width: 10),
                      Expanded(
                        child: index + 1 < cards.length
                            ? cards[index + 1]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HoverLift(
      child: Semantics(
        container: true,
        button: true,
        label: label,
        onTap: onTap,
        child: SizedBox(
          width: double.infinity,
          child: ExcludeSemantics(
            child: LinkButton(
              onPressed: onTap,
              style: ButtonStyle(
                minimumSize: const WidgetStatePropertyAll(Size.fromHeight(112)),
                padding: const WidgetStatePropertyAll(EdgeInsets.all(12)),
                alignment: Alignment.bottomLeft,
                backgroundColor: const WidgetStatePropertyAll(
                  AppColors.surface,
                ),
                side: const WidgetStatePropertyAll(
                  BorderSide(color: AppColors.line),
                ),
                shape: const WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.stone,
                    child: Icon(icon, size: 17, color: AppColors.ink),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    label,
                    textAlign: TextAlign.left,
                    style: AppTextStyles.label,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
