import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/pressable.dart';
import '../../controllers/voice_controller.dart';

class VoiceOrb extends StatefulWidget {
  const VoiceOrb({
    super.key,
    required this.status,
    required this.soundLevel,
    required this.onPressed,
    this.dimension = 184,
    this.autofocus = false,
  });

  final VoiceStatus status;
  final double soundLevel;
  final VoidCallback? onPressed;
  final double dimension;
  final bool autofocus;

  @override
  State<VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends State<VoiceOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  bool _focused = false;
  bool _hovered = false;

  bool get _active =>
      widget.status == VoiceStatus.listening ||
      widget.status == VoiceStatus.thinking ||
      widget.status == VoiceStatus.speaking;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant VoiceOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    if (!_active || AppMotion.reduced(context)) {
      _animation.stop();
      _animation.value = 0;
    } else if (!_animation.isAnimating) {
      _animation.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onPressed != null;
    final String label = widget.status == VoiceStatus.speaking
        ? 'Ngắt lời trợ lý'
        : 'Điều khiển giọng nói';
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: enabled ? widget.onPressed : null,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onEnter: enabled ? (_) => setState(() => _hovered = true) : null,
        onExit: enabled ? (_) => setState(() => _hovered = false) : null,
        child: FocusableActionDetector(
          autofocus: widget.autofocus,
          onShowFocusHighlight: (bool value) =>
              setState(() => _focused = value),
          shortcuts: <ShortcutActivator, Intent>{
            const SingleActivator(LogicalKeyboardKey.enter):
                const ActivateIntent(),
            const SingleActivator(LogicalKeyboardKey.space):
                const ActivateIntent(),
          },
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onPressed?.call();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? widget.onPressed : null,
            child: Pressable(
              enabled: enabled,
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _animation,
                  builder: (_, _) {
                    final bool reduced = AppMotion.reduced(context);
                    final double motion = reduced ? 0 : _animation.value;
                    final double level = widget.status == VoiceStatus.listening
                        ? widget.soundLevel.clamp(0, 1).toDouble()
                        : 0;
                    final double coreSize =
                        widget.dimension * .34 +
                        level * widget.dimension * .05 +
                        motion * widget.dimension * .04 +
                        (_hovered ? 6 : 0);
                    final double ringScale = widget.dimension / 184;
                    return SizedBox.square(
                      dimension: widget.dimension,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          _ring(184 * ringScale, .08, motion, 0),
                          _ring(156 * ringScale, .12, motion, 1),
                          _ring(128 * ringScale, .17, motion, 2),
                          _ring(104 * ringScale, .22, motion, 3),
                          SizedBox.square(
                            dimension: coreSize,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _hovered
                                    ? AppColors.accentSoft
                                    : AppColors.accent,
                                border: Border.all(
                                  color: _focused
                                      ? AppColors.onDark
                                      : AppColors.accentSoft,
                                  width: _focused ? 3 : 1,
                                ),
                                boxShadow: const <BoxShadow>[
                                  BoxShadow(
                                    color: Color(0x559E2F20),
                                    blurRadius: 28,
                                    spreadRadius: 4,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Icon(
                                  widget.status == VoiceStatus.speaking
                                      ? LucideIcons.square
                                      : LucideIcons.mic,
                                  color: AppColors.onDark,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ring(double size, double opacity, double motion, int index) {
    final double phase = (_animation.value + index / 3) % 1;
    final bool speaking = widget.status == VoiceStatus.speaking;
    final double scale = speaking
        ? 1 + phase * .24
        : 1 + motion * (widget.status == VoiceStatus.thinking ? .07 : .04);
    return Transform.scale(
      scale: scale,
      child: Opacity(
        opacity: speaking ? opacity * (1 - phase) : opacity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.accent.withValues(alpha: opacity),
          ),
          child: SizedBox.square(dimension: size),
        ),
      ),
    );
  }
}
