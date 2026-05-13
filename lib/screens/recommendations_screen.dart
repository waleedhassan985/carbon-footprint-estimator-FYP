import 'package:flutter/material.dart';

class RecommendationsScreen extends StatelessWidget {
  const RecommendationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FBFA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recommendations',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Personalized Tips',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey),
            ),
            const SizedBox(height: 8),
            Text(
              'Simple changes to reduce your carbon footprint.',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 32),
            _RecommendationCard(
              title: 'Reduce Travel Emissions',
              description: 'Try carpooling or using public transport once a week. It can reduce your travel footprint by up to 30%.',
              icon: Icons.directions_bus,
              color: Colors.blue,
              potentialSavings: '1.2 kg CO2 / week',
            ),
            const SizedBox(height: 16),
            _RecommendationCard(
              title: 'Switch to LED Bulbs',
              description: 'Replace traditional incandescent bulbs with LEDs. They use 75% less energy and last 25 times longer.',
              icon: Icons.lightbulb,
              color: Colors.amber,
              potentialSavings: '0.5 kg CO2 / day',
            ),
            const SizedBox(height: 16),
            _RecommendationCard(
              title: 'Eat Less Meat',
              description: 'Choosing plant-based meals just two days a week can significantly lower your environmental impact.',
              icon: Icons.restaurant,
              color: Colors.green,
              potentialSavings: '5.0 kg CO2 / week',
            ),
            const SizedBox(height: 16),
            _RecommendationCard(
              title: 'Cold Water Laundry',
              description: 'Wash your clothes in cold water. Heating water accounts for 90% of the energy used by a washing machine.',
              icon: Icons.wash,
              color: Colors.cyan,
              potentialSavings: '0.3 kg CO2 / load',
            ),
          ],
        ),
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final String potentialSavings;

  const _RecommendationCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.potentialSavings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: TextStyle(color: Colors.grey.shade700, height: 1.5),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.trending_down, color: Colors.green, size: 16),
                const SizedBox(width: 8),
                Text(
                  'Potential Saving: $potentialSavings',
                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
