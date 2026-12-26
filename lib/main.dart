import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/splash_screen.dart';

// Brand colours (same values the screens use)
const Color brandGreen = Color(0xFF267A45);
const Color brandPaleYellow = Color(0xFFFFF8D9);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep the app in portrait mode (all screens are designed for it)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const HarithaBinApp());
}

class HarithaBinApp extends StatelessWidget {
  const HarithaBinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HARITHA BIN',

      // Bouncy iOS-style scrolling for every list in the app
      scrollBehavior: const IosScrollBehavior(),

      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: brandGreen,
          primary: brandGreen,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F9F5),

        // iOS-style slide transition when moving between pages (all platforms)
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          },
        ),

        // Stops Material 3 from tinting the green app bars when scrolling
        appBarTheme: const AppBarTheme(
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
        ),

        // Green cursor and text selection in every text field
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: brandGreen,
          selectionColor: brandGreen.
          withOpacity(0.25),
          selectionHandleColor: brandGreen,
        ),

        // No grey ripple flash: the screens use their own press animations
        splashFactory: InkRipple.splashFactory,
      ),

      home: const SplashScreen(),
    );
  }
}

// Bouncing physics everywhere, no Android glow, and mouse/trackpad dragging
// (useful when testing on desktop or web)
class IosScrollBehavior extends MaterialScrollBehavior {
  const IosScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.trackpad,
  };
}
