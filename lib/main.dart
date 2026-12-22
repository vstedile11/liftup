import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'numpad_state.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/workout_screen.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';
import 'widgets/active_workout_dock.dart';
import 'widgets/rest_bar_overlay.dart';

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

class _LiftupAppState extends State<LiftupApp> {
  final store = AppStore();

  @override
  void initState() {
    super.initState();
    store.load();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Liftup',
      debugShowCheckedModeBanner: false,
      theme: LiftTheme.dark(),
      home: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          if (!store.ready) {
            return const Scaffold(
              backgroundColor: L.bg,
              body: Center(child: LiftMark(size: 64, opacity: 0.9)),
            );
          }
          return RootShell(store: store);
        },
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
                HomeScreen(store: store, onGoWorkout: () => setState(() => _index = 1)),
                WorkoutScreen(
                  store: store,
                  onCollapse: () => setState(() => _index = 0),
                  onGoHome: () => setState(() => _index = 0),
                ),
                ProfileScreen(store: store),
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
                    onOpen: () => setState(() => _index = 1),
                  ),
                ),
              ),
            ),
          ),
          // Barra de descanso: flutua acima da tab bar na tela de treino,
          // mesmo com o teclado numérico aberto.
          if (_index == 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: _tabBarHeight(context),
              child: AnimatedBuilder(
                animation: store,
                builder: (context, _) => RestBarOverlay(store: store),
              ),
            ),
        ],
      ),
      // A tab bar nunca some (é parte básica do app).
      bottomNavigationBar: LiftBottomNav(
        index: _index,
        onChanged: (i) => setState(() => _index = i),
      ),
    );
  }

  /// Altura da tab bar para ancorar a pílula por cima dela.
  double _tabBarHeight(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return 8 + 30 + 4 + 15 + math.max(bottom, 8);
  }
}
