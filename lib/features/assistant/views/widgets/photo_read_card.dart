import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/choice_pill.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../controllers/chat_controller.dart';
import '../../models/chat_models.dart';
import '../../models/photo_chat_models.dart';
import '../utils/photo_edit.dart';
import 'photo_picker_sheet.dart';
import 'photo_read_card_fields.dart';

part 'photo_read_card_actions.dart';

class PhotoReadCard extends StatefulWidget {
  const PhotoReadCard({
    super.key,
    required this.message,
    required this.controller,
    required this.photos,
  });

  final ChatMessage message;
  final ChatController controller;
  final List<ChatPhoto> photos;

  @override
  State<PhotoReadCard> createState() => _PhotoReadCardState();
}

class _PhotoReadCardState extends State<PhotoReadCard>
    with AutomaticKeepAliveClientMixin<PhotoReadCard> {
  late Map<int, PhotoListing> _edited;
  late Map<int, PhotoListing> _original;
  late final TextEditingController _editorController;
  int _tab = 1;
  String? _editing;
  String _draft = '';
  String _prefill = '';
  String? _error;
  bool _open = false;

  /// Corrections survive a scroll through a long conversation.
  @override
  bool get wantKeepAlive => _open;

  void _show(bool open) {
    setState(() => _open = open);
    updateKeepAlive();
  }

  @override
  void initState() {
    super.initState();
    _edited = <int, PhotoListing>{
      for (final PhotoListing item in widget.message.photoAnswer!.listings)
        if (item.image != null) item.image!: item,
    };
    _original = <int, PhotoListing>{..._edited};
    _editorController = TextEditingController();
    _tab = _firstTab;
  }

  @override
  void dispose() {
    _editorController.dispose();
    super.dispose();
  }

  int get _firstTab {
    return widget.message.photoAnswer!.listings
            .firstWhereOrNull((PhotoListing item) => item.usable)
            ?.image ??
        widget.message.photoAnswer!.listings
            .map((PhotoListing item) => item.image)
            .whereType<int>()
            .firstOrNull ??
        1;
  }

  PhotoListing? get _current => _edited[_tab];

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final PhotoAnswer answer = widget.message.photoAnswer!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (!_open)
          Semantics(
            container: true,
            button: true,
            label: 'Kiểm tra thông tin đọc được',
            onTap: () => _show(true),
            child: ExcludeSemantics(
              child: LinkButton(
                onPressed: () => _show(true),
                child: const Text('Kiểm tra thông tin đọc được'),
              ),
            ),
          )
        else
          _card(context, answer),
      ],
    );
  }

  Widget _card(BuildContext context, PhotoAnswer answer) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text('Thông tin đọc được từ ảnh', style: AppTextStyles.label),
        if (_edited.length > 1) ...<Widget>[
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final int number in _edited.keys.toList()..sort())
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoicePill(
                      label: 'Ảnh $number',
                      selected: _tab == number,
                      enabled: _isUsable(number) && !_busy,
                      onPressed: () => _selectTab(number),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        for (final PhotoReadField field in _fields) _fieldRow(field),
        const SizedBox(height: 6),
        const Text(
          'AI có thể đọc sai, bạn kiểm tra lại giúp mình.',
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: 8),
        PrimaryButton(label: 'Xác nhận', onPressed: _busy ? null : _confirm),
        const SizedBox(height: 8),
        SecondaryButton(
          label: 'Gửi ảnh khác',
          onPressed: _busy ? null : _sendOther,
        ),
      ],
    ),
  );

  Widget _fieldRow(PhotoReadField field) {
    final PhotoListing? listing = _current;
    final String? value = listing == null ? null : field.read(listing);
    final bool editing = _editing == field.key;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: editing
          ? _editor(field)
          : Row(
              children: <Widget>[
                SizedBox(
                  width: 70,
                  child: Text(field.label, style: AppTextStyles.caption),
                ),
                Expanded(
                  child: Text(
                    value ?? 'Không thấy trong ảnh',
                    style: AppTextStyles.body.copyWith(
                      color: value == null ? AppColors.muted : AppColors.ink,
                      fontWeight: value == null ? null : FontWeight.w600,
                    ),
                  ),
                ),
                MotionIconButton(
                  icon: LucideIcons.pencil,
                  label: 'Sửa ${field.label.toLowerCase()}',
                  background: Colors.transparent,
                  onPressed: listing == null || _busy
                      ? null
                      : () => _startEdit(field, value),
                ),
              ],
            ),
    );
  }

  Widget _editor(PhotoReadField field) {
    if (field.choices != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(field.label, style: AppTextStyles.caption),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final String choice in field.choices!)
                ChoicePill(
                  label: choice,
                  selected: field.read(_current!) == choice,
                  enabled: !_busy,
                  onPressed: () => _choose(field, choice),
                ),
            ],
          ),
        ],
      );
    }
    return Row(
      children: <Widget>[
        SizedBox(
          width: 70,
          child: Text(field.label, style: AppTextStyles.caption),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Semantics(
              label: field.label,
              child: TextField(
                autofocus: true,
                controller: _editorController,
                textInputAction: TextInputAction.done,
                onChanged: (String value) => _draft = value,
                onSubmitted: (_) => _commit(field),
                decoration: InputDecoration(
                  errorText: _error,
                  errorMaxLines: 2,
                  isDense: true,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        MotionIconButton(
          icon: LucideIcons.check,
          label: 'Lưu ${field.label.toLowerCase()}',
          filled: true,
          background: AppColors.ink,
          onPressed: _busy ? null : () => _commit(field),
        ),
      ],
    );
  }

  List<PhotoReadField> get _fields => photoReadFields();
}
