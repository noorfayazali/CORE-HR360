import 'package:flutter/material.dart';
import 'package:hr360/services/navigation_service.dart';
import 'package:hr360/routes/app_routes.dart';

class AdvancedFeaturesNavigation {
  static void navigateToAdvancedAnalytics(BuildContext context) {
    NavigationService.instance.navigateTo(AppRoutes.advancedAnalytics);
  }

  static void navigateToWellnessProgram(BuildContext context) {
    NavigationService.instance.navigateTo(AppRoutes.wellnessPrograms);
  }

  static void navigateToAIChatbot(BuildContext context) {
    NavigationService.instance.navigateTo(AppRoutes.aiChatbot);
  }
}
