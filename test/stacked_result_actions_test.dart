import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/mobile_section.dart';

void main() {
  for (final rtl in [true, false]) {
    testWidgets('Stacked study actions align and keep next visible $rtl', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var next = 0, back = 0;
      const backKey = ValueKey('back');
      const nextKey = ValueKey('next');
      Future<void> render(bool ready) => tester.pumpWidget(MaterialApp(
        home: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(body: MobileStudyDialog(
            title: 'Result', accent: Colors.green, stackActions: true,
            content: const Text('Detailed solution'),
            actions: [
              TextButton(key: backKey, onPressed: () => back++, child: const Text('Back')),
              FilledButton(key: nextKey, onPressed: ready ? () => next++ : null, child: const Text('Next')),
            ],
          )),
        ),
      ));
      await render(false);
      await tester.pumpAndSettle();
      final pending = tester.getRect(find.byKey(nextKey));
      final secondary = tester.getRect(find.byKey(backKey));
      expect(pending.width, greaterThan(240));
      expect(pending.left, closeTo(secondary.left, .1));
      expect(pending.right, closeTo(secondary.right, .1));
      expect(pending.top, greaterThan(secondary.bottom));
      expect(tester.widget<FilledButton>(find.byKey(nextKey)).onPressed, isNull);
      await render(true);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(nextKey)), pending);
      await tester.tap(find.byKey(nextKey));
      expect(next, 1);
      expect(back, 0);
      expect(tester.takeException(), isNull);
    });
  }
}
