import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/utils/math_ratio.dart';

void main() {
  test('missing counts retain a dash rather than a fabricated zero', () {
    expect(mathRatio(6, null), '\u20666 / —\u2069');
    expect(mathRatio(null, 20), '\u2066— / 20\u2069');
  });

  test('ratio keeps numerator before denominator in mixed RTL and LTR text', () {
    final ratio = mathRatio(6, 20);
    for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
      final prefix = direction == TextDirection.rtl ? 'الإنجاز: ' : 'Completion: ';
      for (final value in [prefix + ratio, ratio + ' — ' + prefix]) {
        final start = value.indexOf(ratio) + 1;
        final end = start + '6 / 20'.length;
        final painter = TextPainter(
          text: TextSpan(text: value, style: const TextStyle(fontSize: 18)),
          textDirection: direction,
        )..layout();
        final first = painter.getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: start + 1)).single;
        final last = painter.getBoxesForSelection(TextSelection(baseOffset: end - 1, extentOffset: end)).single;
        expect(first.left, lessThan(last.left));
        painter.dispose();
      }
    }
  });
}
