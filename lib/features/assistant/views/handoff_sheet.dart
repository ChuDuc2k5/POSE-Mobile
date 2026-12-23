import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../account/controllers/profile_controller.dart';
import '../../account/models/profile.dart';
import '../controllers/chat_controller.dart';
import '../models/chat_models.dart';

Future<void> showHandoffSheet(BuildContext context) => showAppSheet<void>(
  context,
  dismissible: true,
  enableDrag: false,
  useRootNavigator: true,
  builder: (BuildContext context) => const _HandoffContent(),
);

class _HandoffContent extends StatefulWidget {
  const _HandoffContent();
  @override
  State<_HandoffContent> createState() => _HandoffContentState();
}

class _HandoffContentState extends State<_HandoffContent> {
  bool _sending = false;
  bool _success = false;
  bool _needsPhone = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProfileController?>()?.load(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final String step = _stepKey(context);
    return PopScope(
      canPop: !_sending,
      child: AnimatedSwitcher(
        duration: AppMotion.duration(context, AppMotion.medium),
        child: KeyedSubtree(
          key: ValueKey<String>(step),
          child: _buildContent(context),
        ),
      ),
    );
  }

  String _stepKey(BuildContext context) {
    if (_success) return 'success';
    if (_needsPhone) return 'phone';
    final ProfileController? controller = context.watch<ProfileController?>();
    if (controller == null ||
        !controller.loadAttempted ||
        (controller.loading && controller.profile == null)) {
      return 'loading';
    }
    if (controller.error != null && controller.profile == null) return 'error';
    final Profile? profile = controller.profile;
    if (profile == null || profile.phone.trim().isEmpty) return 'missing';
    return profile.phoneVerified ? 'request' : 'verify';
  }

  Widget _buildContent(BuildContext context) {
    if (_success) return _successView();
    if (_needsPhone) return _phoneView();
    final ProfileController? profileController = context
        .watch<ProfileController?>();
    if (profileController == null ||
        !profileController.loadAttempted ||
        (profileController.loading && profileController.profile == null)) {
      return _loadingView();
    }
    if (profileController.error != null && profileController.profile == null) {
      return _profileErrorView(profileController.error!);
    }
    final Profile? profile = profileController.profile;
    if (profile == null || profile.phone.trim().isEmpty) {
      return _missingPhoneView();
    }
    if (!profile.phoneVerified) return _phoneView();
    return _requestView(profile.phone);
  }

