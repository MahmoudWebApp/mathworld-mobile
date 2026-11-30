import 'dart:async';
import 'package:flutter/material.dart';
import 'app_states.dart';

/// Shows indeterminate progress only while the server prepares a real file.
/// The route is removed by identity, not by popping an unrelated screen.
Future<T> prepareMathSuperFile<T>(
  BuildContext context, {
  required String message,
  required Future<T> Function() prepare,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const AppInlineLoader(size: 24),
            const SizedBox(width: 16),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );
  unawaited(navigator.push(route));
  try {
    return await prepare();
  } finally {
    if (navigator.mounted && route.isActive) {
      navigator.removeRoute(route);
    }
  }
}
