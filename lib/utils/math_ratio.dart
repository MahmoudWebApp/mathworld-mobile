/// Isolate a mathematical count from surrounding bidi prose without changing
/// the direction of the enclosing Arabic or English layout.
String mathRatio(Object? numerator, Object? denominator) =>
    '\u2066${numerator ?? '—'} / ${denominator ?? '—'}\u2069';
