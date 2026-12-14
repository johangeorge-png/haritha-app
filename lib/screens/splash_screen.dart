import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';
import 'login_page.dart' show LoginPage;
import 'role_router.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Color paleYellow = Color(0xFFFFF8D9);

  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    // Logo pops up from nothing with a little bounce
    _scale = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));

    // ...and fades in quickly at the start
    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
    );

    HapticFeedback.lightImpact();

    // Check the saved login while the logo animation plays
    final Future<String?> sessionFuture = _checkSession();

    // Pop in, hold for a moment, then continue
    _controller.forward().then((_) async {
      await Future.delayed(const Duration(milliseconds: 500));
      final role = await sessionFuture;
      if (!mounted) return;
      if (role == null) {
        _goToLogin();
      } else {
        _goToHome(role);
      }
    });
  }

  Future<String?> _checkSession() async {
    try {
      return await AuthService().restoreSession();
    } catch (_) {
      return null; // any problem: just show the login page
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Not logged in: logo glides up to the login page (Hero)
  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        // Long enough for the logo to glide smoothly up to its new spot
        transitionDuration: const Duration(milliseconds: 1000),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const LoginPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
              ),
              child: child,
            ),
      ),
    );
  }

  // Already logged in: fade straight into that role's home page
  void _goToHome(String role) {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (context, animation, secondaryAnimation) =>
            homeForRole(role),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Same colour as the login page so the change is seamless
      backgroundColor: paleYellow,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            // The same Hero tag is used on the login page. Flutter moves the
            // logo from here (center) up to its place on the login page.
            child: Hero(
              tag: 'app_logo',
              createRectTween: (begin, end) =>
                  RectTween(begin: begin, end: end),
              child: Image.asset('assets/icon/app_icon.png', height: 140),
            ),
          ),
        ),
      ),
    );
  }
}
