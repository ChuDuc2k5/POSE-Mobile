import 'dart:ui' as ui;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/motion_icon_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../controllers/avatar_controller.dart';
import '../services/account_service.dart';

const String chooseOtherAvatarResult = 'choose-other-avatar';

class AvatarPreviewView extends StatefulWidget {
  const AvatarPreviewView({super.key, required this.controller});

  final AvatarController controller;

  @override
  State<AvatarPreviewView> createState() => _AvatarPreviewViewState();
}

class _AvatarPreviewViewState extends State<AvatarPreviewView>
    with SingleTickerProviderStateMixin {
  ui.Image? _image;
  bool _imageVisible = false;
  double _scale = 1;
  Offset _offset = Offset.zero;
  double _startScale = 1;
  Offset _startOffset = Offset.zero;
  Offset _startFocalPoint = Offset.zero;
  String? _decodeError;
  late final AnimationController _zoomController;
  Animation<double>? _zoomProgress;
  double _zoomStartScale = 1;
  double _zoomTargetScale = 1;
  Offset _zoomStartOffset = Offset.zero;
  Offset _zoomTargetOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _zoomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(_animateZoom);
    _decode();
  }

  Future<void> _decode() async {
    final AvatarPick? pick = widget.controller.pick;
    if (pick == null) return;
    ui.Codec? codec;
    try {
      codec = await ui.instantiateImageCodec(pick.bytes);
      final ui.FrameInfo frame = await codec.getNextFrame();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() {
        _image = frame.image;
        _imageVisible = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _imageVisible = true);
      });
    } catch (_) {
      if (mounted) setState(() => _decodeError = unreadableAvatarMessage);
    } finally {
      codec?.dispose();
    }
  }

  @override
  void dispose() {
    _zoomController.dispose();
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final bool uploading = widget.controller.uploading;
        return PopScope<void>(
          canPop: !uploading,
          child: Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              children: <Widget>[
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final double window = _windowSize(constraints);
                      return Column(
                        children: <Widget>[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: MotionIconButton(
                                icon: LucideIcons.x,
                                label: 'Đóng xem trước',
                                color: AppColors.onDark,
                                background: AppColors.ink,
                                onPressed: uploading
                                    ? null
                                    : () => _close(context),
                                filled: true,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: _previewWindow(window, constraints),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                            child: Text(
                              'Kéo và thu phóng để căn chỉnh ảnh',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.onDarkMuted,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                            child: Column(
                              children: <Widget>[
                                if (_decodeError != null ||
                                    widget.controller.error !=
                                        null) ...<Widget>[
                                  Text(
                                    _decodeError ?? widget.controller.error!,
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.body.copyWith(
                                      color: AppColors.onDark,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                PrimaryButton(
                                  label:
                                      _decodeError == null &&
                                          widget.controller.error != null
                                      ? 'Thử lại'
                                      : 'Dùng ảnh này',
                                  loading: uploading,
                                  onPressed:
                                      _image == null ||
                                          _decodeError != null ||
                                          uploading
                                      ? null
                                      : () => _upload(window),
                                ),
                                const SizedBox(height: 10),
                                SecondaryButton(
                                  label: 'Chọn ảnh khác',
                                  onPressed: uploading
                                      ? null
                                      : () => _chooseOther(context),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                if (uploading)
                  Positioned.fill(
                    child: Stack(
                      children: <Widget>[
                        ModalBarrier(
                          dismissible: false,
                          color: Color(0x99000000),
                        ),
                        Center(
                          child: CircularProgressIndicator(
                            color: AppColors.onDark,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _previewWindow(double window, BoxConstraints constraints) {
    if (_image == null) {
      return Semantics(
        label: 'Ảnh đại diện có thể kéo và thu phóng',
        child: SizedBox.square(
          dimension: window,
          child: const Center(
            child: Icon(LucideIcons.image, color: AppColors.onDarkMuted),
          ),
        ),
      );
    }
    final ui.Image image = _image!;
    final Size rendered = _renderedSize(image, window);
    return Semantics(
      label: 'Ảnh đại diện có thể kéo và thu phóng',
      child: GestureDetector(
        onScaleStart: (details) {
          _zoomController.stop();
          _startScale = _scale;
          _startOffset = _offset;
          _startFocalPoint = details.localFocalPoint;
        },
        onScaleUpdate: (details) {
          final double nextScale = (_startScale * details.scale)
              .clamp(1.0, 4.0)
              .toDouble();
          final Offset center = Offset(window / 2, window / 2);
          final Offset focalCompensation =
              (_startFocalPoint - center) * (1 - nextScale / _startScale);
          setState(() {
            _scale = nextScale;
            _offset = _clampOffset(
              _startOffset +
                  details.localFocalPoint -
                  _startFocalPoint +
                  focalCompensation,
              rendered,
              window,
              nextScale,
            );
          });
        },
        onDoubleTap: () => _toggleZoom(window, rendered),
        child: ClipOval(
          child: SizedBox(
            width: window,
            height: window,
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.center,
                minWidth: rendered.width,
                maxWidth: rendered.width,
                minHeight: rendered.height,
                maxHeight: rendered.height,
                child: Transform.translate(
                  offset: _offset,
                  child: Transform.scale(
                    scale: _scale,
                    child: AnimatedOpacity(
                      opacity: _imageVisible ? 1 : 0,
                      duration: AppMotion.duration(
                        context,
                        const Duration(milliseconds: 220),
                      ),
                      child: RawImage(
                        image: image,
                        width: rendered.width,
                        height: rendered.height,
                        fit: BoxFit.fill,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _upload(double window) async {
    final ui.Image? image = _image;
    if (image == null) return;
    final ui.Rect source = visibleImageRect(
      ui.Size(image.width.toDouble(), image.height.toDouble()),
      window,
      _scale,
      _offset,
    );
    final bool uploaded = await widget.controller.upload(sourceRect: source);
    if (!mounted || !uploaded) return;
    Navigator.pop(context, widget.controller.message ?? '');
  }

  void _close(BuildContext context) {
    widget.controller.discard();
    Navigator.pop(context);
  }

  void _chooseOther(BuildContext context) {
    widget.controller.discard();
    Navigator.pop(context, chooseOtherAvatarResult);
  }

  void _toggleZoom(double window, Size rendered) {
    final double target = _scale <= 1.05 ? 2 : 1;
    final Offset targetOffset = _clampOffset(_offset, rendered, window, target);
    if (AppMotion.reduced(context)) {
      setState(() {
        _scale = target;
        _offset = targetOffset;
      });
      return;
    }
    _zoomStartScale = _scale;
    _zoomTargetScale = target;
    _zoomStartOffset = _offset;
    _zoomTargetOffset = targetOffset;
    _zoomProgress = CurvedAnimation(
      parent: _zoomController,
      curve: AppMotion.standard,
    );
    _zoomController
      ..duration = const Duration(milliseconds: 220)
      ..forward(from: 0);
  }

  void _animateZoom() {
    final Animation<double>? progress = _zoomProgress;
    if (!mounted || progress == null) return;
    setState(() {
      final double value = progress.value;
      _scale = ui.lerpDouble(_zoomStartScale, _zoomTargetScale, value)!;
      _offset = Offset.lerp(_zoomStartOffset, _zoomTargetOffset, value)!;
    });
  }

  double _windowSize(BoxConstraints constraints) {
    final double available = constraints.maxWidth - 40;
    final double vertical = constraints.maxHeight - 330;
    return available.clamp(160.0, vertical.clamp(160.0, 460.0)).toDouble();
  }

  Size _renderedSize(ui.Image image, double window) {
    final double shortest = image.width < image.height
        ? image.width.toDouble()
        : image.height.toDouble();
    final double base = window / shortest;
    return Size(image.width * base, image.height * base);
  }

  Offset _clampOffset(
    Offset value,
    Size rendered,
    double window,
    double scale,
  ) {
    final double maxX = ((rendered.width * scale) - window) / 2;
    final double maxY = ((rendered.height * scale) - window) / 2;
    return Offset(
      value.dx.clamp(
        -maxX.clamp(0, double.infinity).toDouble(),
        maxX.clamp(0, double.infinity).toDouble(),
      ),
      value.dy.clamp(
        -maxY.clamp(0, double.infinity).toDouble(),
        maxY.clamp(0, double.infinity).toDouble(),
      ),
    );
  }
}
