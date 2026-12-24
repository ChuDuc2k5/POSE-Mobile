import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/router/property_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/list_states.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../../appointment/views/booking_sheet.dart';
import '../../property/controllers/favorites_controller.dart';
import '../../property/models/property.dart';
import '../../property/services/property_service.dart';
import '../controllers/compare_controller.dart';
import '../controllers/saved_controller.dart';
import '../models/saved_property.dart';
import 'widgets/saved_property_card.dart';

class SavedView extends StatelessWidget {
  const SavedView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<SavedController>(
    create: (context) => SavedController(
      context.read<PropertyService>(),
      context.read<FavoritesController>(),
    )..load(),
    child: const _SavedBody(),
  );
}

class _SavedBody extends StatelessWidget {
  const _SavedBody();

  @override
  Widget build(BuildContext context) {
    final SavedController controller = context.watch<SavedController>();
    final int count = controller.saved.length;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SubPageBar(
              title: 'Đã lưu',
              trailing: count == 0
                  ? null
                  : SizedBox(
                      height: 44,
                      child: Center(
                        child: Text(
                          controller.loadingRest ? '$count+ mục' : '$count mục',
                          style: AppTextStyles.caption,
                        ),
                      ),
                    ),
            ),
            if (count > 0 || controller.type != null)
              const Align(alignment: Alignment.centerLeft, child: _Filters()),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.load,
                child: _list(context, controller),
              ),
            ),
            if (controller.choosing) _CompareBar(chosen: controller.chosen),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, SavedController controller) {
    final List<SavedProperty> items = controller.visible;
    final List<Widget> before = <Widget>[
      if (controller.error != null)
        ListRetryMessage(text: controller.error!, retry: controller.load),
      if (controller.loading)
        ...List<Widget>.generate(3, (_) => const ListCardSkeleton(height: 134))
      else if (items.isEmpty &&
          controller.error == null &&
          !controller.loadingRest)
        controller.saved.isEmpty
            ? ListEmptyState(
                icon: LucideIcons.bookmark,
                title: 'Chưa có bất động sản nào được lưu',
                text:
                    'Chạm biểu tượng đánh dấu ở căn bạn thích để xem lại tại '
                    'đây.',
                action: PrimaryButton(
                  label: 'Khám phá bất động sản',
                  onPressed: () => openSearch(context),
                ),
              )
            : const ListEmptyState(
                icon: LucideIcons.searchX,
                title: 'Không có căn phù hợp',
                text: 'Bỏ bớt bộ lọc để xem các căn khác bạn đã lưu.',
              ),
    ];
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount:
          before.length + items.length + (controller.loadingRest ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < before.length) return before[index];
        final int row = index - before.length;
        if (row == items.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final SavedProperty item = items[row];
        return Entrance(
          key: ValueKey<String>(item.id),
          index: row.clamp(0, 5),
          child: SavedPropertyCard(
            item: item,
            chosen: controller.choosing && item.property != null
                ? controller.chosen.contains(item.id)
                : null,
            onTap: controller.choosing
                ? () => _choose(context, controller, item.id)
                : () => _open(context, controller, item.id),
            onRemove: controller.favorites.isBusy(item.id)
                ? null
                : () => _remove(context, controller.favorites, item.id),
            onBook: () => showBookingSheet(context, item.property!),
          ),
        );
      },
    );
  }

  void _choose(BuildContext context, SavedController controller, String id) {
    if (controller.toggleChosen(id)) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'So sánh tối đa ${CompareController.limit} căn mỗi lần.',
          ),
        ),
      );
  }

  Future<void> _open(
    BuildContext context,
    SavedController controller,
    String id,
  ) async {
    await context.push<void>('/properties/$id');
    // Another home may have been saved from the page just closed.
    if (context.mounted) await controller.load(silent: true);
  }

  Future<void> _remove(
    BuildContext context,
    FavoritesController favorites,
    String id,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? error = await favorites.toggle(id);
    if (!context.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text(error ?? 'Đã bỏ lưu'),
          action: error != null
              ? null
              : SnackBarAction(
                  label: 'Hoàn tác',
                  textColor: AppColors.onDark,
                  onPressed: () => _undo(messenger, favorites, id),
                ),
        ),
      );
  }

  Future<void> _undo(
    ScaffoldMessengerState messenger,
    FavoritesController favorites,
    String id,
  ) async {
    if (favorites.isSaved(id)) return;
    final String? error = await favorites.toggle(id);
    if (error != null && messenger.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }
}

class _Filters extends StatelessWidget {
  const _Filters();

  @override
  Widget build(BuildContext context) {
    final SavedController controller = context.watch<SavedController>();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: <Widget>[
          if (controller.canCompare || controller.choosing) ...<Widget>[
            ChoicePill(
              label: controller.choosing ? 'Thôi so sánh' : 'So sánh',
              selected: controller.choosing,
              icon: const Icon(LucideIcons.scale, size: 15),
              onPressed: controller.toggleChoosing,
            ),
            const SizedBox(width: 8),
          ],
          MenuAnchor(
            menuChildren: <Widget>[
              for (final SavedSort value in SavedSort.values)
                MenuItemButton(
                  trailingIcon: controller.sort == value
                      ? const Icon(LucideIcons.check, size: 16)
                      : null,
                  onPressed: () => controller.selectSort(value),
                  child: Text(value.label),
                ),
            ],
            builder: (context, menu, _) => ChoicePill(
              label: controller.sort.label,
              icon: const Icon(LucideIcons.arrowUpDown, size: 15),
              onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            ),
          ),
          for (final PropertyType type in controller.types) ...<Widget>[
            const SizedBox(width: 8),
            ChoicePill(
              label: type.label,
              selected: controller.type == type,
              onPressed: () => controller.selectType(type),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompareBar extends StatelessWidget {
  const _CompareBar({required this.chosen});

  final List<String> chosen;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: PrimaryButton(
        label: chosen.length < 2
            ? 'Chọn 2–${CompareController.limit} căn để so sánh'
            : 'So sánh ${chosen.length} căn',
        onPressed: chosen.length < 2
            ? null
            : () => context.push(
                Uri(
                  path: AppRoutePaths.compare,
                  queryParameters: <String, String>{'ids': chosen.join(',')},
                ).toString(),
              ),
      ),
    ),
  );
}
