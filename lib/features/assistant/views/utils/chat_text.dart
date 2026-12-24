import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/pressable.dart';

typedef CitationTap = void Function(int number);

class ChatText extends StatelessWidget {
  const ChatText({
    super.key,
    required this.text,
    this.citationNumbers = const <int>{},
    this.onCitation,
  });

  final String text;
  final Set<int> citationNumbers;
  final CitationTap? onCitation;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: AppTextStyles.body.copyWith(color: AppColors.ink),
        children: _spans(),
      ),
    );
  }

  List<InlineSpan> _spans() {
    final List<InlineSpan> spans = <InlineSpan>[];
    final RegExp token = RegExp(r'\*\*([^*]+)\*\*|\[(\d+)\]');
    int cursor = 0;
    for (final Match match in token.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final String? bold = match.group(1);
      final int? citation = int.tryParse(match.group(2) ?? '');
      if (bold != null) {
        spans.add(
          TextSpan(
            text: bold,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else if (citation != null && citationNumbers.contains(citation)) {
        spans.add(_citation(citation));
      } else {
        spans.add(TextSpan(text: match.group(0)));
      }
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return spans;
  }

  InlineSpan _citation(int number) {
    final VoidCallback? onTap = onCitation == null
        ? null
        : () => onCitation!(number);
    if (onTap == null) {
      return TextSpan(text: '[$number]');
    }
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: SizedBox.square(
        dimension: 22,
        child: OverflowBox(
          alignment: Alignment.center,
          minWidth: 44,
          maxWidth: 44,
          minHeight: 44,
          maxHeight: 44,
          child: Semantics(
            container: true,
            button: true,
            label: 'Xem căn số $number',
            onTap: onTap,
            child: ExcludeSemantics(
              child: LinkButton(
                onPressed: onTap,
                style: const ButtonStyle(
                  minimumSize: WidgetStatePropertyAll(Size.square(44)),
                  padding: WidgetStatePropertyAll(EdgeInsets.zero),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  '[$number]',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ChatListText extends StatelessWidget {
  const ChatListText({
    super.key,
    required this.text,
    this.citationNumbers = const <int>{},
    this.onCitation,
  });

  final String text;
  final Set<int> citationNumbers;
  final CitationTap? onCitation;

  String _plain(String value) => value
      .replaceAllMapped(
        RegExp(r'\*\*([^*]+)\*\*'),
        (Match match) => match.group(1)!,
      )
      .replaceAll(RegExp(r'\[\d+\]'), '');

  void _copy(BuildContext context, String value, {required bool whole}) {
    Clipboard.setData(ClipboardData(text: _plain(value)));
    if (whole) HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Đã sao chép')));
  }

  void _copyWholeMessage(BuildContext context) {
    _copy(context, text, whole: true);
  }

  @override
  Widget build(BuildContext context) {
    final List<String> lines = text.split('\n');
    return Semantics(
      onLongPress: () => _copyWholeMessage(context),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onLongPress: () => _copyWholeMessage(context),
        child: Pressable(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (int index = 0; index < lines.length; index++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: index == lines.length - 1 ? 0 : 4,
                  ),
                  child: ChatText(
                    text: lines[index].replaceFirst(
                      RegExp(r'^\s*[-*] '),
                      '•  ',
                    ),
                    citationNumbers: citationNumbers,
                    onCitation: onCitation,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
