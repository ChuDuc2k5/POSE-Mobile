import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/choice_pill.dart';
import '../../../../core/widgets/entrance.dart';
import '../../models/chat_models.dart' as models;

class ChatChoices extends StatefulWidget {
  const ChatChoices({
    super.key,
    required this.choices,
    required this.onChoice,
    required this.omitQuestion,
    required this.enabled,
    this.selected,
  });

  final models.ChatChoices choices;
  final ValueChanged<String> onChoice;
  final bool omitQuestion;
  final bool enabled;
  final String? selected;

  @override
  State<ChatChoices> createState() => _ChatChoicesState();
}

class _ChatChoicesState extends State<ChatChoices> {
  String? _local;

  @override
  void didUpdateWidget(covariant ChatChoices oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool changed =
        oldWidget.choices.question != widget.choices.question ||
        oldWidget.choices.options.length != widget.choices.options.length ||
        oldWidget.choices.options.asMap().entries.any(
          (MapEntry<int, String> entry) =>
              entry.value != widget.choices.options[entry.key],
        );
    if (changed) _local = null;
  }

  @override
  Widget build(BuildContext context) {
    final String? selected = widget.selected ?? _local;
    final bool active = widget.enabled && selected == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 12),
        if (!widget.omitQuestion && widget.choices.question.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(widget.choices.question),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (int index = 0; index < widget.choices.options.length; index++)
              Entrance(
                index: index,
                child: ChoicePill(
                  label: widget.choices.options[index],
                  selected: widget.choices.options[index] == selected,
                  enabled: active,
                  onPressed: () => _choose(widget.choices.options[index]),
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _choose(String value) {
    if (!widget.enabled || widget.selected != null || _local != null) return;
    setState(() => _local = value);
    widget.onChoice(value);
  }
}
