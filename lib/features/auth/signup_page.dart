import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/org_public_url.dart';
import 'package:khidmah/features/auth/widgets/auth_common.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

class SignupPage extends ConsumerStatefulWidget {
  const SignupPage({super.key});

  @override
  ConsumerState<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends ConsumerState<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;
  bool _obscure = true;
  bool _agreedToTerms = false;
  bool _loading = false;
  String? _error;
  String? _success;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()..onTap = () => _open('/terms');
    _privacyTap = TapGestureRecognizer()..onTap = () => _open('/privacy');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  Future<void> _open(String path) async {
    final ok = await launchUrl(
      Uri.parse('$kWebAppBaseUrl$path'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) nfToast(context, 'Couldn’t open the page', error: true);
  }

  Future<void> _signUp() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_agreedToTerms) {
      setState(() => _error = 'Please agree to the Terms and Privacy Policy.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _success = null;
    });
    try {
      final response = await ref
          .read(authRepositoryProvider)
          .signUp(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            fullName: _nameController.text.trim(),
          );
      if (response.session != null) {
        if (!mounted) return;
        final introDone = await ref
            .read(preferencesServiceProvider)
            .isVolunteerIntroComplete();
        if (!mounted) return;
        context.go(introDone ? '/home' : '/intro');
      } else {
        setState(() {
          _success =
              'Account created! Check your email to verify it, then sign in.';
        });
      }
    } on AuthException catch (e) {
      setState(() {
        _error = e.message.contains('already registered')
            ? 'This email is already registered. Sign in instead.'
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

  Future<void> _googleSignUp() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
    } catch (_) {
      setState(() => _error = 'Google sign-up failed. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final linkStyle = GoogleFonts.outfit(
      fontWeight: FontWeight.w700,
      color: KhidmahColors.violet,
    );
    return Scaffold(
      backgroundColor: KhidmahColors.page,
      body: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NfHero(
                    radius: 30,
                    padding: const EdgeInsets.fromLTRB(22, 16, 22, 26),
                    child: Row(
                      children: [
                        const NfLogo(size: 52),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Create your account',
                                style: GoogleFonts.outfit(
                                  fontSize: 25,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -.5,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Start earning points for every hour you serve.',
                                style: NfType.meta(
                                  size: 13.5,
                                  color: KhidmahColors.lavender,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AuthGoogleButton(
                            label: 'Sign up with Google',
                            onPressed: _loading ? null : _googleSignUp,
                          ),
                          const SizedBox(height: 14),
                          const AuthOrDivider(),
                          const SizedBox(height: 14),
                          NfField(
                            label: 'Full name',
                            icon: Icons.person_outline_rounded,
                            hint: 'Your name',
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            validator: (v) => (v?.trim().length ?? 0) < 2
                                ? 'Name must be at least 2 characters'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          NfField(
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
                            label: 'Password',
                            icon: Icons.lock_outline_rounded,
                            hint: 'At least 8 characters',
                            controller: _passwordController,
                            obscure: _obscure,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.newPassword],
                            onSubmitted: (_) => _signUp(),
                            validator: (v) => (v?.length ?? 0) < 8
                                ? 'Password must be at least 8 characters'
                                : null,
                            trailing: AuthEyeButton(
                              obscured: _obscure,
                              onTap: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          const SizedBox(height: 14),
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(
                              () => _agreedToTerms = !_agreedToTerms,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Checkbox(
                                    value: _agreedToTerms,
                                    onChanged: (v) => setState(
                                      () => _agreedToTerms = v ?? false,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text.rich(
                                      TextSpan(
                                        text: 'I agree to Khidmah’s ',
                                        children: [
                                          TextSpan(
                                            text: 'Terms',
                                            style: linkStyle,
                                            recognizer: _termsTap,
                                          ),
                                          const TextSpan(text: ' and '),
                                          TextSpan(
                                            text: 'Privacy Policy',
                                            style: linkStyle,
                                            recognizer: _privacyTap,
                                          ),
                                          const TextSpan(text: '.'),
                                        ],
                                      ),
                                      style: NfType.meta(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (_error != null) ...[
                            AuthMessage(text: _error!),
                            const SizedBox(height: 12),
                          ],
                          if (_success != null) ...[
                            AuthMessage(text: _success!, success: true),
                            const SizedBox(height: 12),
                          ],
                          NfButton(
                            label: 'Create account',
                            style: NfButtonStyle.night,
                            loading: _loading,
                            onPressed: _signUp,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      22,
                      16,
                      22,
                      16 + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: AuthFooterLink(
                      question: 'Already have an account?',
                      action: 'Sign in',
                      onTap: () => context.go('/login'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
