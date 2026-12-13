import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/router/app_router.dart';
import 'package:khidmah/core/services/deep_link_service.dart';
import 'package:khidmah/core/services/in_app_notification_service.dart';
import 'package:khidmah/core/services/push_notification_service.dart';
import 'package:khidmah/core/theme/khidmah_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class KhidmahApp extends ConsumerStatefulWidget {
  const KhidmahApp({super.key});

  @override
  ConsumerState<KhidmahApp> createState() => _KhidmahAppState();
}

class _KhidmahAppState extends ConsumerState<KhidmahApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(deepLinkServiceProvider).init();
      final router = ref.read(appRouterProvider);
      final push = ref.read(pushNotificationServiceProvider);
      final inApp = ref.read(inAppNotificationServiceProvider);
      push.bindRouter(router);
      inApp.bindRouter(router);
      await push.init();
      await inApp.bind(ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    ref.listen<AsyncValue<AuthState>>(authStateProvider, (_, next) {
      final state = next.valueOrNull;
      ref.read(inAppNotificationServiceProvider).onAuthStateChanged(ref, state);
      ref
          .read(pushNotificationServiceProvider)
          .syncForUser(state?.session?.user.id);
    });

    return MaterialApp.router(
      title: 'Khidmah',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: scaffoldMessengerKey,
      theme: KhidmahTheme.light,
      routerConfig: router,
    );
  }
}
