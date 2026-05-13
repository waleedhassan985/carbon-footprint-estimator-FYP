import '../core/database_service.dart';
import '../models/activity_log.dart';

class LogRepository {
  final DatabaseService _dbService = DatabaseService.instance;

  Future<List<ActivityLog>> getLogs() => _dbService.getAllLogs();
  
  Future<void> saveLog(ActivityLog log) => _dbService.insertLog(log);
  
  Future<void> removeLog(String id) => _dbService.deleteLog(id);

  Future<List<ActivityLog>> getTodayLogs() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return _dbService.getLogsByDateRange(startOfDay, endOfDay);
  }

  Future<List<ActivityLog>> getWeeklyLogs() {
    final now = DateTime.now();
    final lastWeek = now.subtract(const Duration(days: 7));
    return _dbService.getLogsByDateRange(lastWeek, now);
  }

  Future<List<ActivityLog>> getMonthlyLogs() {
    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1, now.day);
    return _dbService.getLogsByDateRange(lastMonth, now);
  }
}
