import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/config/app_routes.dart';
import 'package:mathworld_mobile/screens/auth/student_onboarding_gate.dart';
import 'package:mathworld_mobile/screens/premium/current_grade_report_screen.dart';

void main() {
  testWidgets('canonical and legacy report routes open the same gated screen',
      (tester) async {
    final routes = AppRoutes.getRoutes();
    expect(routes[AppRoutes.premiumReport], isNotNull);
    expect(routes[AppRoutes.premiumAnalytics],
        same(routes[AppRoutes.premiumReport]));

    await tester.pumpWidget(Builder(builder: (context) {
      for (final route in [AppRoutes.premiumReport, AppRoutes.premiumAnalytics]) {
        final page = routes[route]!(context);
        expect(page, isA<StudentOnboardingGate>());
        expect((page as StudentOnboardingGate).child,
            isA<CurrentGradeReportScreen>());
      }
      return const SizedBox.shrink();
    }));
  });
}
