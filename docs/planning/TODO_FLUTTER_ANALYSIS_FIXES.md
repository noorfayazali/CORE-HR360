# Flutter Analysis Fixes

## Issues to Fix
1. [ ] Replace deprecated `withOpacity` with `withValues(alpha:)` in adaptive_learning_screen.dart:343
2. [ ] Replace deprecated `withOpacity` with `withValues(alpha:)` in learning_path_card.dart:138
3. [ ] Replace deprecated `withOpacity` with `withValues(alpha:)` in learning_recommendations_widget.dart:105
4. [ ] Replace deprecated `withOpacity` with `withValues(alpha:)` in sentiment_analysis_screen.dart (multiple locations)
5. [ ] Fix widget constructor argument order in sentiment_analysis_screen.dart:129
6. [ ] Fix BuildContext usage across async gaps in sentiment_analysis_screen.dart:467,469,475
7. [ ] Fix nullable operator issue in adaptive_learning_service.dart:243
8. [ ] Review string interpolation in adaptive_learning_service.dart:274
9. [ ] Review unnecessary braces in learning_module_card.dart:46

## Files to Edit
- lib/screens/learning/adaptive_learning_screen.dart
- lib/screens/wellness/sentiment_analysis_screen.dart
- lib/services/adaptive_learning_service.dart
- lib/widgets/learning/learning_path_card.dart
- lib/widgets/learning/learning_recommendations_widget.dart
- lib/widgets/learning/learning_module_card.dart
