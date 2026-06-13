import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/auth/widgets/auth_widgets.dart';
import 'package:khidmah/features/auth/widgets/google_sign_in_button.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = ref.read(authRepositoryProvider);
      await auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (mounted) {
        final introDone = await ref
            .read(preferencesServiceProvider)
            .isVolunteerIntroComplete();
        if (!mounted) return;
        context.go(introDone ? '/home' : '/intro');
      }
    } on AuthException catch (e) {
      setState(() {
        _error = e.message.contains('Invalid login credentials')
            ? 'Invalid email or password. Please try again.'
            : e.message;
      });
    } catch (e) {
      setState(() => _error = 'An unexpected error occurred.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
    } catch (e) {
      setState(() => _error = 'Google sign-in failed.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: KhidmahColors.authDark,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KhidmahAuthLogo(),
                const SizedBox(height: 28),
                Text(
                  'Welcome back',
                  style: GoogleFonts.outfit(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Sign in to pick up shifts and grow your points.',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    height: 1.45,
                    color: KhidmahColors.authMuted,
                  ),
                ),
                const SizedBox(height: 32),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.red.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      _error!,
                      style: GoogleFonts.outfit(
                        color: const Color(0xFFFFB4B4),
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                AuthDarkTextField(
                  label: 'Email',
                  controller: _emailController,
                  hint: 'aisha.rahman@email.com',
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  prefixIcon: Icons.mail_outline,
                ),
                const SizedBox(height: 20),
                AuthDarkTextField(
                  label: 'Password',
                  controller: _passwordController,
                  hint: '••••••••',
                  obscureText: _obscure,
                  prefixIcon: Icons.check_circle_outline,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: KhidmahColors.authMuted,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push('/forgot-password'),
                    style: TextButton.styleFrom(
                      foregroundColor: KhidmahColors.authAccent,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    child: Text(
                      'Forgot password?',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _loading ? null : _signIn,
                  style: FilledButton.styleFrom(
                    backgroundColor: KhidmahColors.authAccent,
                    foregroundColor: KhidmahColors.authDark,
                    disabledBackgroundColor:
                        KhidmahColors.authAccent.withValues(alpha: 0.5),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _loading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: KhidmahColors.authDark,
                          ),
                        )
                      : Text(
                          'Sign in',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
                const SizedBox(height: 28),
                const AuthOrDivider(dark: true),
                const SizedBox(height: 24),
                GoogleSignInButton(
                  label: 'Continue with Google',
                  onPressed: _googleSignIn,
                  loading: _loading,
                ),
                const SizedBox(height: 12),
                AuthPhoneButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Phone sign-in coming soon.'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 32),
                AuthFooterLink(
                  dark: true,
                  prefix: 'New to Khidmah? ',
                  action: 'Create an account',
                  onTap: () => context.push('/signup'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
