import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/activity_log.dart';
import '../repositories/log_repository.dart';

final logRepositoryProvider = Provider((ref) => LogRepository());

class LogsNotifier extends AsyncNotifier<List<ActivityLog>> {
  @override
  Future<List<ActivityLog>> build() async {
    return ref.watch(logRepositoryProvider).getLogs();
  }

  Future<void> addLog(ActivityLog log) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await ref.read(logRepositoryProvider).saveLog(log);
      return ref.read(logRepositoryProvider).getLogs();
    });
  }

  Future<void> deleteLog(String id) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await ref.read(logRepositoryProvider).removeLog(id);
      return ref.read(logRepositoryProvider).getLogs();
    });
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => ref.read(logRepositoryProvider).getLogs());
  }
}

final logsProvider = AsyncNotifierProvider<LogsNotifier, List<ActivityLog>>(() {
  return LogsNotifier();
});

// Computed Providers
final todayLogsProvider = Provider<List<ActivityLog>>((ref) {
  final logs = ref.watch(logsProvider).value ?? [];
  final now = DateTime.now();
  return logs.where((log) => 
    log.timestamp.year == now.year && 
    log.timestamp.month == now.month && 
    log.timestamp.day == now.day
  ).toList();
});

final todayTotalCO2Provider = Provider<double>((ref) {
  final todayLogs = ref.watch(todayLogsProvider);
  return todayLogs.fold(0.0, (sum, log) => sum + log.co2);
});

final categoryTotalsProvider = Provider<Map<ActivityType, double>>((ref) {
  final logs = ref.watch(logsProvider).value ?? [];
  final totals = {
    ActivityType.food: 0.0,
    ActivityType.travel: 0.0,
    ActivityType.electricity: 0.0,
  };
  
  for (var log in logs) {
    totals[log.type] = (totals[log.type] ?? 0.0) + log.co2;
  }
  
  return totals;
});

final weeklyTotalCO2Provider = Provider<double>((ref) {
  final logs = ref.watch(logsProvider).value ?? [];
  final now = DateTime.now();
  final lastWeek = now.subtract(const Duration(days: 7));
  return logs
      .where((log) => log.timestamp.isAfter(lastWeek))
      .fold(0.0, (sum, log) => sum + log.co2);
});

final monthlyTotalCO2Provider = Provider<double>((ref) {
  final logs = ref.watch(logsProvider).value ?? [];
  final now = DateTime.now();
  final lastMonth = DateTime(now.year, now.month - 1, now.day);
  return logs
      .where((log) => log.timestamp.isAfter(lastMonth))
      .fold(0.0, (sum, log) => sum + log.co2);
});
