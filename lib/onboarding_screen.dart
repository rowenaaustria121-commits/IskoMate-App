import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';
import 'start_session.dart';

// ─── Entry point ──────────────────────────────────────────────────────────────
// Call this from SplashScreen instead of going straight to SessionSetupScreen.
// It checks SharedPreferences and routes accordingly.
Future<Widget> getInitialScreen() async {
  final prefs = await SharedPreferences.getInstance();
  final seen  = prefs.getBool('onboarding_complete') ?? false;
  return seen ? const SessionSetupScreen() : const OnboardingScreen();
}

// ─── Data ─────────────────────────────────────────────────────────────────────
class _OnboardingPage {
  final Widget illustration;
  final String title;
  final String description;

  const _OnboardingPage({
    required this.illustration,
    required this.title,
    required this.description,
  });
}

// ─── Main screen ──────────────────────────────────────────────────────────────
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  late final AnimationController _fadeController;
  late final Animation<double>   _fadeAnimation;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor:            Colors.transparent,
      statusBarIconBrightness:   Brightness.light,
      systemNavigationBarColor:  kBackgroundColor,
      systemNavigationBarIconBrightness: Brightness.light,
    ));

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _markDoneAndNavigate() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const SessionSetupScreen()),
    );
  }

  void _nextPage() {
    if (_currentPage < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _markDoneAndNavigate();
    }
  }

  void _skip() => _markDoneAndNavigate();

  // ── Pages ──────────────────────────────────────────────────────────────────
  List<_OnboardingPage> get _pages => [
    _OnboardingPage(
      illustration: const _CameraIllustration(),
      title: "Know who's\npaying attention",
      description:
          "Iskomate's camera automatically detects and sorts every student "
          "by engagement level — no manual tracking needed.",
    ),
    _OnboardingPage(
      illustration: const _ModesIllustration(),
      title: "Two modes,\nyour choice",
      description:
          "Run a quick Solo session with just a timer, or go full Classroom "
          "mode with live engagement tracking for everyone.",
    ),
    _OnboardingPage(
      illustration: const _SummaryIllustration(),
      title: "A full picture\nafter every class",
      description:
          "When the session ends, get an averaged breakdown of how your class "
          "performed — and build a record over time.",
    ),
    _OnboardingPage(
      illustration: const _ChartIllustration(),
      title: "Track trends\nover time",
      description:
          "Your sessions build a history. See how engagement shifts across "
          "classes and spot patterns at a glance.",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Stack(
            children: [
              // ── Page view ────────────────────────────────────────────
              PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemBuilder: (_, i) => Column(
                  children: [
                    // Illustration area
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.42,
                      child: Center(child: _pages[i].illustration),
                    ),
                    // Text area
                    Expanded(
                      child: _TextArea(page: _pages[i]),
                    ),
                  ],
                ),
              ),

              // ── Skip button ─────────────────────────────────────────
              Positioned(
                top: 16,
                right: 20,
                child: AnimatedOpacity(
                  opacity: _currentPage < 3 ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: TextButton(
                    onPressed: _currentPage < 3 ? _skip : null,
                    child: const Text(
                      'Skip',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),

              // ── Bottom nav row ──────────────────────────────────────
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _NavRow(
                  currentPage: _currentPage,
                  totalPages:  _pages.length,
                  onNext:      _nextPage,
                  onDone:      _markDoneAndNavigate,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Text area ────────────────────────────────────────────────────────────────
class _TextArea extends StatelessWidget {
  final _OnboardingPage page;
  const _TextArea({required this.page});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 8, 32, 90),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              height: 1.2,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            page.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 14.5,
              height: 1.7,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Nav row ──────────────────────────────────────────────────────────────────
class _NavRow extends StatelessWidget {
  final int  currentPage;
  final int  totalPages;
  final VoidCallback onNext;
  final VoidCallback onDone;

  const _NavRow({
    required this.currentPage,
    required this.totalPages,
    required this.onNext,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLast = currentPage == totalPages - 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Dot indicators
          Row(
            children: List.generate(totalPages, (i) {
              final bool active = i == currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                margin: const EdgeInsets.only(right: 6),
                width:  active ? 28 : 18,
                height: 4,
                decoration: BoxDecoration(
                  color: active ? kAccentColor : Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          ),

          // Button
          isLast
              ? SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kAccentColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    onPressed: onDone,
                    child: const Text('Get Started'),
                  ),
                )
              : _ArrowButton(onPressed: onNext),
        ],
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _ArrowButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 52,
        height: 52,
        decoration: const BoxDecoration(
          color: kAccentColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x44B11212),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: const Icon(Icons.arrow_forward_rounded,
            color: Colors.white, size: 22),
      ),
    );
  }
}

// ─── Illustrations ────────────────────────────────────────────────────────────

/// Page 1 — Camera / engagement tracking
class _CameraIllustration extends StatelessWidget {
  const _CameraIllustration();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CustomPaint(
        size: const Size(300, 280),
        painter: _CameraPainter(),
      ),
    );
  }
}

class _CameraPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final accentRed  = const Color(0xFFB11212);
    final darkGrey   = const Color(0xFF2e2e2e);
    final medGrey    = const Color(0xFF333333);
    final darkerGrey = const Color(0xFF222222);
    final lightCream = const Color(0xFFEBE0D2);

    final paint = Paint()..isAntiAlias = true;

    // Shadow / ground ellipse
    paint.color = const Color(0xFF1a1a1a);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width * 0.5, size.height * 0.95),
          width: 240, height: 30),
      paint,
    );

    // Isometric camera — left face
    final leftFace = Path()
      ..moveTo(size.width * 0.22, size.height * 0.39)
      ..lineTo(size.width * 0.50, size.height * 0.26)
      ..lineTo(size.width * 0.50, size.height * 0.74)
      ..lineTo(size.width * 0.22, size.height * 0.88)
      ..close();
    paint.color = darkGrey;
    canvas.drawPath(leftFace, paint);

    // Right face
    final rightFace = Path()
      ..moveTo(size.width * 0.50, size.height * 0.26)
      ..lineTo(size.width * 0.78, size.height * 0.39)
      ..lineTo(size.width * 0.78, size.height * 0.88)
      ..lineTo(size.width * 0.50, size.height * 0.74)
      ..close();
    paint.color = medGrey;
    canvas.drawPath(rightFace, paint);

    // Top face
    final topFace = Path()
      ..moveTo(size.width * 0.22, size.height * 0.39)
      ..lineTo(size.width * 0.50, size.height * 0.26)
      ..lineTo(size.width * 0.78, size.height * 0.39)
      ..lineTo(size.width * 0.50, size.height * 0.52)
      ..close();
    paint.color = const Color(0xFF3d3d3d);
    canvas.drawPath(topFace, paint);

    // Lens housing on left face (centered around 35% x, 60% y)
    final lx = size.width * 0.355;
    final ly = size.height * 0.585;

    paint.color = darkerGrey;
    canvas.drawCircle(Offset(lx, ly), 26, paint);
    paint.color = const Color(0xFF1a1a1a);
    canvas.drawCircle(Offset(lx, ly), 21, paint);

    // Lens rings
    paint
      ..color = darkGrey
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(Offset(lx, ly), 21, paint);
    paint.color = const Color(0xFF292929);
    canvas.drawCircle(Offset(lx, ly), 15, paint);
    paint.style = PaintingStyle.fill;

    // Iris
    paint.color = accentRed.withOpacity(0.9);
    canvas.drawCircle(Offset(lx, ly), 11, paint);
    paint.color = const Color(0xFF8B0000);
    canvas.drawCircle(Offset(lx, ly), 6, paint);
    paint.color = const Color(0xFFFF3333).withOpacity(0.6);
    canvas.drawCircle(Offset(lx, ly), 3, paint);

    // Lens glint
    paint.color = Colors.white.withOpacity(0.4);
    canvas.drawCircle(Offset(lx - 4, ly - 4), 2.2, paint);

    // Mount bracket
    paint.color = const Color(0xFF2a2a2a);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width * 0.47, size.height * 0.18, 18, 22),
          const Radius.circular(4)),
      paint,
    );

    // Scan lines
    final scanPaint = Paint()
      ..color = accentRed.withOpacity(0.35)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final dashPainter = _DashedLinePainter(canvas, scanPaint);
    dashPainter.draw(Offset(lx - 10, ly + 18), Offset(size.width * 0.18, size.height * 0.87));
    dashPainter.draw(Offset(lx, ly + 20), Offset(size.width * 0.30, size.height * 0.90));
    dashPainter.draw(Offset(lx + 10, ly + 18), Offset(size.width * 0.43, size.height * 0.89));

    // Students on ground
    final studentData = [
      (size.width * 0.17, size.height * 0.82, const Color(0xFF3a3a3a), false),
      (size.width * 0.27, size.height * 0.84, accentRed,               true),
      (size.width * 0.38, size.height * 0.86, const Color(0xFF3a3a3a), false),
      (size.width * 0.48, size.height * 0.87, const Color(0xFF8B3A3A), false),
      (size.width * 0.57, size.height * 0.86, const Color(0xFF3a3a3a), false),
    ];

    for (final (sx, sy, color, _highlighted) in studentData) {
      // Head
      paint.color = color;
      canvas.drawCircle(Offset(sx, sy), 7, paint);
      // Body
      paint.color = color.withOpacity(0.8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(sx, sy + 14), width: 12, height: 12),
            const Radius.circular(2)),
        paint,
      );
    }

    // Engagement dots under students
    final dotColors = [
      lightCream.withOpacity(0.7),
      accentRed,
      Colors.white.withOpacity(0.1),
      const Color(0xFF8B3A3A),
      Colors.white.withOpacity(0.1),
    ];
    for (int i = 0; i < studentData.length; i++) {
      final (sx, sy, _, __) = studentData[i];
      paint.color = dotColors[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(sx, sy + 24), width: 12, height: 3),
            const Radius.circular(2)),
        paint,
      );
    }

    // Decorative circles top-right
    paint
      ..color = const Color(0xFF2e2e2e)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(size.width * 0.87, size.height * 0.26), 14, paint);
    paint.strokeWidth = 1.5;
    canvas.drawCircle(Offset(size.width * 0.94, size.height * 0.18), 9, paint);
    paint.style = PaintingStyle.fill;
    paint.color = const Color(0xFF292929);
    canvas.drawCircle(Offset(size.width * 0.87, size.height * 0.26), 6, paint);
    canvas.drawCircle(Offset(size.width * 0.94, size.height * 0.18), 3.5, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashedLinePainter {
  final Canvas canvas;
  final Paint  paint;
  _DashedLinePainter(this.canvas, this.paint);

  void draw(Offset from, Offset to) {
    const dashLen = 3.0;
    const gapLen  = 5.0;
    final dx = to.dx - from.dx;
    final dy = to.dy - from.dy;
    final dist = (to - from).distance;
    final steps = dist / (dashLen + gapLen);
    for (int i = 0; i < steps; i++) {
      final t1 = i * (dashLen + gapLen) / dist;
      final t2 = (i * (dashLen + gapLen) + dashLen) / dist;
      canvas.drawLine(
        Offset(from.dx + dx * t1, from.dy + dy * t1),
        Offset(from.dx + dx * t2, from.dy + dy * t2),
        paint,
      );
    }
  }
}

/// Page 2 — Two modes (Solo / Classroom)
class _ModesIllustration extends StatelessWidget {
  const _ModesIllustration();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CustomPaint(
        size: const Size(300, 280),
        painter: _ModesPainter(),
      ),
    );
  }
}

