import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

class VolunteerIntroPage extends ConsumerStatefulWidget {
  const VolunteerIntroPage({super.key});

  @override
  ConsumerState<VolunteerIntroPage> createState() => _VolunteerIntroPageState();
}

class _VolunteerIntroPageState extends ConsumerState<VolunteerIntroPage> {
  final _controller = PageController();
  int _index = 0;

  static const _slides = [
    (
      icon: Icons.explore_outlined,
      title: 'Discover opportunities',
      body: 'Find volunteer shifts near you and sign up in seconds.',
    ),
    (
      icon: Icons.qr_code_2,
      title: 'Check in with your QR code',
      body: 'Show your QR at the volunteer station for fast check-in and out.',
    ),
    (
      icon: Icons.trending_up,
      title: 'Track hours and growth',
      body: 'See completed shifts, hours, rewards, and certificates in one place.',
    ),
  ];

  Future<void> _finish() async {
    await ref.read(preferencesServiceProvider).setVolunteerIntroComplete();
    ref.invalidate(introCompleteProvider);
    if (mounted) context.go('/home');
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
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: KhidmahColors.gold.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Icon(s.icon, size: 44, color: KhidmahColors.gold),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          s.body,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            color: Colors.white70,
                            height: 1.5,
                          ),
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
                (i) => Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _index
                        ? KhidmahColors.gold
                        : Colors.white24,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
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
                  ),
                  child: Text(
                    _index < _slides.length - 1 ? 'Next' : 'Get started',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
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
