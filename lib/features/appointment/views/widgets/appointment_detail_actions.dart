import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/secondary_button.dart';

/// Bottom actions of a visit. A null callback hides that action.
class AppointmentDetailActions extends StatelessWidget {
  const AppointmentDetailActions({
    super.key,
    required this.onMessage,
    this.onReschedule,
    this.onCancel,
  });

  final VoidCallback onMessage;
  final VoidCallback? onReschedule;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (onReschedule != null) ...<Widget>[
              Expanded(
                child: SecondaryButton(
                  label: 'Đổi lịch',
                  onPressed: onReschedule,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: SecondaryButton(
                onPressed: onMessage,
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Nhắn chuyên viên'),
                ),
              ),
            ),
          ],
        ),
        if (onCancel != null)
          LinkButton(onPressed: onCancel, child: const Text('Huỷ lịch'))
        else
          const SizedBox(height: 8),
      ],
    ),
  );
}
