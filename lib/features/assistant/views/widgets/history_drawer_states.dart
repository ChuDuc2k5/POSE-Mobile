import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../controllers/history_controller.dart';

class HistoryDrawerNotice extends StatelessWidget {
  const HistoryDrawerNotice({
    super.key,
    required this.message,
    required this.onDismiss,
  });
  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onDismiss,
    child: Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(message, style: AppTextStyles.caption),
    ),
  );
}

class HistoryErrorState extends StatelessWidget {
  const HistoryErrorState(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(message, textAlign: TextAlign.center),
        ),
        SecondaryButton(
          label: 'Thử lại',
          onPressed: () => context.read<HistoryController>().load(),
        ),
      ],
    ),
  );
}

class HistorySkeleton extends StatefulWidget {
  const HistorySkeleton({super.key});
  @override
  State<HistorySkeleton> createState() => _HistorySkeletonState();
}

class _HistorySkeletonState extends State<HistorySkeleton>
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
    child: ListView.builder(
      itemCount: 6,
      itemBuilder: (BuildContext context, int index) => const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          height: 52,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.stone,
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        ),
      ),
    ),
  );
}

String displayHistoryTime(DateTime raw, DateTime clock) {
  final DateTime value = raw.toUtc().add(const Duration(hours: 7));
  final DateTime now = clock.toUtc().add(const Duration(hours: 7));
  final DateTime valueDay = DateTime(value.year, value.month, value.day);
  final DateTime nowDay = DateTime(now.year, now.month, now.day);
  if (valueDay == nowDay) {
    return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }
  final int calendarDays = nowDay.difference(valueDay).inDays;
  if (calendarDays == 1) return 'Hôm qua';
  if (calendarDays > 1 && calendarDays <= 6) {
    return const <String>[
      '',
      'Thứ hai',
      'Thứ ba',
      'Thứ tư',
      'Thứ năm',
      'Thứ sáu',
      'Thứ bảy',
      'Chủ nhật',
    ][value.weekday];
  }
  final String date =
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}';
  return value.year == now.year ? date : '$date/${value.year}';
}
