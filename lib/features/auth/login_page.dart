import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/auth/widgets/auth_common.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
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
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .signInWithPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      if (!mounted) return;
      final introDone = await ref
          .read(preferencesServiceProvider)
          .isVolunteerIntroComplete();
      if (!mounted) return;
      context.go(introDone ? '/home' : '/intro');
    } on AuthException catch (e) {
      setState(() {
        _error = e.message.contains('Invalid login credentials')
            ? 'That email and password don’t match. Try again or reset your password.'
            : e.message;
      });
    } catch (_) {
      setState(
        () => _error =
            'Something went wrong. Check your connection and try again.',
      );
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
    } catch (_) {
      setState(() => _error = 'Google sign-in failed. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: KhidmahColors.night,
        body: Stack(
          children: [
            const Positioned.fill(child: NfNightSky(moonScale: 1.3)),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: c.maxHeight),
                    child: IntrinsicHeight(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 16),
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: NfLogo(size: 60),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Welcome back',
                              style: GoogleFonts.outfit(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.75,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Sign in to pick up shifts and grow your points.',
                              style: NfType.body(color: KhidmahColors.lavender),
                            ),
                            const SizedBox(height: 28),
                            NfField(
                              dark: true,
                              label: 'Email',
                              icon: Icons.mail_outline_rounded,
                              hint: 'you@email.com',
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              validator: validateEmail,
                            ),
                            const SizedBox(height: 14),
                            NfField(
                              dark: true,
                              label: 'Password',
                              icon: Icons.lock_outline_rounded,
                              controller: _passwordController,
                              obscure: _obscure,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onSubmitted: (_) => _signIn(),
                              validator: (v) => (v == null || v.isEmpty)
                                  ? 'Enter your password'
                                  : null,
                              trailing: AuthEyeButton(
                                dark: true,
                                obscured: _obscure,
                                onTap: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: () =>
                                    context.push('/forgot-password'),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  foregroundColor: KhidmahColors.amber,
                                ),
                                child: Text(
                                  'Forgot password?',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            if (_error != null) ...[
                              AuthMessage(text: _error!, dark: true),
                              const SizedBox(height: 12),
                            ],
                            NfButton(
                              label: 'Sign in',
                              loading: _loading,
                              onPressed: _signIn,
                            ),
                            const SizedBox(height: 14),
                            const AuthOrDivider(dark: true),
                            const SizedBox(height: 14),
                            AuthGoogleButton(
                              label: 'Continue with Google',
                              onPressed: _loading ? null : _googleSignIn,
                            ),
                            const Spacer(),
                            const SizedBox(height: 18),
                            AuthFooterLink(
                              dark: true,
                              question: 'New to Khidmah?',
                              action: 'Create an account',
                              onTap: () => context.go('/signup'),
                            ),
                            const SizedBox(height: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