class _ModesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final accent = const Color(0xFFB11212);
    final cream  = const Color(0xFFEBE0D2);
    final cx = size.width  / 2;
    final cy = size.height / 2;
    const r  = 90.0;

    final paint = Paint()..isAntiAlias = true;

    // Background glow circles
    paint.color = const Color(0xFF2a2a2a);
    canvas.drawCircle(Offset(cx, cy), 100, paint);
    paint.color = const Color(0xFF2e2e2e);
    canvas.drawCircle(Offset(cx, cy), 80, paint);

    // Outer ring
    paint
      ..color = const Color(0xFF333333)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(Offset(cx, cy), 95, paint);
    paint.style = PaintingStyle.fill;

    // Solo arc (left half, cream)
    final arcRect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    paint
      ..color = cream.withOpacity(0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, -1.5708, 3.1416, false, paint); // top to bottom, left half

    // Classroom arc (right half, red)
    paint.color = accent.withOpacity(0.95);
    canvas.drawArc(arcRect, -1.5708, -3.1416, false, paint);

    // Center divider
    paint
      ..color = const Color(0xFF232323)
      ..strokeWidth = 2.5;
    canvas.drawLine(Offset(cx, cy - r + 2), Offset(cx, cy + r - 2), paint);

    // Center circle
    paint.style = PaintingStyle.fill;
    paint.color = const Color(0xFF232323);
    canvas.drawCircle(Offset(cx, cy), 34, paint);
    paint.color = const Color(0xFF272727);
    canvas.drawCircle(Offset(cx, cy), 28, paint);

    // Play triangle
    final triPaint = Paint()
      ..color = accent.withOpacity(0.9)
      ..isAntiAlias = true;
    final tri = Path()
      ..moveTo(cx - 8, cy - 10)
      ..lineTo(cx - 8, cy + 10)
      ..lineTo(cx + 12, cy)
      ..close();
    canvas.drawPath(tri, triPaint);

    // Labels
    // Removed: Solo, timer only, Class, live tracking labels

    // Solo person icon
    paint.color = cream.withOpacity(0.12);
    canvas.drawCircle(Offset(cx - 58, cy + 18), 10, paint);
    paint.color = cream.withOpacity(0.4);
    canvas.drawCircle(Offset(cx - 58, cy + 13), 5, paint);

    // Classroom people icons
    for (int i = 0; i < 3; i++) {
      paint.color = accent.withOpacity(0.4 + i * 0.15);
      canvas.drawCircle(Offset(cx + 40 + i * 13.0, cy + 13), 5, paint);
    }

    // Tick marks
    paint.color = const Color(0xFF444444);
    canvas.drawCircle(Offset(cx, cy - r + 3), 3, paint);
    canvas.drawCircle(Offset(cx, cy + r - 3), 3, paint);

    // Bottom label
    _drawText(canvas, 'PICK YOUR MODE', Offset(cx, size.height * 0.93), 7.5,
        Colors.white.withOpacity(0.15), FontWeight.w700, letterSpacing: 2.0);
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center,
    double fontSize,
    Color color,
    FontWeight weight, {
    double letterSpacing = 0,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
          letterSpacing: letterSpacing,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Page 3 — Session summary card
class _SummaryIllustration extends StatelessWidget {
  const _SummaryIllustration();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CustomPaint(
        size: const Size(300, 280),
        painter: _SummaryPainter(),
      ),
    );
  }
}

