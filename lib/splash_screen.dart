import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:math';

import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // Fade/slide entrance
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  // Progress bar (0.0 → 1.0, loops)
  Timer? _barTimer;
  double _progress = 0.0;

  // Blink
  Timer? _blinkScheduler;
  bool _isBlinking = false;
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _setSystemUIOverlay();
    _setupEntrance();
    _startProgressBar();
    _scheduleBlink();
    _navigateToStart();
  }

  void _setSystemUIOverlay() {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0F0F0F),
      systemNavigationBarIconBrightness: Brightness.light,
    ));
  }

  void _setupEntrance() {
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    ));

    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _fadeController.forward();
    });
  }

  void _startProgressBar() {
    _barTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
      if (!mounted) return;
      setState(() {
        _progress += 0.012;
        if (_progress >= 1.0) _progress = 0.0;
      });
    });
  }

  void _scheduleBlink() {
    final delay = Duration(
      milliseconds: 1200 + _random.nextInt(2500),
    );
    _blinkScheduler = Timer(delay, _doBlink);
  }

  void _doBlink() async {
    if (!mounted) return;
    setState(() => _isBlinking = true);

    await Future.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    setState(() => _isBlinking = false);

    _scheduleBlink(); // schedule next blink
  }

  Future<void> _navigateToStart() async {
    await Future.delayed(const Duration(milliseconds: 3000));
    if (!mounted) return;
    final screen = await getInitialScreen();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _barTimer?.cancel();
    _blinkScheduler?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildMascot(),
                const SizedBox(height: 48),
                _buildProgressBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMascot() {
    return SizedBox(
      width: 140,
      height: 140,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Body
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF8B1A1A),
                borderRadius: BorderRadius.circular(28),
              ),
            ),
          ),

          // Camera dot
          Align(
            alignment: Alignment.topCenter,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0F0F0F),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),

          // Screen bezel
          Positioned(
            top: 24,
            left: 12,
            right: 12,
            bottom: 6,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0F0F0F),
                borderRadius: BorderRadius.circular(17),
              ),
              padding: const EdgeInsets.all(5),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF111111),
                  borderRadius: BorderRadius.circular(13),
                ),
                // Eyes row
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildEye(),
                    _buildEye(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEye() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 80),
      width: 32,
      height: _isBlinking ? 3 : 32,
      decoration: BoxDecoration(
        color: const Color(0xFF8B1A1A),
        borderRadius: BorderRadius.circular(9),
      ),
      child: _isBlinking
          ? null
          : Center(
              child: Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF4040),
                  shape: BoxShape.circle,
                ),
              ),
            ),
    );
  }

  Widget _buildProgressBar() {
    return Container(
      width: 48,
      height: 3,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: _progress,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF8B1A1A),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
      ),
    );
  }
}