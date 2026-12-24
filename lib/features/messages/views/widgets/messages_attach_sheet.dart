import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../../../core/widgets/pressable.dart';
import '../../controllers/message_attachments_controller.dart';
import '../../models/saved_home.dart';

enum AttachSource { gallery, camera, home }

class AttachChoice {
  const AttachChoice(this.source, [this.propertyId]);
  final AttachSource source;
  final String? propertyId;
}

Future<AttachChoice?> showMessagesAttachSheet(
  BuildContext context,
  MessageAttachmentsController controller,
) => showAppSheet<AttachChoice>(
  context,
  builder: (_) => ChangeNotifierProvider<MessageAttachmentsController>.value(
    value: controller,
    child: const _AttachContents(),
  ),
);

class _AttachContents extends StatefulWidget {
  const _AttachContents();
  @override
  State<_AttachContents> createState() => _AttachContentsState();
}

class _AttachContentsState extends State<_AttachContents> {
  bool homes = false;

  @override
  Widget build(BuildContext context) {
    final MessageAttachmentsController state = context
        .watch<MessageAttachmentsController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (homes)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: MotionIconButton(
                  label: 'Quay lại',
                  icon: LucideIcons.arrowLeft,
                  onPressed: () => setState(() => homes = false),
                ),
              ),
            Expanded(
              child: Text(
                homes ? 'Bất động sản đã lưu' : 'Đính kèm',
                style: AppTextStyles.heading.copyWith(fontSize: 18),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (!homes) ...<Widget>[
          _choice(
            context,
            LucideIcons.image,
            'Ảnh từ thư viện',
            'Gửi tối đa 10 ảnh',
            () => Navigator.pop(
              context,
              const AttachChoice(AttachSource.gallery),
            ),
          ),
          if (state.hasCamera)
            _choice(
              context,
              LucideIcons.camera,
              'Chụp ảnh',
              null,
              () => Navigator.pop(
                context,
                const AttachChoice(AttachSource.camera),
              ),
            ),
          _choice(
            context,
            LucideIcons.bookmark,
            'Bất động sản đã lưu',
            'Chọn căn để gửi cho chuyên viên',
            () {
              setState(() => homes = true);
              state.loadHomes();
            },
          ),
        ] else if (state.loading) ...<Widget>[
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          ),
        ] else if (state.error != null) ...<Widget>[
          Text(state.error!, style: AppTextStyles.body),
          LinkButton(onPressed: state.loadHomes, child: const Text('Thử lại')),
        ] else if (state.homes.isEmpty) ...<Widget>[
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Chưa có bất động sản đã lưu.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
          ),
        ] else ...<Widget>[
          for (final SavedHome home in state.homes)
            _choice(
              context,
              LucideIcons.house,
              home.name,
              null,
              () => Navigator.pop(
                context,
                AttachChoice(AttachSource.home, home.id),
              ),
            ),
        ],
        const SizedBox(height: 12),
        LinkButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Huỷ'),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _choice(
    BuildContext context,
    IconData icon,
    String title,
    String? subtitle,
    VoidCallback action,
  ) => Pressable(
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      minVerticalPadding: 10,
      leading: CircleAvatar(
        backgroundColor: AppColors.stone,
        child: Icon(icon, size: 20, color: AppColors.ink),
      ),
      title: Text(title, style: AppTextStyles.label.copyWith(fontSize: 15)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle, style: AppTextStyles.caption),
      trailing: const Icon(
        LucideIcons.chevronRight,
        size: 18,
        color: AppColors.muted,
      ),
      onTap: action,
    ),
  );
}
