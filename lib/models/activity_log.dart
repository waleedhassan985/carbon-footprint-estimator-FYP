import 'dart:convert';

import 'package:uuid/uuid.dart';

enum ActivityType { food, travel, electricity, smartTracking }

class TrackingPathPoint {
  final double lat;
  final double lng;
  final int t;

  const TrackingPathPoint({
    required this.lat,
    required this.lng,
    required this.t,
  });

  Map<String, dynamic> toMap() {
    return {
      'lat': lat,
      'lng': lng,
      't': t,
    };
  }

  factory TrackingPathPoint.fromMap(Map<String, dynamic> map) {
    return TrackingPathPoint(
      lat: (map['lat'] as num).toDouble(),
      lng: (map['lng'] as num).toDouble(),
      t: map['t'] as int,
    );
  }
}

class ActivityLog {
  final String id;
  final ActivityType type;
  final DateTime timestamp;
  final double co2;

  // Smart tracking session metadata
  final String? sessionId;
  final String? sessionType;
  final String? vehicleType;
  final DateTime? startTime;
  final DateTime? endTime;
  final List<TrackingPathPoint>? path;
  
  // Food specific
  final String? mealType;
  final double? quantity;
  
  // Travel specific
  final double? distance;
  final String? transportType;
  final double? speed;
  
  // Electricity specific
  final double? kwh;
  final double? dailyKwh;

  // Smart Movement Tracking specific
  final int? steps;
  final double? avgSpeed;
  final String? detectedMode;
  final String? confirmedMode;

  ActivityLog({
    String? id,
    required this.type,
    required this.timestamp,
    required this.co2,
    this.sessionId,
    this.sessionType,
    this.vehicleType,
    this.startTime,
    this.endTime,
    this.path,
    this.mealType,
    this.quantity,
    this.distance,
    this.transportType,
    this.speed,
    this.kwh,
    this.dailyKwh,
    this.steps,
    this.avgSpeed,
    this.detectedMode,
    this.confirmedMode,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'timestamp': timestamp.toIso8601String(),
      'co2': co2,
      'session_id': sessionId,
      'session_type': sessionType,
      'vehicle_type': vehicleType,
      'start_time': startTime?.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'meal_type': mealType,
      'quantity': quantity,
      'distance': distance,
      'transport_type': transportType,
      'speed': speed,
      'kwh': kwh,
      'daily_kwh': dailyKwh,
      'steps': steps,
      'avg_speed': avgSpeed,
      'detected_mode': detectedMode,
      'confirmed_mode': confirmedMode,
    };
  }

  factory ActivityLog.fromMap(Map<String, dynamic> map) {
    return ActivityLog(
      id: map['id'],
      type: ActivityType.values.firstWhere((e) => e.name == map['type']),
      timestamp: DateTime.parse(map['timestamp']),
      co2: map['co2'],
        sessionId: map['session_id'],
        sessionType: map['session_type'],
        vehicleType: map['vehicle_type'],
        startTime: map['start_time'] == null ? null : DateTime.parse(map['start_time']),
        endTime: map['end_time'] == null ? null : DateTime.parse(map['end_time']),
        path: map['path_json'] == null
          ? null
          : (jsonDecode(map['path_json'] as String) as List<dynamic>)
            .map((point) => TrackingPathPoint.fromMap(point as Map<String, dynamic>))
            .toList(),
      mealType: map['meal_type'],
      quantity: map['quantity'],
      distance: map['distance'],
      transportType: map['transport_type'],
      speed: map['speed'],
      kwh: map['kwh'],
      dailyKwh: map['daily_kwh'],
      steps: map['steps'],
      avgSpeed: map['avg_speed'],
      detectedMode: map['detected_mode'],
      confirmedMode: map['confirmed_mode'],
    );
  }
}
