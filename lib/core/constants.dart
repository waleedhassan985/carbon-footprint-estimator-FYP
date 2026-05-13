class EmissionFactors {
  // Food (kg CO2 per serving)
  static const Map<String, double> food = {
    'Meat (Beef)': 7.5,
    'Meat (Chicken/Pork)': 3.5,
    'Fish': 2.5,
    'Vegetarian': 1.2,
    'Vegan': 0.8,
    'Dairy/Eggs': 2.0,
  };

  // Travel (kg CO2 per km)
  static const Map<String, double> travel = {
    'Petrol Car': 0.19,
    'Diesel Car': 0.17,
    'Electric Car': 0.05,
    'Bus': 0.10,
    'Train': 0.04,
    'Flight': 0.25,
    'Cycle': 0.0,
    'Walk': 0.0,
  };

  // Electricity (kg CO2 per kWh)
  static const double electricity = 0.45;
}
