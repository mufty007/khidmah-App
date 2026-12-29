import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khidmah/core/router/app_router.dart';
import 'package:khidmah/data/models/user_role_data.dart';

void main() {
  const loading = AsyncLoading<UserRoleData>();
  const loaded = AsyncData(UserRoleData.empty);
  final failed = AsyncError<UserRoleData>('offline', StackTrace.empty);

  String? go(
    String location, {
    required bool signedIn,
    bool welcomeDone = true,
    bool introDone = true,
    AsyncValue<UserRoleData> role = loaded,
  }) {
    final uri = Uri.parse(location);
    return resolveRedirect(
      uri: uri,
      path: uri.path,
      signedIn: signedIn,
      welcomeDone: welcomeDone,
      introDone: introDone,
      role: role,
    );
  }

  group('reopening the app while signed in', () {
    test('goes home whether the role is loading, loaded or failed', () {
      for (final role in [loading, loaded, failed]) {
        expect(go('/welcome', signedIn: true, role: role), '/home');
        expect(go('/home', signedIn: true, role: role), isNull);
      }
    });

    test('goes home even if the welcome slides were never finished', () {
      expect(go('/welcome', signedIn: true, welcomeDone: false), '/home');
    });

    test('resumes first-time setup if it was never finished or skipped', () {
      expect(go('/welcome', signedIn: true, introDone: false), '/intro');
      expect(go('/intro', signedIn: true, introDone: false), isNull);
    });
  });

  group('opening the app signed out', () {
    test('shows the slides on first launch only', () {
      expect(go('/welcome', signedIn: false, welcomeDone: false), isNull);
      expect(go('/welcome', signedIn: false), '/login');
    });

    test('keeps app pages behind sign-in', () {
      expect(go('/home', signedIn: false), '/login');
      expect(go('/login', signedIn: false), isNull);
    });
  });

  test('signing in leaves the login page', () {
    expect(go('/login', signedIn: true, role: loading), '/home');
    expect(
      go('/login', signedIn: true, introDone: false, role: loading),
      '/intro',
    );
  });
}
