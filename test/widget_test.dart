import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:liftup/main.dart';

void main() {
  testWidgets('Liftup renderiza a marca', (WidgetTester tester) async {
    await tester.pumpWidget(const LiftupApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
