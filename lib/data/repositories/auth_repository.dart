import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/core/config/env.dart';

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  Session? get currentSession => _client.auth.currentSession;
  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
  }) {
    return _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
    );
  }

  Future<void> resetPasswordForEmail(String email) {
    return _client.auth.resetPasswordForEmail(email);
  }

  Future<UserResponse> updatePassword(String password) {
    return _client.auth.updateUser(UserAttributes(password: password));
  }

  Future<bool> signInWithGoogle() async {
    return _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: Env.oauthRedirectUrl,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  /// Permanently deletes the signed-in account through the `delete-account`
  /// Edge Function (see supabase/functions/delete-account), then drops the
  /// session on this phone. Throws if the server did not confirm deletion.
  Future<void> deleteAccount() async {
    final res = await _client.functions.invoke('delete-account');
    final data = res.data;
    if (data is! Map || data['deleted'] != true) {
      throw Exception('Account deletion was not confirmed');
    }
    try {
      // The login no longer exists on the server, so only clear it locally.
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {}
  }

  Future<void> handleDeepLink(Uri uri) async {
    await _client.auth.getSessionFromUrl(uri);
  }
}
