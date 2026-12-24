import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:liftup/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Liftup renderiza a marca', (WidgetTester tester) async {
    await tester.pumpWidget(const LiftupApp());
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('liftup'), findsOneWidget);
    // Descarta a árvore para cancelar os timers periódicos dos widgets.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
