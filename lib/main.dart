
import 'package:provider/provider.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'flutter_flow/flutter_flow_util.dart';
import 'flutter_flow/nav/nav.dart';
import 'index.dart';

// E-555 SQLITE DATABASE
import 'data/e555_database.dart';
import 'data/e555_preferences.dart';
import 'data/e555_contrast.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  GoRouter.optionURLReflectsImperativeAPIs = true;
  usePathUrlStrategy();

  await FlutterFlowTheme.initialize();

  // INITIALIZE SQLITE DATABASE
  await E555Database.instance.initialize();

  debugPrint('E-555 SQLite initialized successfully.');

  // INITIALIZE APP STATE
  final appState = FFAppState();
  await appState.initializePersistedState();
  await E555Preferences.instance.initialize();

  runApp(
    ChangeNotifierProvider(
      create: (context) => appState,
      child: MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  // This widget is the root of your application.

  @override
  State<MyApp> createState() => _MyAppState();

  static _MyAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>()!;
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {

  late AppStateNotifier _appStateNotifier;
  late GoRouter _router;

  String getRoute([RouteMatch? routeMatch]) {
    final RouteMatch lastMatch =
        routeMatch ??
        _router.routerDelegate.currentConfiguration.last;

    final RouteMatchList matchList =
        lastMatch is ImperativeRouteMatch
            ? lastMatch.matches
            : _router.routerDelegate.currentConfiguration;

    return matchList.uri.path;
  }

  List<String> getRouteStack() =>
      _router.routerDelegate.currentConfiguration.matches
          .map((e) => getRoute(e))
          .toList();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    E555Preferences.instance.addListener(_preferencesChanged);
    _appStateNotifier = AppStateNotifier.instance;
    _router = createRouter(_appStateNotifier);
  }

  void _preferencesChanged() { if (mounted) setState(() {}); }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) E555Preferences.instance.restoreAwake();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    E555Preferences.instance.removeListener(_preferencesChanged);
    super.dispose();
  }

  void setThemeMode(ThemeMode mode) async {
    await E555Preferences.instance.setDarkMode(mode == ThemeMode.dark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'E-555',
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', ''),
      ],
      theme: E555Contrast.enabled ? ThemeData(
        brightness: Brightness.light,
        useMaterial3: false,
        scaffoldBackgroundColor: E555Contrast.background,
        colorScheme: ColorScheme.light(primary: E555Contrast.green, secondary: E555Contrast.green, error: E555Contrast.red),
        dividerColor: const Color(0xFF444444),
      ) : ThemeData(
        brightness: Brightness.light,
        useMaterial3: false,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: false,
        scaffoldBackgroundColor: const Color(0xFF171717),
        canvasColor: const Color(0xFF262626),
        cardColor: const Color(0xFF262626),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFE655), onPrimary: Color(0xFF171717),
          secondary: Color(0xFF86EFAC), onSecondary: Color(0xFF171717),
          surface: Color(0xFF262626), onSurface: Color(0xFFF5F5F5),
          error: Color(0xFFFCA5A5), onError: Color(0xFF171717),
        ),
        dividerColor: const Color(0xFF707070),
        dialogTheme: const DialogThemeData(backgroundColor: Color(0xFF262626)),
        inputDecorationTheme: const InputDecorationTheme(
          labelStyle: TextStyle(color: Color(0xFFE0E0E0)),
          hintStyle: TextStyle(color: Color(0xFFBDBDBD)),
          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF9CA3AF))),
          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFFFE655), width: 2)),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFF166534),
          contentTextStyle: TextStyle(color: Colors.white),
        ),
        textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: const Color(0xFFFFE655))),
      ),
      themeMode: E555Contrast.dark ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: Duration.zero,
      routerConfig: _router,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final scale = E555Preferences.instance.scale;
        final dark = E555Contrast.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: E555Contrast.background,
            systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          ),
          child: MediaQuery(data: media.copyWith(textScaler: E555TextScaler(media.textScaler, scale)),
            child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}

/// Preserve Android's own accessibility scaling and apply the app preference on top.
class E555TextScaler extends TextScaler {
  const E555TextScaler(this.system, this.factor);
  final TextScaler system;
  final double factor;
  @override
  double scale(double fontSize) => system.scale(fontSize * factor);
  @override
  double get textScaleFactor => system.textScaleFactor * factor;
  @override
  bool operator ==(Object other) => other is E555TextScaler && other.system == system && other.factor == factor;
  @override
  int get hashCode => Object.hash(system, factor);
}
