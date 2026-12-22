import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/zoom_entrance.dart';

class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double photoHeight = (constraints.maxHeight * .53).clamp(
              260,
              double.infinity,
            );
            final double bottomInset = MediaQuery.paddingOf(context).bottom;
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    height: photoHeight,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        ZoomEntrance(
                          child: Image.asset(
                            'assets/images/apartment.webp',
                            fit: BoxFit.cover,
                          ),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                Colors.transparent,
                                AppColors.heroOverlay,
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 24,
                          bottom: 24,
                          child: Entrance(
                            index: 0,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Text(
                                  'TERAVA',
                                  style: AppTextStyles.heroWordmark,
                                ),
                                Text(
                                  'HÀNH TRÌNH CÙNG TERAVA',
                                  style: AppTextStyles.mono(
                                    color: AppColors.onDarkMuted,
                                    fontSize: 9,
                                  ).copyWith(letterSpacing: 1.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, 28, 24, 24 + bottomInset),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight:
                            (constraints.maxHeight -
                                    photoHeight -
                                    52 -
                                    bottomInset)
                                .clamp(0, double.infinity),
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Entrance(
                              index: 1,
                              child: Text(
                                'Khám phá bất động sản\ncao cấp với TERAVA.',
                                style: AppTextStyles.title.copyWith(
                                  fontSize: 26,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Entrance(
                              index: 2,
                              child: Text(
                                'AI hỗ trợ · Con người đồng hành',
                                style: AppTextStyles.caption,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Entrance(
                              index: 3,
                              child: PrimaryButton(
                                label: 'Đăng nhập',
                                dark: true,
                                onPressed: () =>
                                    context.go(AppRoutePaths.signIn),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Entrance(
                              index: 4,
                              child: SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: SecondaryButton(
                                  onPressed: () =>
                                      context.go(AppRoutePaths.signUp),
                                  child: const Text('Tạo tài khoản'),
                                ),
                              ),
                            ),
                            const Spacer(),
                            Entrance(
                              index: 5,
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const Icon(
                                      LucideIcons.shieldCheck,
                                      size: 14,
                                      color: AppColors.muted,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Kết nối an toàn. Thông tin được bảo vệ.',
                                        style: AppTextStyles.caption,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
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
    );
  }
}
