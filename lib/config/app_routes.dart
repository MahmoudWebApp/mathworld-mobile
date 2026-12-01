import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';
import '../screens/auth/student_onboarding_gate.dart';
import '../screens/auth/register_screen.dart';
import '../screens/dashboard/error_notebook_screen.dart';
import '../screens/dashboard/solved_screen.dart';
import '../screens/dashboard/leaderboard_screen.dart';
import '../screens/main/main_shell.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/problems/problem_details_screen.dart';
import '../screens/problems/problems_list_screen.dart';
import '../screens/settings/privacy_screen.dart';
import '../screens/settings/premium_gift_redeem_screen.dart';
import '../screens/premium/premium_benefits_screen.dart';
import '../screens/premium/current_grade_report_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/stages/stage_categories_screen.dart';
import '../screens/stages/learning_stage_screen.dart';

/// Central route names and route builders for the application.
class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String solved = '/solved';
  static const String errorNotebook = '/error-notebook';
  static const String stageCategories = '/stage-categories';
  static const String learningStage = '/learning-stage';
  static const String leaderboard = '/leaderboard';
  static const String problems = '/problems';
  static const String problemDetails = '/problem-details';
  static const String privacy = '/privacy';
  static const String notifications = '/notifications';
  static const String premiumAnalytics = '/premium-analytics';
  static const String premiumBenefits = '/premium-benefits';
  static const String premiumReport = '/premium-report';
  static const String premiumGiftRedeem = '/premium-gift-redeem';
  static const String premiumCheckout = '/premium-checkout';

  static Map<String, WidgetBuilder> getRoutes() {
    Widget currentGradeReport(BuildContext _) =>
        StudentOnboardingGate(child: const CurrentGradeReportScreen());
    return {
      splash: (_) => const SplashScreen(),
      login: (_) => const LoginScreen(),
      register: (_) => const RegisterScreen(),
      home: (_) => StudentOnboardingGate(child: const MainShell()),
      solved: (_) => StudentOnboardingGate(child: const SolvedScreen()),
      errorNotebook: (_) => StudentOnboardingGate(child: const ErrorNotebookScreen()),
      stageCategories: (_) => StudentOnboardingGate(child: const StageCategoriesScreen()),
      learningStage: (_) => StudentOnboardingGate(child: const LearningStageScreen()),
      leaderboard: (_) => StudentOnboardingGate(child: const LeaderboardScreen()),
      problems: (_) => StudentOnboardingGate(child: const ProblemsListScreen()),
      problemDetails: (_) => StudentOnboardingGate(child: const ProblemDetailsScreen()),
      privacy: (_) => const PrivacyScreen(),
      notifications: (_) => StudentOnboardingGate(child: const NotificationsScreen()),
      // Keep old deep links, but never open the obsolete personal report.
      premiumAnalytics: currentGradeReport,
      premiumBenefits: (_) => StudentOnboardingGate(child: const PremiumBenefitsScreen()),
      premiumReport: currentGradeReport,
      premiumGiftRedeem: (_) => StudentOnboardingGate(child: const PremiumGiftRedeemScreen()),
      // Preserve old deep links but never expose unavailable checkout pricing.
      premiumCheckout: (_) => StudentOnboardingGate(child: const PremiumBenefitsScreen()),
    };
  }
}
