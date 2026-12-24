import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/auth_notifier.dart';
import 'features/notifications/application/push_service.dart';
import 'routing/app_router.dart';

class FieldServiceApp extends ConsumerWidget {
  const FieldServiceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    ref.listen(authProvider, (_, next) {
      if (next.value != null) {
        ref.read(pushServiceProvider).syncDeviceToken(router);
      }
    });

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // A fade would leave some icons in the old colour after a theme change.
      themeAnimationStyle: AnimationStyle.noAnimation,
      routerConfig: router,
    );
  }
}
