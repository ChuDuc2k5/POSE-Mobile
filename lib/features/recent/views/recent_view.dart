import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/property_navigation.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/list_states.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../../appointment/views/booking_sheet.dart';
import '../../property/models/property.dart';
import '../../saved/models/saved_property.dart';
import '../../saved/views/widgets/saved_property_card.dart';
import '../controllers/recently_viewed_controller.dart';

class RecentView extends StatefulWidget {
  const RecentView({super.key});

  @override
  State<RecentView> createState() => _RecentViewState();
}

class _RecentViewState extends State<RecentView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RecentlyViewedController>().refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final RecentlyViewedController controller = context
        .watch<RecentlyViewedController>();
    final List<Property> items = controller.items;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SubPageBar(
              title: 'Đã xem gần đây',
              trailing: items.isEmpty
                  ? null
                  : LinkButton(
                      onPressed: () =>
                          _change(controller.clear, 'Đã xoá danh sách đã xem.'),
                      child: const Text('Xoá hết'),
                    ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.refresh,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: items.isEmpty ? 1 : items.length,
                  itemBuilder: (BuildContext context, int index) =>
                      items.isEmpty ? _empty() : _card(items[index]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(Property home) => SavedPropertyCard(
    key: ValueKey<String>(home.id),
    item: SavedProperty(id: home.id, property: home),
    removeIcon: LucideIcons.x,
    removeLabel: 'Xoá khỏi đã xem',
    onTap: () => openProperty(context, home.id),
    onRemove: () => _change(
      () => context.read<RecentlyViewedController>().remove(home.id),
      'Đã xoá khỏi danh sách đã xem.',
    ),
    onBook: () => showBookingSheet(context, home),
  );

  Widget _empty() => ListEmptyState(
    icon: LucideIcons.eye,
    title: 'Chưa xem bất động sản nào',
    text: 'Các căn bạn mở xem sẽ hiện ở đây để dễ tìm lại.',
    action: PrimaryButton(
      label: 'Khám phá bất động sản',
      onPressed: () => openSearch(context),
    ),
  );

  void _change(VoidCallback action, String message) {
    final RecentlyViewedController controller = context
        .read<RecentlyViewedController>();
    final List<Property> before = controller.items;
    action();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => controller.restore(before),
          ),
        ),
      );
  }
}
