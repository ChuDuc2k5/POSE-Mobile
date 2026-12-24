import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/entrance.dart';
import '../../../property/controllers/favorites_controller.dart';
import '../../models/chat_models.dart';
import 'chat_property_card.dart';

class ChatPropertyCarousel extends StatefulWidget {
  const ChatPropertyCarousel({
    super.key,
    required this.sources,
    this.clock,
    this.label,
  });

  final List<ChatSource> sources;
  final DateTime Function()? clock;
  final String? label;

  @override
  State<ChatPropertyCarousel> createState() => ChatPropertyCarouselState();
}

class ChatPropertyCarouselState extends State<ChatPropertyCarousel> {
  final ScrollController _scroll = ScrollController();
  final Map<int, GlobalKey> _cardKeys = <int, GlobalKey>{};
  int? _highlighted;
  double _cardWidth = 280;
  bool _userScrolling = false;
  static const double _cardGap = 10;

  List<ChatSource> get _orderedSources {
    final List<ChatSource> sources = List<ChatSource>.of(widget.sources);
    sources.sort(
      (ChatSource left, ChatSource right) =>
          (left.number ?? 1 << 30).compareTo(right.number ?? 1 << 30),
    );
    return sources;
  }

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  @override
  void didUpdateWidget(covariant ChatPropertyCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final Set<String> oldIds = oldWidget.sources
        .map((ChatSource source) => source.property.id)
        .toSet();
    final Set<String> ids = widget.sources
        .map((ChatSource source) => source.property.id)
        .toSet();
    if (oldIds.length != ids.length || !oldIds.containsAll(ids)) {
      _loadFavorites();
    }
  }

  void _loadFavorites() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<FavoritesController>().load(
        widget.sources.map((ChatSource source) => source.property.id),
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void showCitation(int number) {
    final List<ChatSource> sources = _orderedSources;
    final int index = sources.indexWhere(
      (ChatSource source) => source.number == number,
    );
    if (index < 0) return;
    setState(() => _highlighted = number);
    Scrollable.ensureVisible(
      context,
      alignment: .25,
      duration: AppMotion.duration(context, AppMotion.medium),
      curve: AppMotion.standard,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final double target = (index * (_cardWidth + _cardGap))
          .clamp(0, _scroll.position.maxScrollExtent)
          .toDouble();
      _scrollTo(target, AppMotion.duration(context, AppMotion.medium));
    });
  }

  void _scrollTo(double target, Duration duration) {
    if (duration == Duration.zero) {
      _scroll.jumpTo(target);
      return;
    }
    _scroll.animateTo(target, duration: duration, curve: AppMotion.standard);
  }

  void _snapToCard() {
    if (!_scroll.hasClients || _cardWidth <= 0) return;
    final int index = (_scroll.offset / (_cardWidth + _cardGap)).round();
    final double target = (index * (_cardWidth + _cardGap))
        .clamp(0, _scroll.position.maxScrollExtent)
        .toDouble();
    _scrollTo(target, AppMotion.duration(context, AppMotion.fast));
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is UserScrollNotification) {
      if (notification.direction != ScrollDirection.idle) {
        _userScrolling = true;
      }
    } else if (notification is ScrollEndNotification && _userScrolling) {
      _userScrolling = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _snapToCard();
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final List<ChatSource> sources = _orderedSources;
        _cardWidth = constraints.maxWidth < 360
            ? (constraints.maxWidth * .82).clamp(220, 280).toDouble()
            : 280;
        return NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (int index = 0; index < sources.length; index++)
                    Padding(
                      key: _cardKeys.putIfAbsent(index, GlobalKey.new),
                      padding: EdgeInsets.only(
                        right: index == sources.length - 1 ? 0 : _cardGap,
                      ),
                      child: SizedBox(
                        width: _cardWidth,
                        child: Entrance(
                          index: index,
                          child: ChatPropertyCard(
                            source: sources[index],
                            highlighted: sources[index].number == _highlighted,
                            clock: widget.clock,
                            label: widget.label,
                          ),
                        ),
                      ),
                    ),
                  SizedBox(
                    width: (constraints.maxWidth - _cardWidth).clamp(0, 280),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
