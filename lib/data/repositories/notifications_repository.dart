import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.link,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String message;
  final String type;
  final String? link;
  final bool isRead;
  final DateTime createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      type: json['type'] as String? ?? '',
      link: json['link'] as String?,
      isRead: json['is_read'] == true,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class NotificationsRepository {
  NotificationsRepository(this._client);

  final SupabaseClient _client;
  RealtimeChannel? _channel;
  void Function()? _onChange;

  void subscribe(void Function() onChange) {
    _onChange = onChange;
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;

    _channel?.unsubscribe();
    _channel = _client.channel('notifications-changes');

    void maybeNotify(Map<String, dynamic>? row) {
      if (row == null) return;
      if (row['user_id'] == userId) _onChange?.call();
    }

    _channel!
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          callback: (payload) => maybeNotify(payload.newRecord),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'notifications',
          callback: (payload) => maybeNotify(payload.newRecord),
        )
        .subscribe();
  }

  void dispose() {
    if (_channel != null) _client.removeChannel(_channel!);
  }

  Future<List<AppNotification>> fetch() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final res = await _client
        .from('notifications')
        .select('*')
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(50);

    final list = (res as List)
        .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
        .toList();

    for (final n in list) {
      if (!n.isRead && DateTime.now().difference(n.createdAt).inDays > 14) {
        await markRead(n.id);
      }
    }

    return list
        .map(
          (n) => !n.isRead && DateTime.now().difference(n.createdAt).inDays > 14
              ? AppNotification(
                  id: n.id,
                  title: n.title,
                  message: n.message,
                  type: n.type,
                  link: n.link,
                  isRead: true,
                  createdAt: n.createdAt,
                )
              : n,
        )
        .toList();
  }

  Future<void> markRead(String id) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', id)
        .eq('user_id', user.id);
  }

  Future<void> markAllRead() async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', user.id)
        .eq('is_read', false);
  }

  /// Clears inbox badge entries created by the message push edge function.
  Future<void> markMessageNotificationsRead() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    final res = await _client
        .from('notifications')
        .select('id, type, link, title')
        .eq('user_id', user.id)
        .eq('is_read', false);

    final ids = List<Map<String, dynamic>>.from(res as List)
        .where(_isMessageNotificationRow)
        .map((n) => n['id'] as String)
        .toList();

    if (ids.isEmpty) return;

    await _client
        .from('notifications')
        .update({'is_read': true})
        .inFilter('id', ids)
        .eq('user_id', user.id);
  }

  static bool isMessageNotification(AppNotification n) {
    return n.type == 'message' ||
        (n.link?.contains('inbox') ?? false) ||
        (n.link?.contains('messages') ?? false) ||
        n.title.startsWith('New message');
  }

  static bool _isMessageNotificationRow(Map<String, dynamic> n) {
    final type = n['type'] as String? ?? '';
    final link = n['link'] as String? ?? '';
    final title = n['title'] as String? ?? '';
    return type == 'message' ||
        link.contains('inbox') ||
        link.contains('messages') ||
        title.startsWith('New message');
  }

  Future<void> deleteNotification(String id) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client
        .from('notifications')
        .delete()
        .eq('id', id)
        .eq('user_id', user.id);
  }
}
