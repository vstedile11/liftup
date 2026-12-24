import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'fmt.dart';
import 'i18n.dart';
import 'numpad_state.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/workout_screen.dart';
import 'settings.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';
import 'widgets/active_workout_dock.dart';
import 'widgets/rest_bar_overlay.dart';

/// Matriz de inversão de cor (tema claro sobre a base escura do app).
const _invertMatrix = <double>[
  -1, 0, 0, 0, 255,
  0, -1, 0, 0, 255,
  0, 0, -1, 0, 255,
  0, 0, 0, 1, 0,
];

/// Rotação de matiz de 180° (devolve o azul/verde após a inversão).
const _hue180Matrix = <double>[
  -0.574, 1.430, 0.144, 0, 0,
  0.426, 0.430, 0.144, 0, 0,
  0.426, 1.430, -0.856, 0, 0,
  0, 0, 0, 1, 0,
];

SystemUiOverlayStyle _systemUiFor({required bool lightTheme}) => SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: lightTheme ? Brightness.dark : Brightness.light,
      statusBarBrightness: lightTheme ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: lightTheme ? Brightness.dark : Brightness.light,
      systemNavigationBarContrastEnforced: false,
    );

bool _effectiveLight(AppThemeMode mode, Brightness platformBrightness) => switch (mode) {
      AppThemeMode.dark => false,
      AppThemeMode.light => true,
      AppThemeMode.system => platformBrightness == Brightness.light,
    };

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  ));
  runApp(const LiftupApp());
}

class LiftupApp extends StatefulWidget {
  const LiftupApp({super.key});

  @override
  State<LiftupApp> createState() => _LiftupAppState();
}

class _LiftupAppState extends State<LiftupApp> with WidgetsBindingObserver {
  final store = AppStore();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_applySystemUi);
    store.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    store.removeListener(_applySystemUi);
    store.dispose();
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    _applySystemUi();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Ao voltar para o app, tenta sincronizar alterações pendentes/baixar
    // novidades de outro aparelho.
    if (state == AppLifecycleState.resumed && store.signedIn) {
      unawaited(store.syncNow());
    }
  }

  void _applySystemUi() {
    if (!mounted) return;
    final platform = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final light = _effectiveLight(store.settings.themeMode, platform);
    SystemChrome.setSystemUIOverlayStyle(_systemUiFor(lightTheme: light));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Liftup',
      debugShowCheckedModeBanner: false,
      theme: LiftTheme.dark(),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final clamped = media.copyWith(
          textScaler: media.textScaler.clamp(minScaleFactor: 0.85, maxScaleFactor: 1.3),
        );
        return MediaQuery(
          data: clamped,
          child: AnimatedBuilder(
            animation: store,
            builder: (context, _) {
              final safeChild = child ?? const SizedBox.shrink();
              final platform =
                  MediaQuery.maybePlatformBrightnessOf(context) ??
                  WidgetsBinding.instance.platformDispatcher.platformBrightness;
              final light = _effectiveLight(store.settings.themeMode, platform);
              if (!light) return safeChild;
              // Tema claro: inverte a base escura e restaura os matizes.
              return ColorFiltered(
                colorFilter: const ColorFilter.matrix(_hue180Matrix),
                child: ColorFiltered(
                  colorFilter: const ColorFilter.matrix(_invertMatrix),
                  child: safeChild,
                ),
              );
            },
          ),
        );
      },
      home: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
            child: !store.ready
                ? const _SplashScreen(key: ValueKey('splash'))
                : RootShell(key: const ValueKey('root'), store: store),
          );
        },
      ),
    );
  }
}

class _SplashScreen extends StatefulWidget {
  const _SplashScreen({super.key});

