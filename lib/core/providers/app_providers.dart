import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/core/services/preferences_service.dart';
import 'package:khidmah/data/repositories/auth_repository.dart';
import 'package:khidmah/data/repositories/user_role_repository.dart';
import 'package:khidmah/data/repositories/volunteer_dashboard_repository.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/data/models/user_role_data.dart';

final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider)),
);

final userRoleRepositoryProvider = Provider<UserRoleRepository>(
  (ref) => UserRoleRepository(ref.watch(supabaseClientProvider)),
);

final dashboardRepositoryProvider = Provider<VolunteerDashboardRepository>((
  ref,
) {
  final repo = VolunteerDashboardRepository(ref.watch(supabaseClientProvider));
  ref.onDispose(repo.dispose);
  return repo;
});

/// Loaded in `main()` before the app starts and overridden there.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override sharedPreferencesProvider'),
);

final preferencesServiceProvider = Provider<PreferencesService>(
  (ref) => PreferencesService(ref.watch(sharedPreferencesProvider)),
);

final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

final welcomeCompleteProvider = Provider<bool>((ref) {
  return ref.watch(preferencesServiceProvider).isWelcomeOnboardingComplete;
});

final introCompleteProvider = Provider<bool>((ref) {
  return ref.watch(preferencesServiceProvider).isVolunteerIntroComplete;
});

final userRoleProvider = FutureProvider<UserRoleData>((ref) async {
  ref.watch(authStateProvider);
  return ref.watch(userRoleRepositoryProvider).fetchRole();
});

final dashboardProvider =
    AsyncNotifierProvider<DashboardNotifier, DashboardData>(
      DashboardNotifier.new,
    );

class DashboardNotifier extends AsyncNotifier<DashboardData> {
  @override
  Future<DashboardData> build() async {
    final repo = ref.read(dashboardRepositoryProvider);
    repo.subscribe(() {
      ref.invalidateSelf();
    });
    return repo.fetch();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = AsyncData(await ref.read(dashboardRepositoryProvider).fetch());
  }
}

final headerProfileProvider = FutureProvider<Map<String, String?>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  final user = client.auth.currentUser;
  if (user == null) return {'name': null, 'initial': 'U'};

  final profile = await client
      .from('profiles')
      .select('full_name, avatar_url')
      .eq('user_id', user.id)
      .maybeSingle();

  final name =
      (profile?['full_name'] as String?)?.trim() ??
      (user.userMetadata?['full_name'] as String?)?.trim() ??
      user.email?.split('@').first ??
      'User';
  return {
    'name': name,
    'initial': name.isNotEmpty ? name[0].toUpperCase() : 'U',
    'avatar_url': profile?['avatar_url'] as String?,
  };
});
