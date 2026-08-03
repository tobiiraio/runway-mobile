import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:math' as math;
import '../../providers/providers.dart';
import '../../theme/colors.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _fillController;
  late AnimationController _exitController;
  late Animation<double> _fill;
  late Animation<double> _wordFade;
  late Animation<double> _tagFade;
  late Animation<double> _exitFade;

  @override
  void initState() {
    super.initState();

    _fillController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _fill = CurvedAnimation(parent: _fillController, curve: Curves.easeInOut);

    _wordFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _fillController,
        curve: const Interval(0.3, 0.7, curve: Curves.easeOut),
      ),
    );
    _tagFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _fillController,
        curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
      ),
    );
    _exitFade = Tween<double>(begin: 1, end: 0).animate(_exitController);

    _fillController.forward().then((_) async {
      await Future.delayed(const Duration(milliseconds: 500));
      await _navigate();
    });
  }

  Future<void> _navigate() async {
    if (!mounted) return;
    final authAsync = ref.read(authStateProvider);
    if (authAsync.isLoading) {
      await Future.doWhile(() async {
        await Future.delayed(const Duration(milliseconds: 50));
        if (!mounted) return false;
        return ref.read(authStateProvider).isLoading;
      });
    }
    if (!mounted) return;
    await _exitController.forward();
    if (!mounted) return;
    final isLoggedIn = ref.read(authStateProvider).valueOrNull ?? false;
    context.go(isLoggedIn ? '/dashboard' : '/auth/login');
  }

  @override
  void dispose() {
    _fillController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: FadeTransition(
        opacity: _exitFade,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _GridPainter()),

            // Rising color fill from bottom
            AnimatedBuilder(
              animation: _fill,
              builder: (_, __) => Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: size.width,
                  height: size.height * _fill.value,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        RunwayColors.brand.withValues(alpha: 0.30),
                        RunwayColors.brand.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Glowing scan line at fill boundary
            AnimatedBuilder(
              animation: _fill,
              builder: (_, __) {
                final y = size.height * (1 - _fill.value);
                return Positioned(
                  top: y,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 1.5,
                    decoration: BoxDecoration(
                      color: RunwayColors.brand.withValues(alpha: 0.85 * _fill.value),
                      boxShadow: [
                        BoxShadow(
                          color: RunwayColors.brand.withValues(alpha: 0.7 * _fill.value),
                          blurRadius: 18,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            // Center content
            SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 3),

                  // Wordmark rises and fades in
                  FadeTransition(
                    opacity: _wordFade,
                    child: AnimatedBuilder(
                      animation: _wordFade,
                      builder: (_, child) => Transform.translate(
                        offset: Offset(0, 18 * (1 - _wordFade.value)),
                        child: child,
                      ),
                      child: Text(
                        'RUNWAY',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 14,
                          color: Colors.white,
                          shadows: [
                            Shadow(color: RunwayColors.brand.withValues(alpha: 0.9), blurRadius: 24),
                            Shadow(color: RunwayColors.brand.withValues(alpha: 0.4), blurRadius: 60),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  FadeTransition(
                    opacity: _tagFade,
                    child: Text(
                      'Track your hours. Own your progress.',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        letterSpacing: 0.5,
                        color: Colors.white.withValues(alpha: 0.38),
                      ),
                    ),
                  ),

                  const Spacer(flex: 2),

                  // Progress bar + % counter
                  AnimatedBuilder(
                    animation: _fill,
                    builder: (_, __) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 48),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: _fill.value,
                              minHeight: 2,
                              backgroundColor: Colors.white.withValues(alpha: 0.07),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                RunwayColors.brand.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${(_fill.value * 100).toInt()}%',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              letterSpacing: 2,
                              color: RunwayColors.brand.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;
    const spacing = 40.0;
    final angleRad = 15.0 * math.pi / 180.0;
    final tan = math.tan(angleRad);
    if (tan == 0) return;
    final steps = (size.width / spacing).ceil() + (size.height / spacing).ceil() + 4;
    for (int i = -steps; i <= steps; i++) {
      final offset = i * spacing;
      canvas.drawLine(Offset(offset.toDouble(), size.height), Offset(offset + size.height / tan, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
