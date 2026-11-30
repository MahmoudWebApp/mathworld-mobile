import 'package:flutter/material.dart';

/// Mathematical Atlas surface primitives, mirrored with text direction.
abstract final class AtlasGeometryTokens {
  static const surfaceRadius = BorderRadiusDirectional.only(
    topStart: Radius.circular(6), topEnd: Radius.circular(16),
    bottomStart: Radius.circular(16), bottomEnd: Radius.circular(6),
  );
  static const actionRadius = BorderRadiusDirectional.only(
    topStart: Radius.circular(6), topEnd: Radius.circular(12),
    bottomStart: Radius.circular(12), bottomEnd: Radius.circular(6),
  );
  static const pressDuration = Duration(milliseconds: 100);
}
