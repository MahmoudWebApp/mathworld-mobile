import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/exam_certificate_actions.dart';
import 'package:mathworld_mobile/widgets/mathworld_feedback.dart';

void main() {
  for (final rtl in [true, false]) {
    for (final dark in [true, false]) {
      testWidgets('Certificate and delete share geometry and independent callbacks $rtl/$dark', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var previewed = 0, deleted = 0;
        Future<void> render(bool enabled) => tester.pumpWidget(MaterialApp(
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          home: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: Scaffold(body: Padding(
              padding: const EdgeInsets.all(16),
              child: ExamCertificateActions(
                certificateLabel: rtl ? 'الشهادة' : 'Certificate',
                deleteLabel: rtl ? 'حذف' : 'Delete',
                onCertificate: enabled ? () => previewed++ : null,
                onDelete: enabled ? () => deleted++ : null,
              ),
            )),
          ),
        ));
        await render(true);
        final filled = find.byWidgetPredicate((w) => w is FilledButton);
        final outlined = find.byWidgetPredicate((w) => w is OutlinedButton);
        expect(tester.getSize(filled).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(filled).height, tester.getSize(outlined).height);
        final a = tester.widget<FilledButton>(filled).style!.shape!.resolve({});
        final b = tester.widget<OutlinedButton>(outlined).style!.shape!.resolve({});
        expect(a, b);
        await tester.tap(filled);
        expect(previewed, 1);
        expect(deleted, 0);
        await tester.tap(outlined);
        expect(deleted, 1);
        await render(false);
        expect(tester.widget<FilledButton>(filled).onPressed, isNull);
        expect(tester.widget<OutlinedButton>(outlined).onPressed, isNull);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Close X declines destructive confirmation, explicit action accepts', (tester) async {
    bool? decision;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) =>
      TextButton(onPressed: () async {
        decision = await showMathWorldConfirmation(context,
          title: 'Delete exam', message: 'This will remove the exam.',
          cancel: 'Close', confirm: 'Delete', destructive: true);
      }, child: const Text('Open confirmation')),
    ))));
    await tester.tap(find.text('Open confirmation'));
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsNothing);
    expect(find.byTooltip('Close'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(decision, false);
    await tester.tap(find.text('Open confirmation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(decision, true);
  });
}
