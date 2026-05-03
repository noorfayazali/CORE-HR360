import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';

class TaxBracket {
  final double minIncome;
  final double maxIncome;
  final double taxRate;
  final double baseTax;

  TaxBracket({
    required this.minIncome,
    required this.maxIncome,
    required this.taxRate,
    required this.baseTax,
  });

  Map<String, dynamic> toJson() => {
        'minIncome': minIncome,
        'maxIncome': maxIncome,
        'taxRate': taxRate,
        'baseTax': baseTax,
      };

  factory TaxBracket.fromJson(Map<String, dynamic> json) => TaxBracket(
        minIncome: (json['minIncome'] as num).toDouble(),
        maxIncome: (json['maxIncome'] as num).toDouble(),
        taxRate: (json['taxRate'] as num).toDouble(),
        baseTax: (json['baseTax'] as num).toDouble(),
      );
}

class TaxCalculationService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  Future<void> initialize() async {
    try {
      await _dbService.ensureReady();
      
      // Create tax brackets table
      await _dbService.db.execute('''
        CREATE TABLE IF NOT EXISTS tax_brackets (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          taxType TEXT NOT NULL,
          minIncome REAL NOT NULL,
          maxIncome REAL NOT NULL,
          taxRate REAL NOT NULL,
          baseTax REAL NOT NULL,
          jurisdiction TEXT,
          effectiveDate TEXT,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          updated_at TEXT DEFAULT CURRENT_TIMESTAMP
        )
      ''');

      // Create default federal tax brackets (US 2023 example)
      await _seedDefaultTaxBrackets();
    } catch (e) {
      Logger.error('Error initializing tax calculation service: $e');
    }
  }

  Future<void> _seedDefaultTaxBrackets() async {
    final existingBrackets = await _dbService.db.query('tax_brackets');
    if (existingBrackets.isEmpty) {
      // Federal Income Tax Brackets 2023 (Single filer)
      final federalBrackets = [
        {'min': 0, 'max': 11000, 'rate': 0.10, 'base': 0},
        {'min': 11000, 'max': 44725, 'rate': 0.12, 'base': 1100},
        {'min': 44725, 'max': 95375, 'rate': 0.22, 'base': 5147},
        {'min': 95375, 'max': 182100, 'rate': 0.24, 'base': 16290},
        {'min': 182100, 'max': 231250, 'rate': 0.32, 'base': 37104},
        {'min': 231250, 'max': 578125, 'rate': 0.35, 'base': 52832},
        {'min': 578125, 'max': double.maxFinite, 'rate': 0.37, 'base': 174238},
      ];

      for (var bracket in federalBrackets) {
        await _dbService.db.insert('tax_brackets', {
          'taxType': 'federal_income',
          'minIncome': bracket['min'],
          'maxIncome': bracket['max'],
          'taxRate': bracket['rate'],
          'baseTax': bracket['base'],
          'jurisdiction': 'US',
          'effectiveDate': '2023-01-01',
        });
      }

      // FICA (Social Security and Medicare)
      await _dbService.db.insert('tax_brackets', {
        'taxType': 'social_security',
        'minIncome': 0,
        'maxIncome': 160200,
        'taxRate': 0.062,
        'baseTax': 0,
        'jurisdiction': 'US',
        'effectiveDate': '2023-01-01',
      });

      await _dbService.db.insert('tax_brackets', {
        'taxType': 'medicare',
        'minIncome': 0,
        'maxIncome': 200000,
        'taxRate': 0.0145,
        'baseTax': 0,
        'jurisdiction': 'US',
        'effectiveDate': '2023-01-01',
      });

      await _dbService.db.insert('tax_brackets', {
        'taxType': 'medicare_additional',
        'minIncome': 200000,
        'maxIncome': double.maxFinite,
        'taxRate': 0.009,
        'baseTax': 0,
        'jurisdiction': 'US',
        'effectiveDate': '2023-01-01',
      });
    }
  }

  Future<List<TaxBracket>> getTaxBrackets(String taxType, String jurisdiction) async {
    final brackets = await _dbService.db.query(
      'tax_brackets',
      where: 'taxType = ? AND jurisdiction = ?',
      whereArgs: [taxType, jurisdiction],
      orderBy: 'minIncome ASC',
    );

    return brackets.map((bracket) => TaxBracket.fromJson(bracket)).toList();
  }

  Future<double> calculateFederalIncomeTax(double taxableIncome) async {
    final brackets = await getTaxBrackets('federal_income', 'US');
    return _calculateProgressiveTax(taxableIncome, brackets);
  }

  Future<double> calculateSocialSecurityTax(double grossIncome) async {
    final brackets = await getTaxBrackets('social_security', 'US');
    return _calculateFlatTax(grossIncome, brackets.first);
  }

  Future<double> calculateMedicareTax(double grossIncome) async {
    final medicareBrackets = await getTaxBrackets('medicare', 'US');
    final additionalMedicareBrackets = await getTaxBrackets('medicare_additional', 'US');
    
    double tax = _calculateFlatTax(grossIncome, medicareBrackets.first);
    
    if (grossIncome > additionalMedicareBrackets.first.minIncome) {
      final additionalTax = (grossIncome - additionalMedicareBrackets.first.minIncome) * 
                           additionalMedicareBrackets.first.taxRate;
      tax += additionalTax;
    }
    
    return tax;
  }

  Future<Map<String, double>> calculateAllTaxes(double grossIncome, int allowances) async {
    final taxableIncome = _calculateTaxableIncome(grossIncome, allowances);
    
    final federalIncomeTax = await calculateFederalIncomeTax(taxableIncome);
    final socialSecurityTax = await calculateSocialSecurityTax(grossIncome);
    final medicareTax = await calculateMedicareTax(grossIncome);

    return {
      'federalIncomeTax': federalIncomeTax,
      'socialSecurityTax': socialSecurityTax,
      'medicareTax': medicareTax,
      'totalTax': federalIncomeTax + socialSecurityTax + medicareTax,
    };
  }

  double _calculateProgressiveTax(double income, List<TaxBracket> brackets) {
    for (var bracket in brackets) {
      if (income <= bracket.maxIncome) {
        final taxableAmount = income - bracket.minIncome;
        return bracket.baseTax + (taxableAmount * bracket.taxRate);
      }
    }
    
    // If income exceeds all brackets, use the last bracket
    final lastBracket = brackets.last;
    final taxableAmount = income - lastBracket.minIncome;
    return lastBracket.baseTax + (taxableAmount * lastBracket.taxRate);
  }

  double _calculateFlatTax(double income, TaxBracket bracket) {
    final cappedIncome = income > bracket.maxIncome ? bracket.maxIncome : income;
    return cappedIncome * bracket.taxRate;
  }

  double _calculateTaxableIncome(double grossIncome, int allowances) {
    // Standard deduction for 2023: $13,850 for single filers
    const standardDeduction = 13850.0;
    // Personal exemption (not applicable after 2017, but keeping for structure)
    const personalExemption = 0.0;
    
    return grossIncome - standardDeduction - (personalExemption * allowances);
  }

  Future<void> addTaxBracket(Map<String, dynamic> bracketData) async {
    await _dbService.db.insert('tax_brackets', bracketData);
  }

  Future<void> updateTaxBracket(int id, Map<String, dynamic> updates) async {
    await _dbService.db.update(
      'tax_brackets',
      {...updates, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteTaxBracket(int id) async {
    await _dbService.db.delete(
      'tax_brackets',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getAllTaxBrackets() async {
    return await _dbService.db.query(
      'tax_brackets',
      orderBy: 'taxType, minIncome ASC',
    );
  }
}
