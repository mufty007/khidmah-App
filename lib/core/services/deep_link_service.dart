import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/router/app_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DeepLinkService {
  DeepLinkService(this._ref);

  final Ref _ref;
  final _appLinks = AppLinks();
  StreamSubscription<Uri>? _sub;

  Future<void> init() async {
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery) {
        _ref.read(appRouterProvider).go('/reset-password');
      }
    });

    final initial = await _appLinks.getInitialLink();
    if (initial != null) await _handleUri(initial);

    _sub = _appLinks.uriLinkStream.listen(
      _handleUri,
      onError: (Object e) => debugPrint('Deep link error: $e'),
    );
  }

  Future<void> _handleUri(Uri uri) async {
    if (uri.scheme != 'khidmah') return;

    try {
      await _ref.read(authRepositoryProvider).handleDeepLink(uri);

      final event = Supabase.instance.client.auth.currentSession;
      if (event != null &&
          (uri.host == 'login-callback' ||
              uri.queryParameters.containsKey('code') ||
              uri.fragment.contains('access_token'))) {
        _ref.invalidate(authStateProvider);
      }

      if (uri.fragment.contains('type=recovery') ||
          uri.queryParameters['type'] == 'recovery') {
        _ref.read(appRouterProvider).go('/reset-password');
      }
    } catch (e) {
      debugPrint('Failed to handle auth deep link: $e');
    }
  }

  void dispose() {
    _sub?.cancel();
  }
}

final deepLinkServiceProvider = Provider<DeepLinkService>((ref) {
  final service = DeepLinkService(ref);
  ref.onDispose(service.dispose);
  return service;
});