class _SummaryPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final accent   = const Color(0xFFB11212);
    final cream    = const Color(0xFFEBE0D2);
    final barely   = const Color(0xFF8B3A3A);
    final cardBg   = const Color(0xFF2e2e2e);
    final darkCard = const Color(0xFF2a2a2a);
    final paint = Paint()..isAntiAlias = true;

    // Ground shadow
    paint.color = const Color(0xFF1a1a1a);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width / 2, size.height * 0.97),
          width: 210, height: 22),
      paint,
    );

    // Slightly rotated card behind
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(0.085);
    paint.color = darkCard;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(-62, -100, 124, 196),
          const Radius.circular(10)),
      paint,
    );
    canvas.restore();

    // Main card
    final cardRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(size.width / 2, size.height / 2),
            width: 136,
            height: 202),
        const Radius.circular(12));
    paint.color = cardBg;
    canvas.drawRRect(cardRect, paint);

    // Card header (red)
    paint.color = accent;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(size.width / 2 - 68, size.height / 2 - 101, 136, 30),
        topLeft: const Radius.circular(12),
        topRight: const Radius.circular(12),
      ),
      paint,
    );

    // Notch
    paint.color = const Color(0xFF333333);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(size.width / 2, size.height / 2 - 106),
              width: 36,
              height: 16),
          const Radius.circular(4)),
      paint,
    );

    _drawText(canvas, 'SESSION ENDED',
        Offset(size.width / 2, size.height / 2 - 89), 6.5,
        Colors.white, FontWeight.w800, letterSpacing: 0.8);

    _drawText(canvas, 'CMSC 125 — Sec A',
        Offset(size.width / 2, size.height / 2 - 65), 9.5,
        Colors.white, FontWeight.w900);

    _drawText(canvas, 'Duration: 01:04:22',
        Offset(size.width / 2, size.height / 2 - 51), 7.0,
        Colors.white38, FontWeight.w500);

    // Overall box
    paint.color = accent;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(size.width / 2, size.height / 2 - 22),
              width: 110,
              height: 40),
          const Radius.circular(6)),
      paint,
    );
    _drawText(canvas, 'Overall',
        Offset(size.width / 2, size.height / 2 - 32), 6.5,
        Colors.white60, FontWeight.w500);
    _drawText(canvas, 'Highly Engaged  68.4%',
        Offset(size.width / 2, size.height / 2 - 15), 7.5,
        Colors.white, FontWeight.w900);

    // Row tiles
    final tileData = [
      (cream,    const Color(0xFF332C2B), 'Engaged',        '17.2%'),
      (barely,   Colors.white,            'Barely Engaged', '9.1%'),
      (darkCard, Colors.white38,          'Not Engaged',    '5.3%'),
    ];

    for (int i = 0; i < tileData.length; i++) {
      final (bg, fg, label, pct) = tileData[i];
      final ty = size.height / 2 + 8 + i * 22.0;
      paint.color = bg;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(size.width / 2, ty),
                width: 110, height: 18),
            const Radius.circular(4)),
        paint,
      );
      if (bg == darkCard) {
        paint
          ..color = const Color(0xFF3a3a3a)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(size.width / 2, ty),
                  width: 110, height: 18),
              const Radius.circular(4)),
          paint,
        );
        paint.style = PaintingStyle.fill;
      }
      _drawTextLeft(canvas, label,
          Offset(size.width / 2 - 52, ty), 7.0, fg, FontWeight.w700);
      _drawTextRight(canvas, pct,
          Offset(size.width / 2 + 52, ty), 7.5, fg, FontWeight.w800);
    }

    // Checkmark badge (top right area)
    paint.color = accent.withOpacity(0.12);
    canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.25), 18, paint);
    paint.color = accent.withOpacity(0.18);
    canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.25), 12, paint);

    final checkPaint = Paint()
      ..color = accent.withOpacity(0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final cx = size.width * 0.82;
    final cy = size.height * 0.25;
    final check = Path()
      ..moveTo(cx - 6, cy)
      ..lineTo(cx - 1, cy + 5)
      ..lineTo(cx + 7, cy - 6);
    canvas.drawPath(check, checkPaint);
  }

  void _drawText(Canvas canvas, String text, Offset center, double fontSize,
      Color color, FontWeight weight, {double letterSpacing = 0}) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(
              color: color, fontSize: fontSize, fontWeight: weight,
              letterSpacing: letterSpacing)),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawTextLeft(Canvas canvas, String text, Offset left, double fontSize,
      Color color, FontWeight weight) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(left.dx, left.dy - tp.height / 2));
  }

  void _drawTextRight(Canvas canvas, String text, Offset right, double fontSize,
      Color color, FontWeight weight) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(right.dx - tp.width, right.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Page 4 — Engagement chart over multiple sessions ────────────────────────
class _ChartIllustration extends StatelessWidget {
  const _ChartIllustration();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CustomPaint(
        size: const Size(300, 280),
        painter: _ChartPainter(),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  void _centredText(
    Canvas canvas,
    String text,
    Offset centre,
    double fontSize,
    Color color,
    FontWeight weight, {
    double letterSpacing = 0,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: weight,
            letterSpacing: letterSpacing),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, centre - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final accent = const Color(0xFFB11212);
    final cream  = const Color(0xFFEBE0D2);
    final barely = const Color(0xFF8B3A3A);
    final paint  = Paint()..isAntiAlias = true;

    // ── Card ─────────────────────────────────────────────────────────────────
    final cardL = size.width  * 0.06;
    final cardT = size.height * 0.05;
    final cardR = size.width  * 0.94;
    final cardB = size.height * 0.91;
    final cardW = cardR - cardL;
    final cardH = cardB - cardT;

    paint.color = const Color(0xFF1e1e1e);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cardL + 4, cardT + 4, cardW, cardH),
          const Radius.circular(14)),
      paint,
    );
    paint.color = const Color(0xFF2a2a2a);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cardL, cardT, cardW, cardH),
          const Radius.circular(14)),
      paint,
    );
    paint.color = accent.withOpacity(0.15);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(cardL, cardT, cardW, 32),
        topLeft: const Radius.circular(14),
        topRight: const Radius.circular(14),
      ),
      paint,
    );
    _centredText(canvas, 'ENGAGEMENT HISTORY',
        Offset(size.width / 2, cardT + 16), 7.5,
        accent.withOpacity(0.9), FontWeight.w800, letterSpacing: 1.2);

    // ── Plot bounds ───────────────────────────────────────────────────────────
    final pL = cardL + 36;
    final pR = cardR - 16;
    final pT = cardT + 44;
    final pB = cardB - 36;
    final pW = pR - pL;
    final pH = pB - pT;

    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final gy = pB - pH * i / 4;
      canvas.drawLine(Offset(pL, gy), Offset(pR, gy), gridPaint);
      _centredText(canvas, '${i * 25}%',
          Offset(pL - 18, gy), 6.5, Colors.white24, FontWeight.w600);
    }

    const sessions = ['S1', 'S2', 'S3', 'S4', 'S5', 'S6'];
    final groupW = pW / sessions.length;
    for (int i = 0; i < sessions.length; i++) {
      _centredText(canvas, sessions[i],
          Offset(pL + groupW * i + groupW / 2, pB + 14),
          7.0, Colors.white30, FontWeight.w600);
    }

    // ── Stacked bars ──────────────────────────────────────────────────────────
    const data = [
      [55.0, 22.0, 14.0,  9.0],
      [62.0, 18.0, 12.0,  8.0],
      [48.0, 25.0, 17.0, 10.0],
      [70.0, 15.0,  9.0,  6.0],
      [58.0, 20.0, 14.0,  8.0],
      [68.0, 17.0,  9.0,  6.0],
    ];
    final segColors = [accent, cream, barely, Colors.white.withOpacity(0.18)];
    final barW = groupW * 0.52;

    for (int i = 0; i < data.length; i++) {
      final cx   = pL + groupW * i + groupW / 2;
      final left = cx - barW / 2;
      double yBase = pB;

      for (int s = 0; s < 4; s++) {
        final segH   = pH * data[i][s] / 100;
        final segTop = yBase - segH;
        final isTop  = s == 0;
        final isBot  = s == 3;

        paint.color = segColors[s];
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(left, segTop, barW, segH + 0.5),
            topLeft:     isTop ? const Radius.circular(4) : Radius.zero,
            topRight:    isTop ? const Radius.circular(4) : Radius.zero,
            bottomLeft:  isBot ? const Radius.circular(2) : Radius.zero,
            bottomRight: isBot ? const Radius.circular(2) : Radius.zero,
          ),
          paint,
        );

        if (!isTop) {
          paint
            ..color = const Color(0xFF232323)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8;
          canvas.drawLine(
              Offset(left, segTop), Offset(left + barW, segTop), paint);
          paint.style = PaintingStyle.fill;
        }

        if (isTop && segH > 14) {
          final tp = TextPainter(
            text: TextSpan(
              text: '${data[i][0].toInt()}%',
              style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 6.5,
                  fontWeight: FontWeight.w800),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas,
              Offset(cx - tp.width / 2, segTop + segH / 2 - tp.height / 2));
        }

        yBase = segTop;
      }
    }

    // ── Trend line ────────────────────────────────────────────────────────────
    final trendPts = List.generate(data.length, (i) => Offset(
      pL + groupW * i + groupW / 2,
      pB - pH * data[i][0] / 100,
    ));

    final trendPath = Path()
      ..moveTo(trendPts.first.dx, trendPts.first.dy);
    for (int i = 1; i < trendPts.length; i++) {
      final p = trendPts[i - 1];
      final c = trendPts[i];
      final mx = (p.dx + c.dx) / 2;
      trendPath.cubicTo(mx, p.dy, mx, c.dy, c.dx, c.dy);
    }
    canvas.drawPath(
      trendPath,
      Paint()
        ..color = cream.withOpacity(0.55)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    for (final pt in trendPts) {
      paint.color = cream.withOpacity(0.85);
      canvas.drawCircle(pt, 3.5, paint);
      paint.color = const Color(0xFF2a2a2a);
      canvas.drawCircle(pt, 1.8, paint);
    }

    // ── Legend ────────────────────────────────────────────────────────────────
    final legendY = cardB - 16;
    final legendItems = [
      (accent,                         'Highly'),
      (cream,                          'Engaged'),
      (barely,                         'Barely'),
      (Colors.white.withOpacity(0.25), 'Not'),
    ];
    final lSpacing = cardW / legendItems.length;

    for (int i = 0; i < legendItems.length; i++) {
      final (color, label) = legendItems[i];
      final lx = cardL + lSpacing * i + lSpacing / 2;

      paint.color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(lx - 16, legendY), width: 8, height: 8),
          const Radius.circular(2),
        ),
        paint,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
              color: Colors.white.withOpacity(0.45),
              fontSize: 6.5,
              fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(lx - 10, legendY - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}