import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/router/notification_links.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Notification pushes are shown by the OS; nothing else to do here.
  await Firebase.initializeApp();
}

/// Mobile push (Firebase Cloud Messaging).
///
/// Flow: every row inserted into `public.notifications` fires a database
/// trigger that calls the `send-fcm-push` Edge Function, which pushes to the
/// devices registered here via the `register_push_device` RPC.
///
/// Needs `android/app/google-services.json` (and the iOS plist for iOS). Without
/// it [init] fails quietly and the app runs without push.
class PushNotificationService {
  GoRouter? _router;
  bool _ready = false;
  String? _token;
  String? _registeredFor;

  void bindRouter(GoRouter router) => _router = router;

  Future<void> init() async {
    try {
      await Firebase.initializeApp();
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          'Push disabled: $e — add android/app/google-services.json '
          '(and ios/Runner/GoogleService-Info.plist) to enable it.',
        );
      }
      return;
    }
    _ready = true;

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;

      // While the app is open the realtime banner already announces new
      // notifications, so the OS shouldn't show a second one (iOS).
      await messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: true,
        sound: false,
      );

      messaging.onTokenRefresh.listen((token) {
        _token = token;
        if (Supabase.instance.client.auth.currentUser != null) {
          unawaited(_register(token));
        }
      });

      FirebaseMessaging.onMessageOpenedApp.listen(_openFromPush);
      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        // Let the router settle (auth redirect) before deep-linking.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _openFromPush(initial),
        );
      }

      await syncForUser(Supabase.instance.client.auth.currentUser?.id);
    } catch (e) {
      if (kDebugMode) debugPrint('PushNotificationService.init: $e');
    }
  }

  /// Registers this phone for [userId] (asking for permission the first
  /// time). Safe to call repeatedly, e.g. on every auth change.
  Future<void> syncForUser(String? userId) async {
    if (!_ready || userId == null || _registeredFor == userId) return;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      final token = await messaging.getToken();
      if (token == null) return;
      _token = token;
      await _register(token);
      _registeredFor = userId;
    } catch (e) {
      if (kDebugMode) debugPrint('PushNotificationService.sync: $e');
    }
  }

  /// Call before signing out so this phone stops receiving the account's
  /// notifications.
  Future<void> unregister() async {
    final token = _token;
    _registeredFor = null;
    if (!_ready || token == null) return;
    try {
      await Supabase.instance.client.rpc(
        'unregister_push_device',
        params: {'p_token': token},
      );
    } catch (_) {
      // Best effort: the server also drops tokens FCM reports as dead.
    }
  }

  Future<void> _register(String token) async {
    await Supabase.instance.client.rpc(
      'register_push_device',
      params: {
        'p_token': token,
        'p_platform': defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
        'p_app': 'volunteer',
      },
    );
  }

  void _openFromPush(RemoteMessage message) {
    final link = message.data['link'] as String?;
    _router?.go(
      volunteerRouteFromNotificationLink(link) ?? '/home/notifications',
    );
  }
}

final pushNotificationServiceProvider = Provider<PushNotificationService>(
  (_) => PushNotificationService(),
);
