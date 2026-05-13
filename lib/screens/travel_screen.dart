import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/activity_log.dart';
import '../providers/log_provider.dart';
import '../core/constants.dart';

class TravelScreen extends ConsumerStatefulWidget {
  const TravelScreen({super.key});

  @override
  ConsumerState<TravelScreen> createState() => _TravelScreenState();
}

class _TravelScreenState extends ConsumerState<TravelScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedTransport = 'Petrol Car';
  final TextEditingController _distanceController = TextEditingController();

  double? _calculatedCO2;
  bool _isSaved = false;

  final Map<String, IconData> _modeIcons = {
    'Petrol Car': Icons.directions_car_rounded,
    'Bus': Icons.directions_bus_rounded,
    'Cycle': Icons.directions_bike_rounded,
    'Walk': Icons.directions_walk_rounded,
    'Train': Icons.directions_railway_rounded,
    'Flight': Icons.flight_rounded,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _calculateManual() {
    final distance = double.tryParse(_distanceController.text) ?? 0;
    if (distance <= 0) return;

    setState(() {
      final factor = EmissionFactors.travel[_selectedTransport] ?? 0.19;
      _calculatedCO2 = factor * distance;
      _isSaved = false;
    });
  }

  Future<void> _saveToLog() async {
    if (_calculatedCO2 == null) return;

    final log = ActivityLog(
      type: ActivityType.travel,
      timestamp: DateTime.now(),
      co2: _calculatedCO2!,
      distance: double.tryParse(_distanceController.text),
      transportType: _selectedTransport,
    );

    await ref.read(logsProvider.notifier).addLog(log);
    setState(() => _isSaved = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FBFA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const Text('Travel Footprint', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),

            // Icon Grid
            Wrap(
              spacing: 20,
              runSpacing: 20,
              children: _modeIcons.entries.map((e) {
                final isSelected = _selectedTransport == e.key;
                return GestureDetector(
                  onTap: () => setState(() => _selectedTransport = e.key),
                  child: Column(
                    children: [
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF4A80F0) : Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
                        ),
                        child: Icon(e.value, color: isSelected ? Colors.white : const Color(0xFF4A80F0), size: 30),
                      ),
                      const SizedBox(height: 8),
                      Text(e.key.split(' ').last, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 40),

            // Input Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 20)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Travel Mode', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedTransport,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                    items: EmissionFactors.travel.keys.map((String value) {
                      return DropdownMenuItem<String>(value: value, child: Text(value));
                    }).toList(),
                    onChanged: (value) => setState(() => _selectedTransport = value!),
                  ),
                  const SizedBox(height: 20),
                  const Text('Distance Traveled (km)', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _distanceController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Enter distance',
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      suffixIcon: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [Icon(Icons.unfold_more, size: 20)],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _calculateManual,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A80F0),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text(
                  'Calculate CO₂ Emissions',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const SizedBox(height: 24),

            if (_calculatedCO2 != null)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 20)],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Your Travel Emissions',
                      style: TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_calculatedCO2!.toStringAsFixed(2)} kg CO₂',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF4A80F0)),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 150,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 0,
                          centerSpaceRadius: 40,
                          sections: [
                            PieChartSectionData(
                              color: const Color(0xFF4A80F0),
                              value: _calculatedCO2!,
                              title: '',
                              radius: 20,
                            ),
                            PieChartSectionData(
                              color: Colors.grey.shade200,
                              value: (5.0 - _calculatedCO2!).clamp(0.1, 10.0), // 5kg is average
                              title: '',
                              radius: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LegendItem(color: Colors.grey.shade300, label: 'Average'),
                        const SizedBox(width: 16),
                        _LegendItem(color: const Color(0xFF4A80F0), label: 'Your Travel'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '🎉 Below average! Great job!',
                      style: TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.bold),
                    ),
                    if (!_isSaved) ...[
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: _saveToLog,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF4A80F0)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Save to Log'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            const SizedBox(height: 24),

            // Travel Tip
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFE8F0FE), borderRadius: BorderRadius.circular(12)),
              child: const Row(
                children: [
                  Icon(Icons.directions_car, color: Color(0xFF4A80F0)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Travel Tip: Carpooling can cut travel emissions by 30%! Consider sharing rides 🚗',
                      style: TextStyle(color: Color(0xFF4A80F0), fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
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
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
