import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../../auth/controllers/session_controller.dart';
import '../controllers/profile_controller.dart';
import '../models/profile.dart';
import 'widgets/avatar_sheet.dart';
import 'widgets/profile_avatar.dart';
import 'widgets/profile_card.dart';
import 'widgets/profile_leave_dialog.dart';
import 'widgets/profile_load_error.dart';
import 'widgets/profile_phone_row.dart';

class ProfileEditView extends StatefulWidget {
  const ProfileEditView({super.key});

  @override
  State<ProfileEditView> createState() => _ProfileEditViewState();
}

class _ProfileEditViewState extends State<ProfileEditView> {
  final TextEditingController _name = TextEditingController();
  String _originalName = '';
  String? _observedProfile;
  bool _ready = false;
  bool _nameTouched = false;
  bool _syncQueued = false;

  ProfileController get controller => context.read<ProfileController>();

  @override
  void initState() {
    super.initState();
    _name.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await controller.load();
      if (!mounted) return;
      _syncFromProfile(controller.profile);
      await resumeLostAvatar(context);
    });
  }

  void _syncFromProfile(Profile? profile) {
    if (profile == null) return;
    _observedProfile = _profileKey(profile);
    _name.value = TextEditingValue(
      text: profile.name,
      selection: TextSelection.collapsed(offset: profile.name.length),
    );
    _originalName = profile.name;
    _ready = true;
    setState(() {});
  }

  void _scheduleExternalSync(Profile? profile) {
    if (profile == null) return;
    final String key = _profileKey(profile);
    if (key == _observedProfile || _syncQueued) return;
    _observedProfile = key;
    _syncQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncQueued = false;
      if (!mounted) return;
      if (_name.text.trim() == _originalName.trim()) {
        _name.value = TextEditingValue(
          text: profile.name,
          selection: TextSelection.collapsed(offset: profile.name.length),
        );
        _originalName = profile.name;
        _ready = true;
        setState(() {});
      }
    });
  }

  String _profileKey(Profile profile) =>
      '${profile.version}|${profile.name}|${profile.phone}|'
      '${profile.notificationsEnabled}';

  @override
  void dispose() {
    _name.removeListener(_changed);
    _name.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().length >= 2 && _name.text.trim().length <= 80;

  bool get _changedValue => _name.text.trim() != _originalName.trim();

  String? get _nameError {
    if (!_nameTouched) return null;
    if (_name.text.trim().length < 2 || _name.text.trim().length > 80) {
      return 'Họ và tên phải có từ 2 đến 80 ký tự.';
    }
    return null;
  }

  void _changed() {
    if (_name.text.length > 80) {
      _name.value = TextEditingValue(
        text: _name.text.substring(0, 80),
        selection: const TextSelection.collapsed(offset: 80),
      );
      return;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ProfileController watched = context.watch<ProfileController>();
    final Profile? profile = watched.profile;
    _scheduleExternalSync(profile);
    final SessionController session = context.watch<SessionController>();
    return PopScope<void>(
      canPop: !_changedValue && !watched.saving,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (!didPop) await _requestBack();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: <Widget>[
              SubPageBar(title: 'Hồ sơ', onBack: _requestBack),
              Expanded(
                child: profile == null && watched.error != null
                    ? ProfileLoadError(
                        message: watched.error!,
                        onRetry: () => watched.load(force: true),
                      )
                    : Listener(
                        onPointerDown: (_) =>
                            FocusManager.instance.primaryFocus?.unfocus(),
                        child: ListView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                          children: <Widget>[
                            Center(
                              child: Transform.translate(
                                offset: const Offset(10, 0),
                                child: ProfileAvatar(
                                  profile: profile,
                                  initials: _initials(
                                    _name.text,
                                    session.email,
                                  ),
                                  size: 96,
                                  onCamera: () => showAvatarSheet(context),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: LinkButton(
                                onPressed: () => showAvatarSheet(context),
                                child: const Text(
                                  'Đổi ảnh đại diện',
                                  style: AppTextStyles.link,
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Focus(
                              onFocusChange: (bool focused) {
                                if (!focused && !_nameTouched && mounted) {
                                  setState(() => _nameTouched = true);
                                }
                              },
                              child: AppField(
                                key: const ValueKey<String>(
                                  'profile-name-field',
                                ),
                                label: 'Họ và tên',
                                controller: _name,
                                hint: 'Nhập họ và tên',
                                error: _nameError,
                              ),
                            ),
                            if (_name.text.length >= 70)
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  '${_name.text.length}/80',
                                  style: AppTextStyles.caption,
                                ),
                              ),
                            const SizedBox(height: 12),
                            _LockedEmail(email: session.email ?? ''),
                            const SizedBox(height: 12),
                            Text('Số điện thoại', style: AppTextStyles.label),
                            const SizedBox(height: 6),
                            ProfilePhoneRow(profile: profile),
                          ],
                        ),
                      ),
              ),
              Container(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.line)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: PrimaryButton(
                      label: 'Lưu thay đổi',
                      loading: watched.saving,
                      onPressed: _ready && _changedValue && _valid
                          ? _save
                          : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final String? error = await controller.save(name: _name.text.trim());
    if (!mounted) return;
    if (error == null) {
      final String savedName = _name.text.trim();
      _name.value = TextEditingValue(
        text: savedName,
        selection: TextSelection.collapsed(offset: savedName.length),
      );
      _originalName = savedName;
      _observedProfile = controller.profile == null
          ? _observedProfile
          : _profileKey(controller.profile!);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            controller.message?.isNotEmpty == true
                ? controller.message!
                : 'Đã lưu thay đổi.',
          ),
        ),
      );
      setState(() {});
      return;
    }
    setState(() {});
  }

  Future<void> _requestBack() async {
    if (!mounted || controller.saving) return;
    if (await _leave() && mounted) context.pop();
  }

  Future<bool> _leave() async {
    if (controller.saving) return false;
    if (!_changedValue) return true;
    return confirmDiscardProfileChanges(context);
  }

  static String _initials(String name, String? email) =>
      ProfileCard.initials(name, email);
}

class _LockedEmail extends StatelessWidget {
  const _LockedEmail({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.only(bottom: 7),
          child: Text('Email', style: AppTextStyles.label),
        ),
        Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.stone,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: <Widget>[
              const Icon(
                LucideIcons.lockKeyhole,
                size: 19,
                color: AppColors.muted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  email,
                  style: AppTextStyles.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 5),
          child: Text(
            'Email đăng nhập không thể thay đổi',
            style: AppTextStyles.caption,
          ),
        ),
      ],
    );
  }
}
