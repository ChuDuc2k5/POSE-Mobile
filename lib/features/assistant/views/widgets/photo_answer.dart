import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/choice_pill.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../controllers/chat_controller.dart';
import '../../models/chat_models.dart' hide ChatChoices;
import '../../models/photo_chat_models.dart';
import '../utils/chat_text.dart';
import 'chat_cards.dart';
import 'chat_choices.dart';
import 'photo_comparison.dart';
import 'photo_picker_sheet.dart';
import 'photo_read_card.dart';

/// The table takes the whole width, above the assistant's words.
Widget? photoAnswerTable(ChatMessage message, List<ChatPhoto> photos) {
  final PhotoComparison? comparison = message.photoAnswer?.comparison;
  if (message.photoAnswer?.status != PhotoStatus.ok ||
      comparison == null ||
      comparison.columns.length < 2) {
    return null;
  }
  return PhotoComparisonView(
    comparison: comparison,
    photos: photos,
    sources: message.sources,
  );
}

class PhotoAnswerContent extends StatefulWidget {
  const PhotoAnswerContent({
    super.key,
    required this.message,
    required this.controller,
    required this.latest,
    required this.choicesEnabled,
    this.selectedChoice,
  });

  final ChatMessage message;
  final ChatController controller;
  final bool latest;
  final bool choicesEnabled;
  final String? selectedChoice;

  @override
  State<PhotoAnswerContent> createState() => _PhotoAnswerContentState();
}

class _PhotoAnswerContentState extends State<PhotoAnswerContent> {
  bool _showRelated = false;

  @override
  Widget build(BuildContext context) {
    final PhotoAnswer answer = widget.message.photoAnswer!;
    final List<ChatPhoto> photos = widget.controller.photosFor(widget.message);
    return switch (answer.status) {
      PhotoStatus.needsGrouping => _grouping(answer, photos),
      PhotoStatus.unreadable || PhotoStatus.notProperty => _invalid(),
      PhotoStatus.ok => _ok(answer, photos),
    };
  }

  Widget _reply() => widget.message.text.isEmpty
      ? const SizedBox.shrink()
      : ChatListText(text: widget.message.text);

  Widget _grouping(PhotoAnswer answer, List<ChatPhoto> photos) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      _reply(),
      _badPhotoNotice(answer, photos),
      if (widget.message.choices != null)
        ChatChoices(
          choices: widget.message.choices!,
          omitQuestion: true,
          enabled: widget.choicesEnabled && widget.latest,
          selected: widget.selectedChoice,
          onChoice: (String choice) => widget.controller.choosePhotoMode(
            widget.message.id,
            same: choice == 'Cùng một căn',
          ),
        ),
      _badPhotoButtons(answer, photos),
    ],
  );

  Widget _invalid() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      _reply(),
      if (widget.latest)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              ChoicePill(label: 'Gửi ảnh khác', onPressed: _sendOther),
              ChoicePill(
                label: 'Nhập mô tả',
                onPressed: widget.controller.requestComposerFocus,
              ),
            ],
          ),
        ),
    ],
  );

  Widget _ok(PhotoAnswer answer, List<ChatPhoto> photos) {
    final PhotoComparison? comparison = answer.comparison;
    final bool hasData = answer.listings.any(
      (PhotoListing item) => item.usable,
    );
    final bool table = comparison != null && comparison.columns.length > 1;
    final List<Widget> children = <Widget>[];
    children.add(_reply());
    if (!table && comparison?.columns.length == 1) {
      final PhotoColumn column = comparison!.columns.single;
      final ChatSource? exact = _sourceFor(column);
      if (column.isTerava && exact != null) {
        children.add(const SizedBox(height: 12));
        children.add(
          ChatPropertyCarousel(
            sources: <ChatSource>[exact],
            label: 'Có trên TERAVA',
          ),
        );
      }
      if (_relatedSources.isNotEmpty) {
        if (exact != null) {
          children.add(const SizedBox(height: 12));
          children.add(
            const Text('Căn tương tự trên TERAVA', style: AppTextStyles.label),
          );
        }
        children.add(const SizedBox(height: 8));
        children.add(
          ChatPropertyCarousel(sources: _relatedSources, label: 'Tương tự'),
        );
      }
    }
    if (table && _relatedSources.isNotEmpty) {
      children.add(const SizedBox(height: 10));
      if (!_showRelated) {
        children.add(
          SecondaryButton(
            label: 'Tìm căn tương tự',
            onPressed: () => setState(() => _showRelated = true),
          ),
        );
      } else {
        children.add(
          ChatPropertyCarousel(sources: _relatedSources, label: 'Tương tự'),
        );
      }
    }
    if (widget.latest && hasData) {
      children.add(const SizedBox(height: 10));
      children.add(
        PhotoReadCard(
          message: widget.message,
          controller: widget.controller,
          photos: photos,
        ),
      );
    }
    children.add(_badPhotoButtons(answer, photos));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _badPhotoNotice(PhotoAnswer answer, List<ChatPhoto> photos) {
    if (!widget.latest || photos.isEmpty) return const SizedBox.shrink();
    final List<PhotoListing> bad = _badListings(answer);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final PhotoListing item in bad)
          _notice(
            item.isProperty == false
                ? 'Ảnh ${item.image} không phải ảnh bất động sản.'
                : 'Ảnh ${item.image} bị mờ, mình chưa đọc được.',
          ),
      ],
    );
  }

  Widget _badPhotoButtons(PhotoAnswer answer, List<ChatPhoto> photos) {
    if (!widget.latest || photos.isEmpty) return const SizedBox.shrink();
    final List<PhotoListing> bad = _badListings(answer);
    if (bad.isEmpty) return const SizedBox.shrink();
    return Column(
      children: <Widget>[
        for (final PhotoListing item in bad)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SecondaryButton(
              label: 'Thay ảnh ${item.image}',
              onPressed: () => _replace(item.image ?? 0),
            ),
          ),
      ],
    );
  }

  List<PhotoListing> _badListings(PhotoAnswer answer) => answer.listings
      .where(
        (PhotoListing item) => item.readable != true || item.isProperty != true,
      )
      .toList(growable: false);

  Widget _notice(String text) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.accentSoft,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: <Widget>[
        const Icon(LucideIcons.circleAlert, size: 18, color: AppColors.accent),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: AppTextStyles.caption)),
      ],
    ),
  );

  Future<void> _sendOther() async {
    await chooseAssistantPhotoSource(
      context,
      hasCamera: widget.controller.hasCamera,
      onSelected: (PhotoSourceChoice choice) =>
          choice == PhotoSourceChoice.camera
          ? widget.controller.addFromCamera()
          : widget.controller.addFromGallery(),
    );
  }

  Future<void> _replace(int number) async {
    await chooseAssistantPhotoSource(
      context,
      hasCamera: widget.controller.hasCamera,
      onSelected: (PhotoSourceChoice choice) =>
          widget.controller.replacePhoto(widget.message.id, number, choice),
    );
  }

  ChatSource? _sourceFor(PhotoColumn column) {
    if (column.propertyId == null) return null;
    for (final ChatSource source in widget.message.sources) {
      if (source.property.id == column.propertyId) return source;
    }
    return null;
  }

  List<ChatSource> get _relatedSources {
    final Set<String> exact = widget.message.sources
        .map((ChatSource item) => item.property.id)
        .toSet();
    return widget.message.related
        .where((ChatSource item) => !exact.contains(item.property.id))
        .toList(growable: false);
  }
}
