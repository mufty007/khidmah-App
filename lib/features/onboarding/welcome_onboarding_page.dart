import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/theme/khidmah_typography.dart';

/// Shown once on first app install, before login or signup.
class WelcomeOnboardingPage extends ConsumerStatefulWidget {
  const WelcomeOnboardingPage({super.key});

  @override
  ConsumerState<WelcomeOnboardingPage> createState() =>
      _WelcomeOnboardingPageState();
}

class _WelcomeOnboardingPageState extends ConsumerState<WelcomeOnboardingPage> {
  final _controller = PageController();
  int _index = 0;

  static const _slides = [
    (
      icon: Icons.favorite_rounded,
      title: 'Welcome to Khidmah',
      body:
          'The volunteer platform built for mosques and community organizations.',
    ),
    (
      icon: Icons.volunteer_activism_outlined,
      title: 'Serve your community',
      body:
          'Discover opportunities, sign up for shifts, and check in with your QR code.',
    ),
    (
      icon: Icons.insights_outlined,
      title: 'Track your impact',
      body:
          'Log hours, earn rewards, message coordinators, and grow as a volunteer.',
    ),
  ];

  Future<void> _finish() async {
    await ref.read(preferencesServiceProvider).setWelcomeOnboardingComplete();
    ref.invalidate(welcomeCompleteProvider);
    if (mounted) context.go('/login');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KhidmahColors.primary,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _finish,
                child: Text(
                  'Skip',
                  style: GoogleFonts.outfit(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final s = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: KhidmahColors.gold.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Icon(s.icon, size: 48, color: KhidmahColors.gold),
                        ),
                        const SizedBox(height: 36),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: KhidmahTypography.display(color: Colors.white)
                              .copyWith(fontSize: 28),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          s.body,
                          textAlign: TextAlign.center,
                          style: KhidmahTypography.subtitle(color: Colors.white70)
                              .copyWith(fontSize: 16),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _slides.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: i == _index ? 24 : 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: i == _index ? KhidmahColors.gold : Colors.white24,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (_index < _slides.length - 1) {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      );
                    } else {
                      _finish();
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: KhidmahColors.gold,
                    foregroundColor: KhidmahColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    _index < _slides.length - 1 ? 'Next' : 'Get started',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: TextButton(
                onPressed: () => context.go('/login'),
                child: Text(
                  'I already have an account',
                  style: GoogleFonts.outfit(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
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
