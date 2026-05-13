import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/activity_log.dart';
import '../providers/log_provider.dart';
import '../core/constants.dart';

class FoodScreen extends ConsumerStatefulWidget {
  const FoodScreen({super.key});

  @override
  ConsumerState<FoodScreen> createState() => _FoodScreenState();
}

class _FoodScreenState extends ConsumerState<FoodScreen> {
  String? _selectedMeal = EmissionFactors.food.keys.first;
  final TextEditingController _quantityController = TextEditingController(text: '1');
  double? _calculatedCO2;
  bool _isSaved = false;

  void _calculate() {
    if (_selectedMeal == null) return;
    final quantity = double.tryParse(_quantityController.text) ?? 0;
    if (quantity <= 0) return;

    setState(() {
      _calculatedCO2 = EmissionFactors.food[_selectedMeal]! * quantity;
      _isSaved = false;
    });
  }

  Future<void> _saveToLog() async {
    if (_calculatedCO2 == null) return;

    final log = ActivityLog(
      type: ActivityType.food,
      timestamp: DateTime.now(),
      co2: _calculatedCO2!,
      mealType: _selectedMeal,
      quantity: double.tryParse(_quantityController.text),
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
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          children: [
            const Text('Food Footprint', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            
            // Icon
            Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(color: Color(0xFFFFF9E7), shape: BoxShape.circle),
              child: const Icon(Icons.restaurant_rounded, size: 50, color: Color(0xFFFBC02D)),
            ),
            
            const SizedBox(height: 32),
            
            // Input Card
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Meal Type', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedMeal,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                    items: EmissionFactors.food.keys.map((String value) {
                      return DropdownMenuItem<String>(value: value, child: Text(value));
                    }).toList(),
                    onChanged: (value) => setState(() => _selectedMeal = value),
                  ),
                  const SizedBox(height: 20),
                  const Text('Quantity (Servings)', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _quantityController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      prefixIcon: const Icon(Icons.restaurant, size: 20),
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
                onPressed: _calculate,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFBC02D),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Calculate CO₂ Emissions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            
            const SizedBox(height: 24),
            
            if (_calculatedCO2 != null)
              _buildCard(
                child: Column(
                  children: [
                    const Text('Estimated Food Emissions', style: TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    Text(
                      '${_calculatedCO2!.toStringAsFixed(2)} kg CO₂',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFFBC02D)),
                    ),
                    const SizedBox(height: 24),
                    if (!_isSaved)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: _saveToLog,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFFBC02D)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Save to Log'),
                        ),
                      )
                    else
                      const Text('✓ Saved to Log', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 20)],
      ),
      child: child,
    );
  }
}
