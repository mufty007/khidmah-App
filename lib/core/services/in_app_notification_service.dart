import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/router/notification_links.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Realtime in-app alerts for new messages and notifications.
class InAppNotificationService {
  GoRouter? _router;
  RealtimeChannel? _channel;
  String? _userId;
  Set<String> _conversationIds = {};

  void bindRouter(GoRouter router) => _router = router;

  /// Starts realtime alerts for the current session (if any).
  Future<void> bind(WidgetRef ref) async {
    final session = ref.read(supabaseClientProvider).auth.currentSession;
    if (session != null) {
      await _start(ref, session.user.id);
    }
  }

  /// Called when auth state changes (must be wired via [WidgetRef.listen] in build).
  void onAuthStateChanged(WidgetRef ref, AuthState? authState) {
    final session = authState?.session;
    if (session != null) {
      unawaited(_start(ref, session.user.id));
    } else {
      _stop();
    }
  }

  Future<void> _start(WidgetRef ref, String userId) async {
    if (_userId == userId && _channel != null) return;
    _stop();
    _userId = userId;

    _conversationIds = await _loadConversationIds(userId);

    final client = ref.read(supabaseClientProvider);
    _channel = client
        .channel('in-app-alerts-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          callback: (payload) {
            final row = payload.newRecord;
            if (row['user_id'] != userId) return;
            ref.invalidate(notificationsProvider);
            _showBanner(
              title: row['title'] as String? ?? 'Notification',
              body: stripHtmlForPreview(
                row['message'] as String? ?? '',
              ),
              onTap: () {
                _router?.go('/notifications');
              },
            );
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (payload) async {
            final row = payload.newRecord;
            final senderId = row['sender_id'] as String?;
            final conversationId = row['conversation_id'] as String?;
            if (senderId == null ||
                conversationId == null ||
                senderId == userId) {
              return;
            }

            if (!_conversationIds.contains(conversationId)) {
              _conversationIds = await _loadConversationIds(userId);
            }
            if (!_conversationIds.contains(conversationId)) return;

            ref.invalidate(conversationsProvider);
            final preview = row['content'] as String? ?? '';
            _showBanner(
              title: 'New message',
              body: preview.length > 80
                  ? '${preview.substring(0, 80)}...'
                  : preview,
              onTap: () {
                _router?.go('/messages');
              },
            );
          },
        )
        .subscribe();
  }

  void _stop() {
    if (_channel != null) {
      Supabase.instance.client.removeChannel(_channel!);
      _channel = null;
    }
    _userId = null;
    _conversationIds = {};
  }

  Future<Set<String>> _loadConversationIds(String userId) async {
    final res = await Supabase.instance.client
        .from('conversation_participants')
        .select('conversation_id')
        .eq('user_id', userId);
    return List<Map<String, dynamic>>.from(res as List)
        .map((r) => r['conversation_id'] as String)
        .toSet();
  }

  void _showBanner({
    required String title,
    required String body,
    VoidCallback? onTap,
  }) {
    final messenger = scaffoldMessengerKey.currentState;
    if (messenger == null) return;

    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 5),
        content: ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: body.isNotEmpty ? Text(body, maxLines: 2) : null,
        ),
        action: onTap != null
            ? SnackBarAction(label: 'Open', onPressed: onTap)
            : null,
      ),
    );
  }

  void handleForegroundPush(RemoteMessage message) {
    final title = message.notification?.title ??
        message.data['title'] as String? ??
        'Notification';
    final body = message.notification?.body ??
        message.data['body'] as String? ??
        '';
    _showBanner(title: title, body: body);
  }
}

final inAppNotificationServiceProvider =
    Provider<InAppNotificationService>((_) => InAppNotificationService());