  @override
  State<_SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<_SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _fade = CurvedAnimation(parent: _c, curve: Curves.easeInOut);
    _scale = Tween<double>(begin: 0.96, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: L.bg,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            child: const LiftMark(size: 88, opacity: 1),
          ),
        ),
      ),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key, required this.store});
  final AppStore store;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;
  Timer? _reminderTimer;
  int _seenNotice = 0;
  String _lastReminderKey = '';
  final Set<int> _builtTabs = {0};

  @override
  void initState() {
    super.initState();
    _seenNotice = widget.store.noticeSerial;
    widget.store.addListener(_onStoreChanged);
    _reminderTimer = Timer.periodic(const Duration(seconds: 20), (_) => _checkReminder());
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkReminder());
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreChanged);
    _reminderTimer?.cancel();
    super.dispose();
  }

  void _onStoreChanged() {
    final serial = widget.store.noticeSerial;
    if (serial == _seenNotice) return;
    _seenNotice = serial;
    final message = widget.store.notice;
    if (message == null || message.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _showNotice(message);
    });
  }

  void _showNotice(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _goTab(int i) {
    if (!mounted) return;
    setState(() {
      _index = i;
      _builtTabs.add(i);
    });
  }

  void _checkReminder() {
    if (!mounted) return;
    final store = widget.store;
    if (!store.ready) return;
    final s = store.settings;
    final now = DateTime.now();
    if (now.hour != s.reminderHour || now.minute != s.reminderMinute) return;
    if (!s.notifyWorkoutReminder && !s.notifyWeeklySummary) return;
    final key = '${now.year}-${now.month}-${now.day}-${now.hour}-${now.minute}';
    if (_lastReminderKey == key) return;
    final messages = <String>[];
    if (s.notifyWorkoutReminder && store.active == null) {
      messages.add(tr('Hora de treinar! 💪', 'Time to work out! 💪', '¡Hora de entrenar! 💪'));
    }
    if (s.notifyWeeklySummary && now.weekday == DateTime.monday) {
      messages.add(tr(
        'Resumo semanal: ${formatHours(store.weekHours)} h treinadas nesta semana.',
        'Weekly summary: ${formatHours(store.weekHours)} h trained this week.',
        'Resumen semanal: ${formatHours(store.weekHours)} h entrenadas esta semana.',
      ));
    }
    if (messages.isEmpty) return;
    _lastReminderKey = key;
    _showNotice(messages.join('\n'));
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return Scaffold(
      backgroundColor: L.bg,
      extendBody: true,
      // A página ocupa a tela inteira; a pílula do treino flutua por cima.
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: IndexedStack(
              index: _index,
              children: [
                _builtTabs.contains(0)
                    ? HomeScreen(store: store, onGoWorkout: () => _goTab(1))
                    : const SizedBox.shrink(),
                _builtTabs.contains(1)
                    ? WorkoutScreen(
                        store: store,
                        onCollapse: () => _goTab(0),
                        onGoHome: () => _goTab(0),
                      )
                    : const SizedBox.shrink(),
                _builtTabs.contains(2)
                    ? ProfileScreen(store: store, onGoWorkout: () => _goTab(1))
                    : const SizedBox.shrink(),
              ],
            ),
          ),
          // Pílula ancorada acima da tab bar, por cima do conteúdo.
          Positioned(
            left: 0,
            right: 0,
            bottom: _tabBarHeight(context),
            child: ValueListenableBuilder<bool>(
              valueListenable: numPadOpen,
              builder: (context, padOpen, _) => KeyboardInset(
                hidden: padOpen,
                child: AnimatedBuilder(
                  animation: store,
                  builder: (context, _) => ActiveWorkoutDock(
                    store: store,
                    visible: _index != 1 && !padOpen,
                    onOpen: () => _goTab(1),
                  ),
                ),
              ),
            ),
          ),
          // Barra de descanso: flutua acima da tab bar na tela de treino.
          // Com o teclado numérico aberto ela sai de cena para não cobrir as teclas.
          if (_index == 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: _tabBarHeight(context),
              child: ValueListenableBuilder<bool>(
                valueListenable: numPadOpen,
                builder: (context, padOpen, _) {
                  if (padOpen) return const SizedBox.shrink();
                  return AnimatedBuilder(
                    animation: store,
                    builder: (context, _) => RestBarOverlay(store: store),
                  );
                },
              ),
            ),
        ],
      ),
      // A tab bar sai de cena enquanto o teclado numérico está aberto.
      bottomNavigationBar: ValueListenableBuilder<bool>(
        valueListenable: numPadOpen,
        builder: (context, padOpen, _) {
          if (padOpen) return const SizedBox.shrink();
          return LiftBottomNav(
            index: _index,
            onChanged: _goTab,
          );
        },
      ),
    );
  }


  /// Altura da tab bar para ancorar a pílula por cima dela.
  double _tabBarHeight(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final labelHeight = MediaQuery.textScalerOf(context).scale(11) * 1.25;
    return 8 + 30 + 4 + labelHeight + math.max(bottom, 8);
  }
}
