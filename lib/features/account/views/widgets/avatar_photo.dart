import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../controllers/profile_controller.dart';

class AvatarPhoto extends StatefulWidget {
  const AvatarPhoto({
    super.key,
    required this.url,
    required this.initials,
    required this.size,
  });

  final String? url;
  final String initials;
  final double size;

  @override
  State<AvatarPhoto> createState() => _AvatarPhotoState();
}

class _AvatarPhotoState extends State<AvatarPhoto> {
  static final Set<String> _reloadingPaths = <String>{};
  String? _retriedUrl;

  @override
  void didUpdateWidget(covariant AvatarPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_path(oldWidget.url) != _path(widget.url)) _retriedUrl = null;
  }

  @override
  Widget build(BuildContext context) {
    final String? url = widget.url;
    final Widget initials = _Initials(
      value: widget.initials,
      size: widget.size,
    );
    final Widget content = url == null || url.isEmpty
        ? initials
        : SizedBox.square(
            dimension: widget.size,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                initials,
                Image.network(
                  url,
                  fit: BoxFit.cover,
                  frameBuilder:
                      (context, child, frame, wasSynchronouslyLoaded) {
                        final bool loaded =
                            frame != null || wasSynchronouslyLoaded;
                        if (loaded) _markLoaded(url);
                        return AnimatedOpacity(
                          opacity: loaded ? 1 : 0,
                          duration: const Duration(milliseconds: 220),
                          child: child,
                        );
                      },
                  errorBuilder: (context, _, _) {
                    _reloadOnce(context, url);
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
          );
    return ClipOval(child: content);
  }

  void _markLoaded(String url) {
    final String path = _path(url);
    _retriedUrl = null;
    _reloadingPaths.remove(path);
  }

  void _reloadOnce(BuildContext context, String url) {
    final String path = _path(url);
    if (_retriedUrl == path || !_reloadingPaths.add(path)) return;
    _retriedUrl = path;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _reloadingPaths.remove(path);
        return;
      }
      final ProfileController? profile = Provider.of<ProfileController?>(
        context,
        listen: false,
      );
      if (profile == null) {
        _reloadingPaths.remove(path);
        return;
      }
      unawaited(profile.load(force: true).catchError((_) {}));
    });
  }

  String _path(String? url) {
    if (url == null) return '';
    return url.split('?').first;
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.value, required this.size});

  final String value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      color: AppColors.ink,
      child: Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.title.copyWith(
          color: AppColors.onDark,
          fontSize: size * .28,
        ),
      ),
    );
  }
}
