import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// First-launch flow: splash, then four intro slides, then sign up / sign in.
class WelcomeOnboardingPage extends ConsumerStatefulWidget {
  const WelcomeOnboardingPage({super.key});

  @override
  ConsumerState<WelcomeOnboardingPage> createState() =>
      _WelcomeOnboardingPageState();
}

class _WelcomeOnboardingPageState extends ConsumerState<WelcomeOnboardingPage> {
  final _controller = PageController();
  bool _showSplash = true;
  int _index = 0;
  Timer? _splashTimer;

  static const _slides = [
    (
      title: 'Find a shift that fits your week',
      body:
          'Browse kitchen, events, childcare and more at masjids near you — and sign up in a tap.',
    ),
    (
      title: 'Every hour of service counts',
      body:
          'Earn points when you check out, level up, unlock badges — and turn them into rewards or donations.',
    ),
    (
      title: 'Serve together, celebrate together',
      body:
          'Join a team, chat with coordinators and send kudos when someone goes the extra mile.',
    ),
    (
      title: 'Built around your prayers',
      body:
          'Shifts show prayer times, Ramadan mode moves suggestions to evenings, and nothing runs through Maghrib.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _splashTimer = Timer(const Duration(milliseconds: 1800), _leaveSplash);
  }

  void _leaveSplash() {
    if (mounted && _showSplash) setState(() => _showSplash = false);
  }

  Future<void> _finish(String route) async {
    await ref.read(preferencesServiceProvider).setWelcomeOnboardingComplete();
    ref.invalidate(welcomeCompleteProvider);
    if (mounted) context.go(route);
  }

  void _next() {
    if (_index < _slides.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: KhidmahColors.night,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 380),
          child: _showSplash ? _Splash(onTap: _leaveSplash) : _slidesView(),
        ),
      ),
    );
  }

  Widget _slidesView() {
    final last = _index == _slides.length - 1;
    return SafeArea(
      key: const ValueKey('slides'),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Row(
              children: [
                Text.rich(
                  TextSpan(
                    text: '0${_index + 1}',
                    children: [
                      TextSpan(
                        text: ' / 0${_slides.length}',
                        style: TextStyle(
                          color: KhidmahColors.lavender.withValues(alpha: .55),
                        ),
                      ),
                    ],
                  ),
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    color: KhidmahColors.lavender,
                  ),
                ),
                const Spacer(),
                if (!last)
                  _GlassButton(label: 'Skip', onTap: () => _finish('/signup')),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => _SlideBody(
                index: i,
                title: _slides[i].title,
                body: _slides[i].body,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 0, 26, 20),
            child: Row(
              children: [
                for (var i = 0; i < _slides.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      height: 5,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? KhidmahColors.amber
                            : Colors.white.withValues(alpha: .22),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
            child: last
                ? Column(
                    children: [
                      NfButton(
                        label: 'Create my account',
                        onPressed: () => _finish('/signup'),
                      ),
                      const SizedBox(height: 10),
                      NfButton(
                        label: 'I already have an account',
                        style: NfButtonStyle.ghostDark,
                        onPressed: () => _finish('/login'),
                      ),
                    ],
                  )
                : NfButton(label: 'Next', onPressed: _next),
          ),
        ],
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Continue to the introduction',
      child: GestureDetector(
        key: const ValueKey('splash'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          children: [
            const Positioned.fill(child: NfNightSky(moonScale: 1.6)),
            SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const NfLogo(size: 88),
                          const SizedBox(height: 26),
                          Text(
                            'Khidmah',
                            style: GoogleFonts.outfit(
                              fontSize: 44,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.3,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Serve your community.\nGrow with every hour.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              fontSize: 17,
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                              color: KhidmahColors.lavender,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 30),
                    child: Column(
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < 3; i++)
                              Container(
                                width: 7,
                                height: 7,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i == 0
                                      ? KhidmahColors.amber
                                      : Colors.white.withValues(alpha: .3),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'For masjids & community volunteers',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: KhidmahColors.lavender,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: .08),
      shape: StadiumBorder(
        side: BorderSide(color: Colors.white.withValues(alpha: .14)),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideBody extends StatelessWidget {
  const _SlideBody({
    required this.index,
    required this.title,
    required this.body,
  });
  final int index;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final artHeight = (c.maxHeight - 190).clamp(220.0, 380.0);
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: artHeight,
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: 390,
                    height: 380,
                    child: _Art(index: index),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 12, 26, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.outfit(
                        fontSize: 32,
                        height: 1.12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.8,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      body,
                      style: GoogleFonts.outfit(
                        fontSize: 15.5,
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                        color: KhidmahColors.lavender,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Illustrations for the four slides, drawn at 390×380 and scaled to fit.
class _Art extends StatelessWidget {
  const _Art({required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          width: 348,
          height: 348,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: .07)),
          ),
        ),
        Container(
          width: 300,
          height: 300,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: KhidmahColors.nightRaised,
          ),
        ),
        ...switch (index) {
          0 => _findShifts(),
          1 => _points(),
          2 => _together(),
          _ => _prayers(),
        },
      ],
    );
  }

  static Widget _floatCard({
    required Widget child,
    double width = 300,
    EdgeInsets? padding,
  }) {
    return Container(
      width: width,
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 40,
            spreadRadius: -18,
            offset: Offset(0, 24),
          ),
        ],
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: KhidmahColors.ink),
        child: child,
      ),
    );
  }

  static Widget _glass(String text, {IconData? icon, Widget? leading}) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: .16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ?leading,
          if (icon != null) Icon(icon, size: 16, color: KhidmahColors.amber),
          if (icon != null || leading != null) const SizedBox(width: 8),
          Text(
            text,
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _shiftCard(
    String title,
    String tag,
    KhidmahTone tagTone,
    String sub,
    int pts,
    double fill,
    Color fillColor,
    String count,
  ) {
    return _floatCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: NfType.title(size: 15))),
              NfTag(label: tag, tone: tagTone),
            ],
          ),
          const SizedBox(height: 3),
          Text(sub, style: NfType.meta(size: 12.5)),
          const SizedBox(height: 11),
          Row(
            children: [
              NfPointsPill(points: pts),
              const SizedBox(width: 9),
              Expanded(
                child: NfProgressBar(value: fill, color: fillColor),
              ),
              const SizedBox(width: 9),
              Text(
                count,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: KhidmahColors.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _findShifts() => [
    Positioned(
      top: 18,
      child: Container(
        width: 290,
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: .16)),
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, size: 18, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              'Try “kitchen”, “eid”, “saturday”',
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: KhidmahColors.lavender,
              ),
            ),
          ],
        ),
      ),
    ),
    Positioned(
      top: 84,
      left: 32,
      child: _shiftCard(
        'Eid Carnival Setup',
        'Sat 6 AM',
        KhidmahTone.amber,
        'Masjid · 1.2 mi',
        400,
        .42,
        KhidmahColors.amber,
        '5/12',
      ),
    ),
    Positioned(
      top: 196,
      right: 32,
      child: _shiftCard(
        'Iftar Meal Prep',
        'Thu',
        KhidmahTone.violet,
        'Community Kitchen · ends before Maghrib',
        250,
        .75,
        KhidmahColors.green,
        '9/12',
      ),
    ),
    Positioned(
      top: 168,
      right: 18,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: KhidmahColors.amber,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: KhidmahColors.amber.withValues(alpha: .6),
              blurRadius: 24,
              spreadRadius: -8,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: const Icon(Icons.add_rounded, color: KhidmahColors.onAmber),
      ),
    ),
    Positioned(
      bottom: 4,
      child: _glass(
        'Shifts near you this week',
        leading: Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: KhidmahColors.live,
            shape: BoxShape.circle,
          ),
        ),
      ),
    ),
  ];

  List<Widget> _points() => [
    Container(
      width: 236,
      height: 236,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: KhidmahColors.amber, width: 10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '2,690',
            style: GoogleFonts.outfit(
              fontSize: 46,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.4,
              color: Colors.white,
            ),
          ),
          Text(
            'points earned',
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: KhidmahColors.lavender,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
            decoration: BoxDecoration(
              color: KhidmahColors.amber,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Level 4 · Helper',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: KhidmahColors.onAmber,
              ),
            ),
          ),
        ],
      ),
    ),
    Positioned(
      top: 28,
      left: 10,
      child: _floatCard(
        width: 196,
        padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
        child: Row(
          children: [
            const NfIconTile(
              icon: Icons.schedule_rounded,
              tone: KhidmahTone.amber,
              size: 36,
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '+250 pts',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: KhidmahColors.green,
                  ),
                ),
                Text('Iftar Meal Prep · 2.5h', style: NfType.meta(size: 12)),
              ],
            ),
          ],
        ),
      ),
    ),
    Positioned(
      top: 60,
      right: 14,
      child: _glass('8-week streak', icon: Icons.local_fire_department_rounded),
    ),
    Positioned(
      bottom: 40,
      right: 10,
      child: _floatCard(
        width: 172,
        padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
        child: Row(
          children: [
            const NfIconTile(icon: Icons.workspace_premium_rounded, size: 36),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kitchen Pro', style: NfType.title(size: 13.5)),
                Text('Badge unlocked', style: NfType.meta(size: 12)),
              ],
            ),
          ],
        ),
      ),
    ),
    Positioned(bottom: 6, left: 22, child: _glass('1 hour = 100 pts')),
  ];

  List<Widget> _together() {
    const names = ['F', 'Y', 'B', 'M', 'K', 'O'];
    const tones = [
      KhidmahTone.violet,
      KhidmahTone.amber,
      KhidmahTone.green,
      KhidmahTone.blue,
      KhidmahTone.rose,
      KhidmahTone.violet,
    ];
    const pos = [
      Offset(0, -128),
      Offset(111, -64),
      Offset(111, 64),
      Offset(0, 128),
      Offset(-111, 64),
      Offset(-111, -64),
    ];
    return [
      _DashedCircle(size: 256),
      for (var i = 0; i < names.length; i++)
        Transform.translate(
          offset: pos[i] + const Offset(0, -30),
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: KhidmahColors.night,
            ),
            padding: const EdgeInsets.all(3),
            child: Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tones[i].soft,
              ),
              child: Text(
                names[i],
                style: GoogleFonts.outfit(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: tones[i].strong,
                ),
              ),
            ),
          ),
        ),
      Transform.translate(
        offset: const Offset(0, -30),
        child: Container(
          width: 160,
          height: 80,
          decoration: BoxDecoration(
            color: const Color(0xFF33296A),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: .14)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.groups_rounded,
                color: KhidmahColors.amber,
                size: 20,
              ),
              Text(
                'Your team',
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                '6 members · 4 going Sat',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: KhidmahColors.lavender,
                ),
              ),
            ],
          ),
        ),
      ),
      Positioned(
        bottom: 0,
        child: _floatCard(
          width: 322,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const NfAvatar(
                    name: 'Fatima',
                    size: 34,
                    tone: KhidmahTone.violet,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fatima sent you kudos',
                          style: NfType.title(size: 13.5),
                        ),
                        Text(
                          'Kitchen Coordinator',
                          style: NfType.meta(size: 11.5),
                        ),
                      ],
                    ),
                  ),
                  const NfPointsPill(points: 50),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '“You carried the whole packing line tonight. MashaAllah!”',
                style: NfType.body(size: 13),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _prayers() {
    const hours = ['4 PM', '5 PM', '6 PM', '7 PM', '8 PM'];
    return [
      Positioned(
        top: 8,
        child: _floatCard(
          width: 330,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Thursday', style: NfType.title(size: 14.5)),
                  ),
                  Text(
                    'Prayer-aware',
                    style: GoogleFonts.outfit(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: KhidmahColors.inkMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 192,
                child: Stack(
                  children: [
                    Column(
                      children: [
                        for (final h in hours)
                          SizedBox(
                            height: 38.4,
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 40,
                                  child: Text(
                                    h,
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: KhidmahColors.inkMuted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Divider(
                                    height: 1,
                                    color: KhidmahColors.line,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    Positioned(
                      left: 52,
                      top: 30,
                      width: 150,
                      height: 115,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: KhidmahColors.amberSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: KhidmahColors.amber,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Iftar Meal Prep',
                              style: NfType.title(size: 13.5),
                            ),
                            Text(
                              '4:30 – 7:00 PM',
                              style: GoogleFonts.outfit(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: KhidmahColors.onAmber,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Positioned(
                      right: 0,
                      top: 26,
                      child: NfTag(
                        label: 'Asr',
                        tone: KhidmahTone.violet,
                        icon: Icons.wb_twilight_rounded,
                      ),
                    ),
                    Positioned(
                      left: 52,
                      right: 0,
                      top: 160,
                      child: Row(
                        children: [
                          Expanded(
                            child: CustomPaint(
                              painter: _DashPainter(),
                              child: const SizedBox(height: 2),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const NfTag(
                            label: 'Maghrib',
                            tone: KhidmahTone.night,
                            icon: Icons.nights_stay_rounded,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      Positioned(
        bottom: 10,
        child: _glass(
          'Wraps up before Maghrib',
          icon: Icons.nights_stay_rounded,
        ),
      ),
    ];
  }
}

class _DashedCircle extends StatelessWidget {
  const _DashedCircle({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -30),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _DashedCirclePainter()),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: .18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final r = size.width / 2;
    const dashes = 60;
    for (var i = 0; i < dashes; i++) {
      final a0 = i * 2 * 3.14159 / dashes;
      canvas.drawArc(
        Rect.fromCircle(center: size.center(Offset.zero), radius: r),
        a0,
        2 * 3.14159 / dashes * .55,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = KhidmahColors.violet
      ..strokeWidth = 2;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 1), Offset(x + 5, 1), p);
      x += 9;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
