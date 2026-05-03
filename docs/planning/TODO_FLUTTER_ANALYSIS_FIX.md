# Flutter Analysis Issues Fix Plan

## Issues to Fix

### Error (1)
- **File**: lib/services/adaptive_learning_service.dart:243:49
- **Issue**: The operator '>=' can't be unconditionally invoked because the receiver can be 'null'
- **Fix**: Make the null check more explicit in getLearningAnalytics method

### Info Issues (9)

1. **File**: lib/screens/learning/adaptive_learning_screen.dart:343:28
   - **Issue**: 'withOpacity' is deprecated, use .withValues()
   - **Fix**: Replace withOpacity with withValues in _buildInfoChip

2. **File**: lib/screens/wellness/sentiment_analysis_screen.dart:129:9
   - **Issue**: 'child' argument should be last in widget constructor
   - **Fix**: Move child parameter to last in Card constructor

3. **File**: lib/screens/wellness/sentiment_analysis_screen.dart:467:34, 469:42, 475:42
   - **Issue**: Don't use 'BuildContext's across async gaps with unrelated mounted check
   - **Fix**: Store context reference before async call and check mounted after

4. **File**: lib/services/adaptive_learning_service.dart:274:15
   - **Issue**: Use interpolation to compose strings and values
   - **Fix**: Use proper string interpolation

5. **File**: lib/widgets/learning/learning_module_card.dart:46:28
   - **Issue**: Unnecessary braces in string interpolation
   - **Fix**: Remove unnecessary braces

6. **File**: lib/widgets/learning/learning_path_card.dart:138:41
   - **Issue**: 'withOpacity' is deprecated, use .withValues()
   - **Fix**: Replace withOpacity with withValues

7. **File**: lib/widgets/learning/learning_recommendations_widget.dart:105:22
   - **Issue**: 'withOpacity' is deprecated, use .withValues()
   - **Fix**: Replace withOpacity with withValues

## Implementation Steps

1. Fix the error in adaptive_learning_service.dart
2. Fix all info issues in the listed files
3. Run flutter analyze to verify all issues are resolved
