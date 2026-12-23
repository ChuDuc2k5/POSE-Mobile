import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import 'widgets/terms_content.dart';

class TermsView extends StatefulWidget {
  const TermsView({super.key, this.config = const AppConfig()});

  final AppConfig config;

  @override
  State<TermsView> createState() => _TermsViewState();
}

class _TermsViewState extends State<TermsView> {
  int _tabIndex = 0;
  // A page that fades out keeps its own keys, so quick switching never puts
  // the same key into the tree twice.
  List<GlobalKey> _sectionKeys = _newSectionKeys();
  int _visit = 0;
  bool _initialized = false;
  double _horizontalDragDistance = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final GoRouterState? state = _routerState(context);
    _tabIndex = state?.uri.queryParameters['tab'] == 'privacy' ? 1 : 0;
    _initialized = true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SubPageBar(title: 'Điều khoản và quyền riêng tư'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: ChoicePill(
                      label: 'Điều khoản sử dụng',
                      selected: _tabIndex == 0,
                      onPressed: () => _selectTab(0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoicePill(
                      label: 'Quyền riêng tư',
                      selected: _tabIndex == 1,
                      onPressed: () => _selectTab(1),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => _horizontalDragDistance = 0,
                onHorizontalDragUpdate: (DragUpdateDetails details) {
                  _horizontalDragDistance += details.primaryDelta ?? 0;
                },
                onHorizontalDragEnd: _handleHorizontalDragEnd,
                child: AnimatedSwitcher(
                  key: const ValueKey<String>('terms-content-switcher'),
                  duration: AppMotion.duration(context, AppMotion.medium),
                  switchInCurve: AppMotion.standard,
                  switchOutCurve: AppMotion.standard,
                  transitionBuilder:
                      (Widget child, Animation<double> animation) {
                        final Animation<Offset> position = Tween<Offset>(
                          begin: const Offset(.08, 0),
                          end: Offset.zero,
                        ).animate(animation);
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: position,
                            child: child,
                          ),
                        );
                      },
                  child: _TermsPage(
                    key: ValueKey<int>(_visit),
                    entries: _tabIndex == 0 ? termsEntries : privacyEntries,
                    keys: _sectionKeys.skip(_tabIndex * 2).take(2).toList(),
                    showTableOfContents: true,
                    onSectionTap: (int index) =>
                        _scrollTo(_tabIndex, index + (_tabIndex * 2)),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: LinkButton(
                onPressed: _openWeb,
                child: const Text('Mở bản trên web'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectTab(int index) {
    if (index == _tabIndex || index < 0 || index > 1) return;
    setState(() {
      _tabIndex = index;
      _visit++;
      _sectionKeys = _newSectionKeys();
    });
  }

  static List<GlobalKey> _newSectionKeys() =>
      List<GlobalKey>.generate(4, (_) => GlobalKey());

  void _handleHorizontalDragEnd(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0;
    final double distance = _horizontalDragDistance;
    _horizontalDragDistance = 0;
    if (distance.abs() < 80 && velocity.abs() < 250) return;
    final bool movingLeft = distance <= -80 || velocity < -250;
    final bool movingRight = distance >= 80 || velocity > 250;
    if (!movingLeft && !movingRight) return;
    _selectTab(_tabIndex + (movingLeft ? 1 : -1));
  }

  void _scrollTo(int tab, int section) {
    if (_tabIndex != tab) _selectTab(tab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? target = _sectionKeys[section].currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _openWeb() async {
    final Uri uri = Uri.parse('${widget.config.webBaseUrl}/terms');
    if (await launchUrl(uri)) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Không thể mở điều khoản trên web.')),
    );
  }
}

class _TermsPage extends StatelessWidget {
  const _TermsPage({
    super.key,
    required this.entries,
    required this.keys,
    required this.showTableOfContents,
    required this.onSectionTap,
  });

  final List<TermsEntry> entries;
  final List<GlobalKey> keys;
  final bool showTableOfContents;
  final ValueChanged<int> onSectionTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: <Widget>[
        if (showTableOfContents) ...<Widget>[
          const Entrance(
            child: Text(
              'Cập nhật ngày 05/10/2026',
              style: AppTextStyles.caption,
            ),
          ),
          const SizedBox(height: 20),
        ],
        if (showTableOfContents) ...<Widget>[
          Text('MỤC LỤC', style: AppTextStyles.mono()),
          const SizedBox(height: 8),
          ...entries.asMap().entries.map(
            (MapEntry<int, TermsEntry> entry) => LinkButton(
              onPressed: () => onSectionTap(entry.key),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(entry.value.title),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        ...entries.asMap().entries.map(
          (MapEntry<int, TermsEntry> entry) => Entrance(
            index: entry.key,
            child: Padding(
              key: keys[entry.key],
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(entry.value.title, style: AppTextStyles.label),
                  const SizedBox(height: 8),
                  Text(entry.value.body, style: AppTextStyles.body),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

GoRouterState? _routerState(BuildContext context) {
  try {
    return GoRouterState.of(context);
  } on Object {
    return null;
  }
}
