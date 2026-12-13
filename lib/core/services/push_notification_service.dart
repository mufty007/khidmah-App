import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/services/in_app_notification_service.dart';
import 'package:khidmah/core/router/notification_links.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

/// FCM + in-app notification deep links. Requires platform Firebase config.
class PushNotificationService {
  GoRouter? _router;

  void bindRouter(GoRouter router) => _router = router;

  void handlePayload(Map<String, dynamic> data) {
    final link = data['link'] as String? ?? data['route'] as String?;
    final route = volunteerRouteFromNotificationLink(link);
    if (route != null) _router?.go(route);
  }

  Future<void> init(WidgetRef ref, InAppNotificationService inApp) async {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();

      final token = await messaging.getToken();
      if (token != null) await _persistToken(ref, token);
      messaging.onTokenRefresh.listen((t) => _persistToken(ref, t));

      FirebaseMessaging.onMessage.listen(inApp.handleForegroundPush);

      final initial = await messaging.getInitialMessage();
      if (initial?.data.isNotEmpty == true) {
        handlePayload(Map<String, dynamic>.from(initial!.data));
      }

      FirebaseMessaging.onMessageOpenedApp.listen((msg) {
        if (msg.data.isNotEmpty) {
          handlePayload(Map<String, dynamic>.from(msg.data));
        }
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          'PushNotificationService: $e — add google-services.json / '
          'GoogleService-Info.plist for native push.',
        );
      }
    }
  }

  Future<void> _persistToken(WidgetRef ref, String token) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final row = await Supabase.instance.client
        .from('profiles')
        .select('id')
        .eq('user_id', user.id)
        .maybeSingle();
    final profileId = row?['id'] as String?;
    if (profileId == null) return;

    await ref.read(profileRepositoryProvider).saveFcmToken(profileId, token);
  }
}

final pushNotificationServiceProvider = Provider<PushNotificationService>(
  (_) => PushNotificationService(),
);
