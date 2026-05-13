import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/log_provider.dart';
import '../models/activity_log.dart';

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todayTotal = ref.watch(todayTotalCO2Provider);
    final weeklyTotal = ref.watch(weeklyTotalCO2Provider);
    final monthlyTotal = ref.watch(monthlyTotalCO2Provider);
    final categoryTotals = ref.watch(categoryTotalsProvider);
    final logsAsync = ref.watch(logsProvider);

    final avgDailyLastWeek = weeklyTotal / 7;
    final isIncreasing = todayTotal > avgDailyLastWeek && avgDailyLastWeek > 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FBFA),
      body: SafeArea(
        child: logsAsync.when(
          data: (logs) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40),
                const Text('Detailed Insights', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),

                // Summary Cards
                Row(
                  children: [
                    _buildMiniSummary('Today', todayTotal, const Color(0xFF2E7D32)),
                    const SizedBox(width: 12),
                    _buildMiniSummary('7 Days', weeklyTotal, const Color(0xFF4A80F0)),
                    const SizedBox(width: 12),
                    _buildMiniSummary('30 Days', monthlyTotal, const Color(0xFF9C27B0)),
                  ],
                ),

                const SizedBox(height: 32),

                // Category Visualization
                const Text('Impact Breakdown', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                _buildChartCard(
                  child: Column(
                    children: [
                      SizedBox(
                        height: 200,
                        child: PieChart(
                          PieChartData(
                            sectionsSpace: 4,
                            centerSpaceRadius: 50,
                            sections: [
                              PieChartSectionData(
                                color: const Color(0xFFFBC02D),
                                value: categoryTotals[ActivityType.food] ?? 0.1,
                                title: '',
                                radius: 25,
                              ),
                              PieChartSectionData(
                                color: const Color(0xFF4A80F0),
                                value: categoryTotals[ActivityType.travel] ?? 0.1,
                                title: '',
                                radius: 25,
                              ),
                              PieChartSectionData(
                                color: const Color(0xFF1DB954),
                                value: categoryTotals[ActivityType.electricity] ?? 0.1,
                                title: '',
                                radius: 25,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _LegendItem(color: Color(0xFFFBC02D), label: 'Food'),
                          _LegendItem(color: Color(0xFF4A80F0), label: 'Travel'),
                          _LegendItem(color: Color(0xFF1DB954), label: 'Electricity'),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Trend Section
                const Text('Performance Trend', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                _buildChartCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            isIncreasing ? Icons.trending_up : Icons.trending_down,
                            color: isIncreasing ? Colors.red : Colors.green,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isIncreasing ? 'Increasing emissions' : 'Decreasing emissions',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isIncreasing ? Colors.red : Colors.green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Daily average comparison (current day vs last 7 days)',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Recent Logs
                const Text('Recent Activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                if (logs.isEmpty)
                  const Center(child: Text('No activity yet.'))
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: logs.length > 5 ? 5 : logs.length,
                    itemBuilder: (context, index) {
                      final log = logs[index];
                      return _buildLogTile(log, ref);
                    },
                  ),
                const SizedBox(height: 40),
              ],
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }

  Widget _buildMiniSummary(String label, double value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.1)),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              '${value.toStringAsFixed(1)}kg',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 20)],
      ),
      child: child,
    );
  }

  Widget _buildLogTile(ActivityLog log, WidgetRef ref) {
    final dateStr = DateFormat('MMM dd, HH:mm').format(log.timestamp);
    IconData icon;
    Color color;
    switch (log.type) {
      case ActivityType.food:
        icon = Icons.restaurant;
        color = const Color(0xFFFBC02D);
        break;
      case ActivityType.travel:
        icon = Icons.directions_car;
        color = const Color(0xFF4A80F0);
        break;
      case ActivityType.electricity:
        icon = Icons.bolt;
        color = const Color(0xFF1DB954);
        break;
      case ActivityType.smartTracking:
        icon = Icons.auto_awesome;
        color = Colors.blue;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {}, // Handled by dismissible if needed, but InkWell gives feedback
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 20),
            ),
            title: Text(log.type.name.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: Text(dateStr, style: const TextStyle(fontSize: 12)),
            trailing: Text(
              '+${log.co2.toStringAsFixed(1)} kg',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    );
  }
}
