import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:my_first_app/main.dart';

void main() {
  testWidgets('Add task test', (WidgetTester tester) async {
    // 1. Wrap app with ProviderScope (IMPORTANT pour Riverpod)
    await tester.pumpWidget(const ProviderScope(child: App()));

    // 2. attendre build complet
    await tester.pumpAndSettle();

    // 3. entrer texte dans le TextField
    await tester.enterText(find.byType(TextField), "Test task");

    // 4. cliquer sur bouton Add Task
    await tester.tap(find.text("Add"));
    await tester.pumpAndSettle();

    // 5. vérifier que la tâche existe dans UI
    expect(find.text('Test task'), findsOneWidget);
  });
}
