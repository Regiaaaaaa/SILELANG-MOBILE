import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Animation Controllers
  late AnimationController _masterController;
  late AnimationController _breathController;
  late AnimationController _shimmerController;
  late AnimationController _morphController;
  late AnimationController _textRevealController;
  
  // Animations
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _breathAnimation;
  late Animation<double> _shimmerAnimation;
  late Animation<double> _morphAnimation;
  late Animation<double> _titleReveal;
  late Animation<double> _subtitleReveal;
  late Animation<Offset> _logoPosition;
  
  Timer? _navigationTimer;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startElegantSequence();
  }

  void _initializeAnimations() {
    // Master timeline controller
    _masterController = AnimationController(
      duration: const Duration(milliseconds: 3500),
      vsync: this,
    );
    
    // Subtle breathing effect
    _breathController = AnimationController(
      duration: const Duration(milliseconds: 4000),
      vsync: this,
    )..repeat(reverse: true);
    
    // Luxury shimmer effect
    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );
    
    // Morphing background
    _morphController = AnimationController(
      duration: const Duration(milliseconds: 8000),
      vsync: this,
    )..repeat();
    
    // Text reveal controller
    _textRevealController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    // Define elegant animations
    _logoScale = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _masterController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
    ));

    _logoOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _masterController,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
    ));

    _logoPosition = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _masterController,
      curve: const Interval(0.2, 0.8, curve: Curves.easeOutQuart),
    ));

    _breathAnimation = Tween<double>(
      begin: 0.95,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _breathController,
      curve: Curves.easeInOut,
    ));

    _shimmerAnimation = Tween<double>(
      begin: -2.0,
      end: 2.0,
    ).animate(CurvedAnimation(
      parent: _shimmerController,
      curve: Curves.easeInOut,
    ));

    _morphAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_morphController);

    _titleReveal = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _textRevealController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
    ));

    _subtitleReveal = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _textRevealController,
      curve: const Interval(0.3, 1.0, curve: Curves.easeOutCubic),
    ));
  }

  void _startElegantSequence() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasNavigated) {
        _executeSequence();
        
        _navigationTimer?.cancel();
        _navigationTimer = Timer(const Duration(seconds: 7), () {
          if (mounted && !_hasNavigated) {
            _hasNavigated = true;
            _executeExit();
          }
        });
      }
    });
  }

  void _executeSequence() async {
    if (!mounted) return;
    
    // Start breathing immediately
    _breathController.forward();
    
    // Start morphing background
    await Future.delayed(const Duration(milliseconds: 200));
    if (mounted && !_hasNavigated) _morphController.forward();
    
    // Logo entrance
    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted && !_hasNavigated) _masterController.forward();
    
    // Shimmer effect
    await Future.delayed(const Duration(milliseconds: 1200));
    if (mounted && !_hasNavigated) _shimmerController.forward();
    
    // Text reveal
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted && !_hasNavigated) _textRevealController.forward();
  }

  void _executeExit() async {
    // Elegant exit sequence
    _masterController.reverse();
    _textRevealController.reverse();
    
    await Future.delayed(const Duration(milliseconds: 1000));
    
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _masterController.dispose();
    _breathController.dispose();
    _shimmerController.dispose();
    _morphController.dispose();
    _textRevealController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _morphAnimation,
          _masterController,
          _breathController,
          _shimmerController,
          _textRevealController,
        ]),
        builder: (context, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: _buildMorphingGradient(),
            ),
            child: Stack(
              children: [
                // Subtle animated background pattern
                _buildBackgroundPattern(),
                
                // Main elegant content
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Elegant logo with sophisticated animations
                      _buildElegantLogo(),
                      
                      const SizedBox(height: 50),
                      
                      // Luxury title with reveal animation
                      _buildLuxuryTitle(),
                      
                      const SizedBox(height: 16),
                      
                      // Sophisticated subtitle
                      _buildSophisticatedSubtitle(),
                      
                      const SizedBox(height: 80),
                      
                      // Minimal loading indicator
                      _buildMinimalLoader(),
                    ],
                  ),
                ),
                
                // Elegant corner decorations
                _buildCornerDecorations(),
              ],
            ),
          );
        },
      ),
    );
  }

  LinearGradient _buildMorphingGradient() {
    double morphValue = _morphAnimation.value;
    
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(
          const Color(0xFF1A1A2E),
          const Color(0xFF16213E),
          math.sin(morphValue * math.pi),
        )!,
        Color.lerp(
          const Color(0xFF16213E),
          const Color(0xFF0F3460),
          math.cos(morphValue * math.pi * 0.7),
        )!,
        Color.lerp(
          const Color(0xFF0F3460),
          const Color(0xFF533483),
          math.sin(morphValue * math.pi * 1.3),
        )!,
      ],
      stops: const [0.0, 0.5, 1.0],
    );
  }

  Widget _buildBackgroundPattern() {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _morphAnimation,
        builder: (context, child) {
          return CustomPaint(
            painter: ElegantPatternPainter(_morphAnimation.value),
          );
        },
      ),
    );
  }

  Widget _buildElegantLogo() {
    return AnimatedBuilder(
      animation: _logoScale,
      builder: (context, child) {
        return SlideTransition(
          position: _logoPosition,
          child: Transform.scale(
            scale: _logoScale.value * _breathAnimation.value,
            child: Opacity(
              opacity: _logoOpacity.value,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.15),
                      Colors.white.withOpacity(0.05),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.7, 1.0],
                  ),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Stack(
                  children: [
                    // Shimmer overlay
                    AnimatedBuilder(
                      animation: _shimmerAnimation,
                      builder: (context, child) {
                        return ClipOval(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(-1.0 + _shimmerAnimation.value, -1.0),
                                end: Alignment(1.0 + _shimmerAnimation.value, 1.0),
                                colors: [
                                  Colors.transparent,
                                  Colors.white.withOpacity(0.3),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.5, 1.0],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    
                    // Logo content
                    Center(
                      child: Image.asset(
                        'assets/images/splash.png',
                        width: 120,
                        height: 120,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  Colors.amber.withOpacity(0.8),
                                  Colors.orange.withOpacity(0.6),
                                ],
                              ),
                            ),
                            child: const Icon(
                              Icons.gavel_rounded,
                              size: 80,
                              color: Colors.white,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLuxuryTitle() {
    return AnimatedBuilder(
      animation: _titleReveal,
      builder: (context, child) {
        return ClipRect(
          child: Transform.translate(
            offset: Offset(0, 50 * (1 - _titleReveal.value)),
            child: Opacity(
              opacity: _titleReveal.value,
              child: ShaderMask(
                shaderCallback: (bounds) {
                  return LinearGradient(
                    colors: [
                      Colors.white,
                      Colors.white.withOpacity(0.8),
                      Colors.white,
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ).createShader(bounds);
                },
                child: const Text(
                  'SI - LELANG',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 8,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        color: Colors.black26,
                        blurRadius: 20,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSophisticatedSubtitle() {
    return AnimatedBuilder(
      animation: _subtitleReveal,
      builder: (context, child) {
        return ClipRect(
          child: Transform.translate(
            offset: Offset(0, 30 * (1 - _subtitleReveal.value)),
            child: Opacity(
              opacity: _subtitleReveal.value,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.15),
                    width: 1,
                  ),
                  color: Colors.white.withOpacity(0.05),
                ),
                child: const Text(
                  'Sistem Lelang Online',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 2,
                    color: Colors.white70,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMinimalLoader() {
    return AnimatedBuilder(
      animation: _textRevealController,
      builder: (context, child) {
        return Opacity(
          opacity: _titleReveal.value * 0.6,
          child: SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(
              strokeWidth: 1,
              valueColor: AlwaysStoppedAnimation<Color>(
                Colors.white.withOpacity(0.4),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCornerDecorations() {
    return Stack(
      children: [
        // Top left decoration
        Positioned(
          top: 60,
          left: 30,
          child: AnimatedBuilder(
            animation: _masterController,
            builder: (context, child) {
              return Opacity(
                opacity: _logoOpacity.value * 0.3,
                child: Container(
                  width: 40,
                  height: 2,
                  color: Colors.white.withOpacity(0.4),
                ),
              );
            },
          ),
        ),
        
        // Bottom right decoration
        Positioned(
          bottom: 60,
          right: 30,
          child: AnimatedBuilder(
            animation: _masterController,
            builder: (context, child) {
              return Opacity(
                opacity: _logoOpacity.value * 0.3,
                child: Container(
                  width: 40,
                  height: 2,
                  color: Colors.white.withOpacity(0.4),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class ElegantPatternPainter extends CustomPainter {
  final double animationValue;

  ElegantPatternPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.02)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);
    
    // Draw elegant concentric circles with breathing effect
    for (int i = 1; i <= 3; i++) {
      double radius = 100.0 * i + math.sin(animationValue * 2 * math.pi) * 10;
      canvas.drawCircle(center, radius, paint);
    }
    
    // Draw diagonal lines pattern
    paint.color = Colors.white.withOpacity(0.01);
    for (int i = -10; i <= 10; i++) {
      double offset = i * 50.0 + animationValue * 20;
      canvas.drawLine(
        Offset(offset, 0),
        Offset(offset + size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}