  Widget _requestView(String rawPhone) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      _heroIcon(LucideIcons.headphones, AppColors.stone),
      const SizedBox(height: 14),
      Text(
        'Gặp chuyên viên tư vấn',
        textAlign: TextAlign.center,
        style: AppTextStyles.heading,
      ),
      const SizedBox(height: 8),
      const Text(
        'Chuyên viên TERAVA sẽ liên hệ lại với bạn qua số điện thoại đã đăng ký.',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 18),
      Text('SỐ LIÊN HỆ', style: AppTextStyles.label),
      const SizedBox(height: 4),
      Text(_maskPhone(rawPhone), style: AppTextStyles.body),
      const SizedBox(height: 16),
      const Text(
        'Nội dung cuộc trò chuyện được lưu để chuyên viên nắm nhu cầu của bạn.',
      ),
      if (_message != null) ...<Widget>[
        const SizedBox(height: 12),
        Text(
          _message!,
          style: AppTextStyles.body.copyWith(color: AppColors.accent),
        ),
      ],
      const SizedBox(height: 20),
      PrimaryButton(label: 'Gửi yêu cầu', loading: _sending, onPressed: _send),
      const SizedBox(height: 16),
      SecondaryButton(
        label: 'Để sau',
        onPressed: _sending ? null : _closeSheet,
      ),
      const SizedBox(height: 16),
    ],
  );

  Widget _missingPhoneView() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      _heroIcon(LucideIcons.phone, AppColors.stone),
      const SizedBox(height: 14),
      Text(
        'Chưa có số điện thoại',
        textAlign: TextAlign.center,
        style: AppTextStyles.heading,
      ),
      const SizedBox(height: 8),
      const Text(
        'Thêm số điện thoại để chuyên viên có thể liên hệ với bạn.',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 12),
      LinkButton(
        onPressed: _openPhone,
        child: const Text('Thêm số điện thoại'),
      ),
      const SizedBox(height: 16),
      SecondaryButton(label: 'Để sau', onPressed: _closeSheet),
      const SizedBox(height: 16),
    ],
  );

  Widget _loadingView() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      _heroIcon(LucideIcons.headphones, AppColors.stone),
      const SizedBox(height: 18),
      _ProfileSkeleton(width: double.infinity),
      const SizedBox(height: 10),
      _ProfileSkeleton(width: 180),
      const SizedBox(height: 20),
    ],
  );

  Widget _profileErrorView(String message) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      _heroIcon(LucideIcons.circleAlert, AppColors.accentSoft),
      const SizedBox(height: 14),
      Text(
        'Không thể tải thông tin tài khoản',
        textAlign: TextAlign.center,
        style: AppTextStyles.heading,
      ),
      const SizedBox(height: 8),
      Text(message, textAlign: TextAlign.center),
      const SizedBox(height: 16),
      SecondaryButton(
        label: 'Thử lại',
        onPressed: () => context.read<ProfileController>().load(force: true),
      ),
      const SizedBox(height: 16),
    ],
  );

  Widget _successView() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      _heroIcon(
        LucideIcons.check,
        AppColors.successSoft,
        color: AppColors.success,
      ),
      const SizedBox(height: 14),
      Text(
        'Đã chuyển yêu cầu cho chuyên viên',
        textAlign: TextAlign.center,
        style: AppTextStyles.heading,
      ),
      if (_message != null) ...<Widget>[
        const SizedBox(height: 12),
        Text(_message!, textAlign: TextAlign.center),
      ],
      const SizedBox(height: 20),
      PrimaryButton(label: 'Quay lại cuộc trò chuyện', onPressed: _closeSheet),
      const SizedBox(height: 16),
    ],
  );

  Widget _phoneView() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      _heroIcon(LucideIcons.phone, AppColors.stone),
      const SizedBox(height: 14),
      Text(
        'Cần xác minh số điện thoại',
        textAlign: TextAlign.center,
        style: AppTextStyles.heading,
      ),
      const SizedBox(height: 8),
      Text(
        _message ?? 'Vui lòng xác minh số điện thoại để gửi yêu cầu.',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 20),
      PrimaryButton(label: 'Xác minh ngay', onPressed: _openPhone),
      const SizedBox(height: 16),
      SecondaryButton(
        label: 'Để sau',
        onPressed: _sending ? null : _closeSheet,
      ),
      const SizedBox(height: 16),
    ],
  );

  Widget _heroIcon(IconData icon, Color background, {Color? color}) => Center(
    child: CircleAvatar(
      radius: 28,
      backgroundColor: background,
      child: Icon(icon, color: color ?? AppColors.ink, size: 30),
    ),
  );

  void _openPhone() {
    final GoRouter router = GoRouter.of(context);
    _closeSheet();
    router.push('/account/phone');
  }

  void _closeSheet() {
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _send() async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _message = null;
    });
    final HandoffResult result = await context
        .read<ChatController>()
        .requestHandoff();
    if (!mounted) return;
    setState(() {
      _sending = false;
      _success = result.sent;
      _needsPhone = result.needsPhone;
      _message = result.message;
    });
  }
}

class _ProfileSkeleton extends StatefulWidget {
  const _ProfileSkeleton({required this.width});
  final double width;
  @override
  State<_ProfileSkeleton> createState() => _ProfileSkeletonState();
}

class _ProfileSkeletonState extends State<_ProfileSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _pulse,
    builder: (BuildContext context, Widget? child) => Opacity(
      opacity: AppMotion.reduced(context) ? 1 : .45 + _pulse.value * .35,
      child: child,
    ),
    child: Container(
      width: widget.width,
      height: 18,
      decoration: BoxDecoration(
        color: AppColors.stone,
        borderRadius: BorderRadius.circular(8),
      ),
    ),
  );
}

String _maskPhone(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return 'Chưa có số điện thoại';
  }
  String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (raw.trim().startsWith('+84') && digits.startsWith('84')) {
    digits = '0${digits.substring(2)}';
  }
  if (digits.length < 7) return 'Chưa có số điện thoại';
  return '${digits.substring(0, 4)} ••• ${digits.substring(digits.length - 3)}';
}
