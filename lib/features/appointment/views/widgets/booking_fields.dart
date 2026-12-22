import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_text_styles.dart';

class BookingFields extends StatelessWidget {
  const BookingFields({
    super.key,
    required this.phoneController,
    required this.noteController,
    this.phoneError,
    required this.enabled,
    required this.onPhoneChanged,
  });

  final TextEditingController phoneController;
  final TextEditingController noteController;
  final String? phoneError;
  final bool enabled;
  final VoidCallback onPhoneChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('SỐ ĐIỆN THOẠI', style: AppTextStyles.mono()),
        const SizedBox(height: 8),
        TextField(
          controller: phoneController,
          enabled: enabled,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+().\s-]')),
          ],
          onChanged: (_) => onPhoneChanged(),
          decoration: InputDecoration(
            hintText: 'Ví dụ: 0912345678',
            errorText: phoneError,
          ),
        ),
        const SizedBox(height: 16),
        Text('GHI CHÚ', style: AppTextStyles.mono()),
        const SizedBox(height: 8),
        TextField(
          controller: noteController,
          enabled: enabled,
          minLines: 2,
          maxLines: 4,
          maxLength: 500,
          textInputAction: TextInputAction.newline,
          decoration: const InputDecoration(
            hintText: 'Bạn muốn lưu ý gì cho buổi xem?',
            counterText: '',
          ),
        ),
      ],
    );
  }
}
