import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/mathsuper_file_progress.dart';

void main() {
  for (final fails in [false, true]) {
    testWidgets('File progress closes on ${fails ? "failure" : "success"} without popping page', (tester) async {
      final result = Completer<int>();
      int? received;
      Object? error;
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
        builder: (context) => TextButton(
          child: const Text('Export'),
          onPressed: () async {
            try {
              received = await prepareMathSuperFile(context,
                message: 'Preparing file…', prepare: () => result.future);
            } catch (e) {
              error = e;
            }
          },
        ),
      ))));
      await tester.tap(find.text('Export'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Preparing file…'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      if (fails) {
        result.completeError(StateError('offline'));
      } else {
        result.complete(42);
      }
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Export'), findsOneWidget);
      if (fails) {
        expect(error, isA<StateError>());
      } else {
        expect(received, 42);
      }
    });
  }
}
