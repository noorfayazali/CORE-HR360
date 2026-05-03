
import 'package:hr360/models/strategy_alignment.dart';
import 'package:hr360/services/unified_database_service.dart';


class StrategyAlignmentService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  Future<void> submitSurvey(StrategySurvey survey) async {
    final db = await _dbService.database;
    await db.insert('strategy_surveys', survey.toJson());
  }

  /// Aggregates survey results to calculate the 7-S Scorecard.
  /// Returns a Map with average scores for each of the 7 S's.
  Future<Map<String, double>> get7SScorecard() async {
    final db = await _dbService.database;
    final surveys = await db.query('strategy_surveys'); // Filter by Quarter if needed
    
    if (surveys.isEmpty) {
      return {
        'Strategy': 0, 'Structure': 0, 'Systems': 0,
        'Style': 0, 'Staff': 0, 'Skills': 0, 'Shared Values': 0
      };
    }

    double strategy = 0, structure = 0, systems = 0, style = 0, staff = 0, skills = 0, shared = 0;
    
    for (var s in surveys) {
      strategy += (s['strategyScore'] as int);
      structure += (s['structureScore'] as int);
      systems += (s['systemsScore'] as int);
      style += (s['styleScore'] as int);
      staff += (s['staffScore'] as int);
      skills += (s['skillsScore'] as int);
      shared += (s['sharedValuesScore'] as int);
    }

    final count = surveys.length;
    return {
      'Strategy': strategy / count,
      'Structure': structure / count,
      'Systems': systems / count,
      'Style': style / count,
      'Staff': staff / count,
      'Skills': skills / count,
      'Shared Values': shared / count,
    };
  }
}
