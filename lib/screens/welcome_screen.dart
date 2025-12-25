import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:confetti/confetti.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../constants/constants.dart';
import '../providers/app_config_provider.dart';
import 'main_navigation.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  late ConfettiController _confettiController;
  late AnimationController _textAnimController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    // Confetti Controller - 2 seconds only
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 2));
    _confettiController.play();

    // Text Animation Controller
    _textAnimController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _textAnimController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
      ),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _textAnimController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
      ),
    );

    _textAnimController.forward();

    // Listen to auth state changes
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.session != null && mounted) {
        _navigateToHome();
      }
    });
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _textAnimController.dispose();
    super.dispose();
  }

  void _navigateToHome() {
    final user = Supabase.instance.client.auth.currentUser;
    final isPrivileged = privilegedEmails.contains(user?.email);

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            MainNavigation(isAdmin: isPrivileged),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      // 1. استخدام Web Client ID الخاص بك
      const webClientId =
          '815345663174-ferri88ud343iotglmihu1bhvlhgjag9.apps.googleusercontent.com';

      // 2. إعداد Google Sign In
      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: webClientId,
        scopes: ['email', 'profile'],
      );

      // 3. فتح النافذة المنبثقة (Native Pop-up)
      final googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        setState(() => _isLoading = false);
        return; // المستخدم أغلق النافذة
      }

      // 4. الحصول على التوكن
      final googleAuth = await googleUser.authentication;
      final accessToken = googleAuth.accessToken;
      final idToken = googleAuth.idToken;

      if (idToken == null) {
        throw 'لم يتم العثور على ID Token من Google';
      }

      // 5. تسجيل الدخول في Supabase
      // ملاحظة: المستمع في initState سيقوم بالتوجيه تلقائياً عند تغيير حالة المصادقة
      await Supabase.instance.client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        // التحقق من نوع الخطأ لعرض رسالة أوضح
        String errorMessage = 'فشل تسجيل الدخول';
        if (e.toString().contains('sign_in_failed')) {
          errorMessage = 'تأكد من إعدادات SHA-1 في Google Cloud Console';
        } else if (e.toString().contains('network')) {
          errorMessage = 'تحقق من اتصال الإنترنت';
        } else {
          errorMessage = 'خطأ: $e';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _continueAsGuest() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const MainNavigation(isAdmin: false),
      ),
    );
  }

  Path drawStar(Size size) {
    double degToRad(double deg) => deg * (pi / 180.0);
    const numberOfPoints = 5;
    final halfWidth = size.width / 2;
    final externalRadius = halfWidth;
    final internalRadius = halfWidth / 2.5;
    final degreesPerStep = degToRad(360 / numberOfPoints);
    final halfDegreesPerStep = degreesPerStep / 2;
    final path = Path();
    final fullAngle = degToRad(360);
    path.moveTo(size.width, halfWidth);

    for (double step = 0; step < fullAngle; step += degreesPerStep) {
      path.lineTo(halfWidth + externalRadius * cos(step),
          halfWidth + externalRadius * sin(step));
      path.lineTo(halfWidth + internalRadius * cos(step + halfDegreesPerStep),
          halfWidth + internalRadius * sin(step + halfDegreesPerStep));
    }
    path.close();
    return path;
  }

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<AppConfigProvider>(context);
    final settings = config.settings;
    final welcomeTitle =
        settings['welcome_title'] ?? 'أهلاً بكم في عالم\nمجمع تنزيلات الرحمة';
    final welcomeSubtitle =
        settings['welcome_subtitle'] ?? 'حيث تنوع البضاعة والأسعار المناسبة';
    final logoUrl = settings['app_logo_url'];

    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  primaryBlue.withValues(alpha: 0.9),
                  const Color(0xFF001a4d),
                  Colors.black,
                ],
              ),
            ),
          ),

          // Animated Background Circles
          Positioned(
            top: -100,
            right: -100,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(seconds: 2),
              builder: (context, value, child) => Opacity(
                opacity: value * 0.3,
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accentGold.withValues(alpha: 0.5),
                        Colors.transparent
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            bottom: -50,
            left: -50,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(seconds: 2),
              builder: (context, value, child) => Opacity(
                opacity: value * 0.2,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [primaryBlue, Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Main Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                children: [
                  const Spacer(flex: 1),

                  // Logo with Glow - Responsive
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // حجم الشعار يتغير بناءً على عرض الشاشة
                      final screenWidth = MediaQuery.of(context).size.width;
                      final logoSize = (screenWidth * 0.3).clamp(80.0, 150.0);

                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.5, end: 1.0),
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOut,
                        builder: (context, value, child) => Transform.scale(
                          scale: value,
                          child: Container(
                            width: logoSize,
                            height: logoSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: accentGold.withValues(alpha: 0.5),
                                  blurRadius: 35,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border:
                                      Border.all(color: accentGold, width: 3),
                                  shape: BoxShape.circle,
                                ),
                                child: logoUrl != null &&
                                        logoUrl.toString().isNotEmpty
                                    ? Image.network(
                                        logoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            _buildFallbackLogo(),
                                      )
                                    : _buildFallbackLogo(),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 35),

                  // Welcome Text
                  SlideTransition(
                    position: _slideAnimation,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: Column(
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              welcomeTitle,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.tajawal(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              welcomeSubtitle,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.tajawal(
                                fontSize: 16,
                                color: accentGold,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(flex: 2),

                  // Login Buttons
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      children: [
                        // Google Sign In Button
                        SizedBox(
                          width: double.infinity,
                          height: 58,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _signInWithGoogle,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black87,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 8,
                              shadowColor: Colors.black.withValues(alpha: 0.3),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.black54,
                                    ),
                                  )
                                : FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Image.network(
                                          'https://www.google.com/favicon.ico',
                                          width: 24,
                                          height: 24,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(Icons.g_mobiledata,
                                                  size: 28),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          'تسجيل الدخول بـ Google',
                                          style: GoogleFonts.tajawal(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Guest Button
                        SizedBox(
                          width: double.infinity,
                          height: 58,
                          child: OutlinedButton(
                            onPressed: _continueAsGuest,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  width: 2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.shopping_bag_outlined),
                                  const SizedBox(width: 10),
                                  Text(
                                    'تصفح كزائر',
                                    style: GoogleFonts.tajawal(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 25),

                        // Terms text
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'بتسجيل دخولك، فإنك توافق على شروط الاستخدام',
                            style: GoogleFonts.tajawal(
                              fontSize: 12,
                              color: Colors.white38,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.pink,
                Colors.orange,
                Colors.purple,
                accentGold,
              ],
              createParticlePath: drawStar,
              numberOfParticles: 15,
              gravity: 0.3,
              emissionFrequency: 0.1,
              maxBlastForce: 12,
              minBlastForce: 5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackLogo() {
    return Image.asset(
      'assets/icon/app_icon.png',
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.shopping_bag_rounded,
        size: 60,
        color: primaryBlue,
      ),
    );
  }
}
