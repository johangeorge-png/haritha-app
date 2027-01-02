import 'dart:math' as math;
import 'package:flutter/cupertino.dart' show CupertinoPageRoute;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'citizen_home.dart';
import 'collector_home.dart';
import 'institution_home.dart';
import 'local_body_home.dart';
import 'admin_home.dart';
import 'reporter_home.dart';
import 'register_screen.dart';
import 'forgot_password_page.dart';
import '../services/auth_service.dart';

const Color green = Color(0xFF267A45);
const Color paleYellow = Color(0xFFFFF8D9);
const Color fieldFill = Color(0xFFF5F7F3);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final TextEditingController userController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool hidePassword = true;
  bool isLoading = false;
  String selectedRole = 'Citizen';

  // One controller drives the whole entrance animation (staggered).
  late final AnimationController _entranceController;
  // Shake animation for wrong/empty input.
  late final AnimationController _shakeController;

  final List<String> roles = const [
    'Citizen',
    'Collector',
    'Institution',
    'Local Body',
    'Admin',
  ];

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    // Wait a moment so the splash logo can fly into place first,
    // then reveal the rest of the page.
    Future.delayed(const Duration(milliseconds: 450), () {
      if (mounted) _entranceController.forward();
    });

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
  }

  @override
  void dispose() {
    userController.dispose();
    passwordController.dispose();
    _entranceController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  // Creates a fade + slide-up animation for a given part of the timeline.
  // begin/end are between 0.0 and 1.0 of the total entrance duration.
  Widget _staggered({
    required double begin,
    required double end,
    required Widget child,
    double slide = 0.12,
  }) {
    final animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(begin, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, slide),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: green,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  Widget _homeForRole() {
    switch (selectedRole) {
      case 'Collector':
        return const CollectorHomePage();
      case 'Institution':
        return const InstitutionHomePage();
      case 'Local Body':
        return const LocalBodyHomePage();
      case 'Admin':
        return const AdminHomePage();
      case 'Citizen':
      default:
        return const CitizenHomePage();
    }
  }

  Future<void> login() async {
    if (isLoading) return;
    FocusScope.of(context).unfocus();

    if (userController.text.trim().isEmpty || passwordController.text.isEmpty) {
      HapticFeedback.mediumImpact();
      _shakeController.forward(from: 0);
      _showMessage('Please enter User ID and Password');
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => isLoading = true);

    String? error;
    try {
      error = await AuthService().login(
        username: userController.text.trim(),
        password: passwordController.text,
        role: selectedRole,
      );
    } catch (e) {
      error = 'Cannot reach server. Is the backend running?';
    } finally {
      if (mounted) setState(() => isLoading = false);
    }

    if (!mounted) return;

    if (error != null) {
      HapticFeedback.mediumImpact();
      _shakeController.forward(from: 0);
      _showMessage(error);
      return;
    }

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (context, animation, secondaryAnimation) => _homeForRole(),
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

  // Opens the registration screen (household + commercial users).
  // Uses the iOS-style slide-in with swipe-back.
  void openRegistration() {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();

    Navigator.push(
      context,
      CupertinoPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  // Opens the public "Report a Violation" screen (no login needed).
  // Slides up from the bottom like an iOS modal and slides back down on exit.
  void openReporter() {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();

    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        reverseTransitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const ReporterHomePage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        },
      ),
    );
  }

  void openForgotPassword() {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();

    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (_) =>
            ForgotPasswordPage(initialUsername: userController.text.trim()),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: green),
      suffixIcon: suffix,
      filled: true,
      fillColor: fieldFill,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: green, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paleYellow,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            // iOS-style bouncy scrolling
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(25),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ---------- Logo (flies in from the splash screen) ----------
                Hero(
                  tag: 'app_logo',
                  createRectTween: (begin, end) =>
                      RectTween(begin: begin, end: end),
                  child: Image.asset('assets/icon/app_icon.png', height: 90),
                ),
                const SizedBox(height: 10),

                _staggered(
                  begin: 0.1,
                  end: 0.5,
                  child: const Text(
                    'HARITHA BIN',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: green,
                      letterSpacing: 2,
                    ),
                  ),
                ),

                const SizedBox(height: 5),

                _staggered(
                  begin: 0.15,
                  end: 0.55,
                  child: const Text(
                    'Digital Waste Management System',
                    style: TextStyle(fontSize: 13),
                  ),
                ),

                const SizedBox(height: 35),

                // ---------- Login card (slides up + shakes on error) ----------
                _staggered(
                  begin: 0.25,
                  end: 0.8,
                  slide: 0.2,
                  child: AnimatedBuilder(
                    animation: _shakeController,
                    builder: (context, child) {
                      // damped sine wave for a natural shake
                      final t = _shakeController.value;
                      final dx = (1 - t) * 10 * math.sin(t * 6 * math.pi);
                      return Transform.translate(
                        offset: Offset(dx, 0),
                        child: child,
                      );
                    },
                    child: _buildCard(),
                  ),
                ),

                const SizedBox(height: 12),

                // ---------- Report a violation ----------
                // Lives INSIDE the scrolling column (not pinned to the bottom),
                // so it can never overlap the form when the keyboard opens.
                _staggered(
                  begin: 0.7,
                  end: 1.0,
                  slide: 0.5,
                  child: TextButton.icon(
                    onPressed: openReporter,
                    icon: const Icon(Icons.report_outlined, color: green),
                    label: const Text(
                      'Report a Violation',
                      style: TextStyle(color: green),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text(
              'LOGIN',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: green,
              ),
            ),
          ),
          const SizedBox(height: 25),

          const Text('User ID / Phone Number'),
          const SizedBox(height: 8),
          TextField(
            controller: userController,
            textInputAction: TextInputAction.next,
            enabled: !isLoading,
            decoration: _inputDecoration(
              hint: 'Enter User ID or Phone Number',
              icon: Icons.person_outline,
            ),
          ),

          const SizedBox(height: 18),

          const Text('Password'),
          const SizedBox(height: 8),
          TextField(
            controller: passwordController,
            obscureText: hidePassword,
            enabled: !isLoading,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => login(),
            decoration: _inputDecoration(
              hint: 'Enter Password',
              icon: Icons.lock_outline,
              suffix: IconButton(
                // Icon cross-fades/rotates when toggled
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, animation) => RotationTransition(
                    turns: Tween<double>(
                      begin: 0.85,
                      end: 1.0,
                    ).animate(animation),
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Icon(
                    hidePassword ? Icons.visibility_off : Icons.visibility,
                    key: ValueKey(hidePassword),
                    color: green,
                  ),
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => hidePassword = !hidePassword);
                },
              ),
            ),
          ),

          const SizedBox(height: 6),

          // "Not registered? Register" on the left, "Forgot Password?" on the
          // right. Wrap lets them stack on very narrow screens instead of
          // overflowing.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Not registered?', style: TextStyle(fontSize: 13)),
                  TextButton(
                    onPressed: isLoading ? null : openRegistration,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 40),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Register',
                      style: TextStyle(
                        color: green,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: isLoading ? null : openForgotPassword,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Forgot Password?',
                  style: TextStyle(color: green, fontSize: 13),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          const Text('Login As', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),

          DropdownButtonFormField<String>(
            value: selectedRole,
            borderRadius: BorderRadius.circular(14),
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: green),
            decoration: _inputDecoration(hint: '', icon: Icons.badge_outlined),
            items: roles
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: isLoading
                ? null
                : (value) {
                    if (value != null) {
                      HapticFeedback.selectionClick();
                      setState(() => selectedRole = value);
                    }
                  },
          ),

          const SizedBox(height: 22),

          _AnimatedLoginButton(isLoading: isLoading, onPressed: login),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Login button: shrinks slightly when pressed (iOS feel) and morphs into a
// loading spinner while logging in.
// ---------------------------------------------------------------------------
class _AnimatedLoginButton extends StatefulWidget {
  final bool isLoading;
  final VoidCallback onPressed;

  const _AnimatedLoginButton({
    required this.isLoading,
    required this.onPressed,
  });

  @override
  State<_AnimatedLoginButton> createState() => _AnimatedLoginButtonState();
}

class _AnimatedLoginButtonState extends State<_AnimatedLoginButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.isLoading ? null : widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          height: 50,
          width: double.infinity,
          decoration: BoxDecoration(
            color: green,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: green.withOpacity(_pressed ? 0.15 : 0.35),
                blurRadius: _pressed ? 6 : 14,
                offset: Offset(0, _pressed ? 2 : 6),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: widget.isLoading
                ? const SizedBox(
                    key: ValueKey('loading'),
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'LOGIN',
                    key: ValueKey('text'),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}