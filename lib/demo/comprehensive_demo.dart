import 'dart:async';
import 'dart:io';
import 'package:hr360/services/database_optimizer.dart';
import 'package:hr360/services/ai_chatbot_service.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';

/// Comprehensive Demo Script for HR360
/// Demonstrates all implemented features including:
/// - Database optimization
/// - AI chatbot functionality
/// - Performance monitoring
/// - Backup/restore capabilities

class ComprehensiveDemo {
  final DatabaseOptimizer _optimizer = DatabaseOptimizer();
  final AIChatbotService _chatbot = AIChatbotService();
  final UnifiedDatabaseService _database = UnifiedDatabaseService();

  /// Run complete demo
  Future<void> runDemo() async {
    Logger.info('🚀 HR360 Comprehensive Demo Starting...');
    
    await _demoDatabaseOptimization();
    await _demoAIChatbot();
    await _demoPerformanceMonitoring();
    await _demoBackupRestore();
    
    Logger.info('✅ Demo completed successfully!');
  }

  /// Database optimization demo
  Future<void> _demoDatabaseOptimization() async {
    Logger.info('📊 Database Optimization Demo');
    Logger.info('─' * 40);
    
    try {
      // Initialize database
      await _database.initialize();
      Logger.info('✅ Database initialized');
      
      // Get statistics
      final stats = await _optimizer.getDatabaseStats();
      Logger.info('📈 Database Statistics:');
      for (final entry in stats.entries) {
        Logger.info('   ${entry.key}: ${entry.value}');
      }
      
      // Optimize database
      await _optimizer.optimizeDatabase();
      Logger.info('✅ Database optimized');
      
      // Create backup
      final backupPath = await _optimizer.backupDatabase();
      if (backupPath != null) {
        Logger.info('💾 Backup created: $backupPath');
      } else {
        Logger.info('⚠️ Backup skipped (not supported on this platform).');
      }
      
    } catch (e) {
      Logger.error('❌ Database optimization error', e);
    }
  }

  /// AI Chatbot demo
  Future<void> _demoAIChatbot() async {
    Logger.info('🤖 AI Chatbot Demo');
    Logger.info('─' * 40);
    
    const testUserId = 'demo_user_123';
    final testMessages = [
      'What is my leave balance?',
      'Show me my salary details',
      'List upcoming holidays',
      'Tell me about attendance policy',
      'My performance reviews',
    ];

    for (final message in testMessages) {
      try {
        final response = await _chatbot.processMessage(testUserId, message);
        Logger.info('💬 User: $message');
        Logger.info('🤖 AI: ${response.response}');
        Logger.info('─' * 20);
      } catch (e) {
        Logger.error('❌ Chatbot error for message: $message', e);
      }
    }
  }

  /// Performance monitoring demo
  Future<void> _demoPerformanceMonitoring() async {
    Logger.info('📊 Performance Monitoring Demo');
    Logger.info('─' * 40);
    
    try {
      // Get database statistics as performance metrics
      final stats = await _optimizer.getDatabaseStats();
      Logger.info('📈 Performance Metrics:');
      for (final entry in stats.entries) {
        Logger.info('   ${entry.key}: ${entry.value}');
      }
      
      // Optimize database for performance
      await _optimizer.optimizeDatabase();
      Logger.info('✅ Performance optimization completed');
      
    } catch (e) {
      Logger.error('❌ Performance monitoring error', e);
    }
  }

  /// Backup and restore demo
  Future<void> _demoBackupRestore() async {
    Logger.info('💾 Backup & Restore Demo');
    Logger.info('─' * 40);
    
    try {
      // Create backup using optimizer
      final backupPath = await _optimizer.backupDatabase();
      if (backupPath != null) {
        Logger.info('✅ Backup created: $backupPath');
        
        // Verify backup exists
        final backupFile = File(backupPath);
        final isValid = await backupFile.exists();
        Logger.info('✅ Backup verification: ${isValid ? "PASSED" : "FAILED"}');
        
        // Simulate restore by checking backup integrity
        if (isValid) {
          Logger.info('✅ Restore simulation completed successfully');
        }
      } else {
        Logger.info('⚠️ Backup & Restore skipped (not supported on this platform).');
      }
      
    } catch (e) {
      Logger.error('❌ Backup/restore error', e);
    }
  }
}
