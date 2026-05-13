import 'dart:async';
import 'dart:collection';
import 'dart:developer' as dev;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart' hide ActivityType;
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../models/activity_log.dart';
import '../repositories/log_repository.dart';

enum TrackingStatus { stopped, active }

enum TrackingSessionType { walking, vehicle }

class TrackingConfig {
  static const double walkingMaxSpeed = 6.0;
  static const double vehicleMinSpeed = 8.0;
  static const int stepNoiseThreshold = 5;
  static const Duration stepGracePeriod = Duration(seconds: 8);
  static const int minSamplesForDecision = 3;
  static const Duration modeSwitchDelay = Duration(seconds: 6);
  static const Duration walkingSessionTimeout = Duration(seconds: 60);
  static const Duration vehicleStopGracePeriod = Duration(seconds: 90);
  static const double minPointDistanceMeters = 3.0;
}

class TrackingState {
  final TrackingStatus status;
  final int steps;
  final double distance;
  final double speed;
  final String detectedMode;
  final String confidence;
  final DateTime? lastUpdated;
  final ActivityLog? pendingVehicleSession;

  const TrackingState({
    this.status = TrackingStatus.stopped,
    this.steps = 0,
    this.distance = 0.0,
    this.speed = 0.0,
    this.detectedMode = 'Walking',
    this.confidence = 'Low',
    this.lastUpdated,
    this.pendingVehicleSession,
  });

  TrackingState copyWith({
    TrackingStatus? status,
    int? steps,
    double? distance,
    double? speed,
    String? detectedMode,
    String? confidence,
    DateTime? lastUpdated,
    ActivityLog? pendingVehicleSession,
    bool clearPendingVehicleSession = false,
  }) {
    return TrackingState(
      status: status ?? this.status,
      steps: steps ?? this.steps,
      distance: distance ?? this.distance,
      speed: speed ?? this.speed,
      detectedMode: detectedMode ?? this.detectedMode,
      confidence: confidence ?? this.confidence,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      pendingVehicleSession: clearPendingVehicleSession
          ? null
          : pendingVehicleSession ?? this.pendingVehicleSession,
    );
  }
}

class _TrackingSample {
  final int steps;
  final double speed;
  final DateTime timestamp;

  const _TrackingSample({
    required this.steps,
    required this.speed,
    required this.timestamp,
  });
}

class _TrackingPathPoint {
  final double lat;
  final double lng;
  final int t;

  const _TrackingPathPoint({
    required this.lat,
    required this.lng,
    required this.t,
  });

  TrackingPathPoint toPublicPoint() {
    return TrackingPathPoint(lat: lat, lng: lng, t: t);
  }
}

class _ActiveSession {
  final String sessionId;
  final TrackingSessionType type;
  final DateTime startTime;
  final int startDeviceSteps;
  final double startDistanceKm;
  double distanceKm = 0;
  int sessionSteps = 0;
  final List<double> speedSamples = [];
  final List<_TrackingPathPoint> pathPoints = [];
  _TrackingPathPoint? lastSavedPoint;
  DateTime lastMovementTimestamp;

  _ActiveSession({
    required this.sessionId,
    required this.type,
    required this.startTime,
    required this.startDeviceSteps,
    required this.startDistanceKm,
    required this.lastMovementTimestamp,
  });

  double get avgSpeed {
    if (speedSamples.isEmpty) {
      return 0;
    }

    return speedSamples.fold<double>(0, (sum, value) => sum + value) /
        speedSamples.length;
  }

  List<TrackingPathPoint> get publicPathPoints =>
      pathPoints.map((point) => point.toPublicPoint()).toList(growable: false);
}

class TrackingNotifier extends Notifier<TrackingState> {
  final LogRepository _logRepository = LogRepository();

  StreamSubscription<Position>? _positionSubscription;
  StreamSubscription<StepCount>? _stepSubscription;
  Timer? _trackingTimer;

  final _stepController = StreamController<int>.broadcast();
  final _speedController = StreamController<double>.broadcast();
  final _distanceController = StreamController<double>.broadcast();
  final _modeController = StreamController<String>.broadcast();

  final ListQueue<_TrackingSample> _samples = ListQueue<_TrackingSample>();

  Position? _lastPosition;
  _ActiveSession? _activeSession;
  int? _initialStepCount;
  int _previousDeviceSteps = 0;
  bool _isStarting = false;
  DateTime? _lastStepTime;
  DateTime? _vehicleCandidateStart;
  DateTime? _lastMovementTime;
  DateTime? _vehicleLowSpeedStart;
  String _currentMode = 'Walking';

  static const int _bufferSize = 5;
  static const int _windowSize = 3;
  static const Duration _inactivityCheckInterval = Duration(seconds: 5);

  @override
  TrackingState build() {
    ref.onDispose(() {
      unawaited(_dispose());
    });
    return const TrackingState();
  }

  Stream<int> get stepStream => _stepController.stream;
  Stream<double> get speedStream => _speedController.stream;
  Stream<double> get distanceStream => _distanceController.stream;
  Stream<String> get modeStream => _modeController.stream;

  Future<void> _dispose() async {
    await _cancelTrackingSubscriptions();
    await _stepController.close();
    await _speedController.close();
    await _distanceController.close();
    await _modeController.close();
  }

  void _resetRuntimeState() {
    _samples.clear();
    _lastPosition = null;
    _lastStepTime = null;
    _vehicleCandidateStart = null;
    _lastMovementTime = null;
    _vehicleLowSpeedStart = null;
    _currentMode = 'Walking';
    _activeSession = null;
    _initialStepCount = null;
    _previousDeviceSteps = 0;
  }

  Future<bool> _requestPermissions() async {
    final locationStatus = await Geolocator.checkPermission();
    final resolvedLocationStatus = locationStatus == LocationPermission.denied
        ? await Geolocator.requestPermission()
        : locationStatus;

    if (resolvedLocationStatus == LocationPermission.denied ||
        resolvedLocationStatus == LocationPermission.deniedForever) {
      return false;
    }

    final activityStatus = await Permission.activityRecognition.request();
    return activityStatus.isGranted;
  }

  Future<int?> _readInitialStepCount() async {
    try {
      final stepEvent = await Pedometer.stepCountStream.first.timeout(
        const Duration(seconds: 4),
      );
      return stepEvent.steps;
    } catch (error) {
      debugPrint('Unable to read initial step count: $error');
      return null;
    }
  }

  Future<bool> ensureTracking() async {
    if (state.status == TrackingStatus.active || _isStarting) {
      return true;
    }

    _isStarting = true;

    final permissionsGranted = await _requestPermissions();
    if (!permissionsGranted) {
      _isStarting = false;
      return false;
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _isStarting = false;
      return false;
    }

    await _cancelTrackingSubscriptions();
    _resetRuntimeState();

    final initialStepCount = await _readInitialStepCount();
    _initialStepCount = initialStepCount;
    _previousDeviceSteps = initialStepCount ?? 0;
    _lastStepTime = DateTime.now();
    _lastMovementTime = DateTime.now();

    state = state.copyWith(
      status: TrackingStatus.active,
      steps: initialStepCount ?? 0,
      distance: 0,
      speed: 0,
      detectedMode: _currentMode,
      confidence: 'Low',
      lastUpdated: DateTime.now(),
    );
    _publishStreams();
    _startInactivityTimer();
    dev.log('tracking: service started');

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 5),
        ),
      );
      _updateLocation(position);
    } catch (error) {
      debugPrint('Initial location lookup failed: $error');
    }

    _positionSubscription =
        Geolocator.getPositionStream(
          locationSettings: AndroidSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: 0,
            intervalDuration: const Duration(seconds: 2),
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationText: 'Tracking movement for carbon footprint...',
              notificationTitle: 'Smart Tracking Active',
              enableWakeLock: true,
            ),
          ),
        ).listen(
          _updateLocation,
          onError: (error) => debugPrint('Location stream error: $error'),
        );

    _stepSubscription = Pedometer.stepCountStream.listen(
      (event) => _updateSteps(event.steps),
      onError: (error) => debugPrint('Pedometer stream error: $error'),
    );

    _isStarting = false;
    return true;
  }

  Future<bool> startTracking() async {
    return ensureTracking();
  }

  Future<void> stopTracking() async {
    await _finalizeCurrentSession(saveWalking: true, queueVehicle: true);
    await _cancelTrackingSubscriptions();
    state = state.copyWith(
      status: TrackingStatus.stopped,
      lastUpdated: DateTime.now(),
    );
  }

  Future<void> _cancelTrackingSubscriptions() async {
    _trackingTimer?.cancel();
    await _positionSubscription?.cancel();
    await _stepSubscription?.cancel();
    _trackingTimer = null;
    _positionSubscription = null;
    _stepSubscription = null;
  }

  void _startInactivityTimer() {
    _trackingTimer?.cancel();
    _trackingTimer = Timer.periodic(_inactivityCheckInterval, (_) {
      _checkWalkingInactivity();
    });
  }

  void _checkWalkingInactivity() {
    if (_activeSession == null) {
      return;
    }

    final now = DateTime.now();
    if (_activeSession!.type == TrackingSessionType.walking) {
      final lastStepTime =
          _lastStepTime ?? _activeSession!.lastMovementTimestamp;
      if (now.difference(lastStepTime) >=
          TrackingConfig.walkingSessionTimeout) {
        dev.log('tracking: walking session ended after inactivity');
        unawaited(
          _finalizeCurrentSession(saveWalking: true, queueVehicle: true),
        );
      }
      return;
    }

    final lastMovement =
        _lastMovementTime ?? _activeSession!.lastMovementTimestamp;
    if (now.difference(lastMovement) >= TrackingConfig.vehicleStopGracePeriod) {
      dev.log('tracking: vehicle session ended after inactivity');
      unawaited(
        _finalizeCurrentSession(saveWalking: false, queueVehicle: true),
      );
    }
  }

  void _updateLocation(Position position) {
    if (state.status != TrackingStatus.active) {
      return;
    }

    final now = DateTime.now();
    var updatedDistance = state.distance;
    if (_lastPosition != null) {
      final deltaKm =
          Geolocator.distanceBetween(
            _lastPosition!.latitude,
            _lastPosition!.longitude,
            position.latitude,
            position.longitude,
          ) /
          1000;

      if (deltaKm > 0) {
        updatedDistance += deltaKm;
      }
    }

    _lastPosition = position;
    final updatedSpeed = math.max(position.speed, 0) * 3.6;

    state = state.copyWith(
      distance: updatedDistance,
      speed: updatedSpeed,
      lastUpdated: now,
    );

    _recordSample(
      stepCount: state.steps,
      speedKmH: updatedSpeed,
      now: now,
      stepDelta: 0,
      position: position,
    );
  }

  void _updateSteps(int totalSteps) {
    if (state.status != TrackingStatus.active) {
      return;
    }

    final now = DateTime.now();
    final stepDelta = totalSteps - _previousDeviceSteps;
    _previousDeviceSteps = totalSteps;

    _initialStepCount ??= totalSteps;

    state = state.copyWith(steps: totalSteps, lastUpdated: now);

    _recordSample(
      stepCount: totalSteps,
      speedKmH: state.speed,
      now: now,
      stepDelta: stepDelta,
      position: _lastPosition,
    );
  }

  void _recordSample({
    required int stepCount,
    required double speedKmH,
    required DateTime now,
    required int stepDelta,
    Position? position,
  }) {
    final baseline = _initialStepCount ?? stepCount;
    final sessionSteps = math.max(stepCount - baseline, 0);

    _samples.add(
      _TrackingSample(steps: sessionSteps, speed: speedKmH, timestamp: now),
    );

    if (_samples.length > _bufferSize) {
      _samples.removeFirst();
    }

    final detectedMode = _classifyActivityFromWindow(
      now: now,
      stepDelta: stepDelta,
    );
    state = state.copyWith(
      detectedMode: detectedMode,
      confidence: _confidenceForBuffer(),
      lastUpdated: now,
    );

    _updateSessionState(
      detectedMode: detectedMode,
      stepDelta: stepDelta,
      position: position,
      now: now,
      speedKmH: speedKmH,
      sessionSteps: sessionSteps,
    );

    _publishStreams();
  }

  String _classifyActivityFromWindow({
    required DateTime now,
    required int stepDelta,
  }) {
    if (_samples.length < _windowSize) {
      _vehicleCandidateStart = null;
      return _currentMode;
    }

    final window = _samples
        .toList(growable: false)
        .sublist(_samples.length - _windowSize);

    final firstSteps = window.first.steps;
    final lastSteps = window.last.steps;
    final stepsDelta = math.max(lastSteps - firstSteps, 0);
    final avgSpeed =
        window.fold<double>(0.0, (sum, item) => sum + item.speed) /
        window.length;

    final meaningfulStepIncrease =
        stepDelta >= TrackingConfig.stepNoiseThreshold ||
        stepsDelta >= TrackingConfig.stepNoiseThreshold;

    if (meaningfulStepIncrease) {
      _currentMode = 'Walking';
      _vehicleCandidateStart = null;
      _vehicleLowSpeedStart = null;
      _lastStepTime = now;
      _lastMovementTime = now;
      return _currentMode;
    }

    final possibleVehicle =
        avgSpeed >= TrackingConfig.vehicleMinSpeed &&
        stepsDelta < TrackingConfig.stepNoiseThreshold;

    if (possibleVehicle) {
      _vehicleCandidateStart ??= now;
      if (now.difference(_vehicleCandidateStart!) >=
          TrackingConfig.modeSwitchDelay) {
        _currentMode = 'Vehicle';
        _vehicleLowSpeedStart = null;
        _lastMovementTime = now;
      }
    } else {
      _vehicleCandidateStart = null;
    }

    if (_currentMode == 'Vehicle') {
      if (avgSpeed < TrackingConfig.walkingMaxSpeed) {
        _vehicleLowSpeedStart ??= now;
        if (now.difference(_vehicleLowSpeedStart!) >=
            TrackingConfig.stepGracePeriod) {
          _currentMode = 'Walking';
          _vehicleCandidateStart = null;
          _vehicleLowSpeedStart = null;
        }
      } else {
        _vehicleLowSpeedStart = null;
        _lastMovementTime = now;
      }
    }

    return _currentMode;
  }

  String _confidenceForBuffer() {
    if (_samples.length >= _bufferSize) {
      return 'High';
    }
    if (_samples.length >= TrackingConfig.minSamplesForDecision) {
      return 'Medium';
    }
    return 'Low';
  }

  void _updateSessionState({
    required String detectedMode,
    required int stepDelta,
    required Position? position,
    required DateTime now,
    required double speedKmH,
    required int sessionSteps,
  }) {
    if (state.pendingVehicleSession != null && _activeSession == null) {
      return;
    }

    if (_activeSession == null) {
      if (detectedMode == 'Vehicle') {
        _startSession(TrackingSessionType.vehicle, now, position);
      } else if (stepDelta > 0) {
        _startSession(TrackingSessionType.walking, now, position);
      }
      return;
    }

    final session = _activeSession!;
    session.sessionSteps = sessionSteps;
    session.distanceKm = math.max(state.distance - session.startDistanceKm, 0);
    session.speedSamples.add(speedKmH);

    if (stepDelta > 0) {
      session.lastMovementTimestamp = now;
    }

    if (position != null) {
      _maybeStorePathPoint(position, now);
    }

    if (session.type == TrackingSessionType.walking) {
      if (detectedMode == 'Vehicle') {
        unawaited(
          _finalizeCurrentSession(saveWalking: true, queueVehicle: true),
        );
        _startSession(TrackingSessionType.vehicle, now, position);
      }
      return;
    }

    if (detectedMode == 'Walking') {
      unawaited(_finalizeCurrentSession(saveWalking: true, queueVehicle: true));
      if (stepDelta > 0) {
        _startSession(TrackingSessionType.walking, now, position);
      }
    }
  }

  void _startSession(
    TrackingSessionType type,
    DateTime now,
    Position? position,
  ) {
    if (state.pendingVehicleSession != null) {
      return;
    }

    _activeSession = _ActiveSession(
      sessionId: const Uuid().v4(),
      type: type,
      startTime: now,
      startDeviceSteps: _previousDeviceSteps,
      startDistanceKm: state.distance,
      lastMovementTimestamp: now,
    );

    _activeSession!.speedSamples.add(state.speed);
    dev.log('tracking: ${type.name} session started');

    if (position != null) {
      _maybeStorePathPoint(position, now, force: true);
    }
  }

  void _maybeStorePathPoint(
    Position position,
    DateTime now, {
    bool force = false,
  }) {
    if (_activeSession == null) {
      return;
    }

    final point = _TrackingPathPoint(
      lat: position.latitude,
      lng: position.longitude,
      t: now.millisecondsSinceEpoch ~/ 1000,
    );

    if (!force && _activeSession!.lastSavedPoint != null) {
      final distanceMeters = Geolocator.distanceBetween(
        _activeSession!.lastSavedPoint!.lat,
        _activeSession!.lastSavedPoint!.lng,
        point.lat,
        point.lng,
      );

      if (distanceMeters < TrackingConfig.minPointDistanceMeters) {
        return;
      }
    }

    _activeSession!.pathPoints.add(point);
    _activeSession!.lastSavedPoint = point;
  }

  Future<void> _finalizeCurrentSession({
    required bool saveWalking,
    required bool queueVehicle,
  }) async {
    final session = _activeSession;
    if (session == null) {
      return;
    }

    final endTime = DateTime.now();
    final path = session.publicPathPoints;
    final avgSpeed = session.avgSpeed;
    final steps = math.max(session.sessionSteps, 0);
    final distanceKm = math.max(session.distanceKm, 0).toDouble();

    if (session.type == TrackingSessionType.walking && saveWalking) {
      final log = ActivityLog(
        id: session.sessionId,
        type: ActivityType.smartTracking,
        timestamp: endTime,
        co2: 0,
        sessionId: session.sessionId,
        sessionType: 'walking',
        startTime: session.startTime,
        endTime: endTime,
        path: path,
        steps: steps,
        distance: distanceKm,
        avgSpeed: avgSpeed,
        detectedMode: 'walking',
        confirmedMode: 'walking',
      );

      dev.log('tracking: walking session saved (${path.length} points)');
      await _logRepository.saveLog(log);
      _activeSession = null;
      return;
    }

    if (session.type == TrackingSessionType.vehicle && queueVehicle) {
      final pending = ActivityLog(
        id: session.sessionId,
        type: ActivityType.smartTracking,
        timestamp: endTime,
        co2: 0,
        sessionId: session.sessionId,
        sessionType: 'vehicle',
        startTime: session.startTime,
        endTime: endTime,
        path: path,
        steps: steps,
        distance: distanceKm,
        avgSpeed: avgSpeed,
        detectedMode: 'vehicle',
        confirmedMode: null,
      );

      state = state.copyWith(
        pendingVehicleSession: pending,
        lastUpdated: endTime,
      );
      dev.log('tracking: vehicle session awaiting vehicle type');
      _activeSession = null;
    }
  }

  Future<bool> confirmVehicleSession(String vehicleType) async {
    final pendingSession = state.pendingVehicleSession;
    if (pendingSession == null) {
      return false;
    }

    final factor = _vehicleEmissionFactor(vehicleType);
    final co2 = (pendingSession.distance ?? 0) * factor;

    final confirmedLog = ActivityLog(
      id: pendingSession.id,
      type: pendingSession.type,
      timestamp: pendingSession.timestamp,
      co2: co2,
      sessionId: pendingSession.sessionId,
      sessionType: pendingSession.sessionType,
      vehicleType: vehicleType.toLowerCase(),
      startTime: pendingSession.startTime,
      endTime: pendingSession.endTime,
      path: pendingSession.path,
      steps: pendingSession.steps,
      distance: pendingSession.distance?.toDouble(),
      avgSpeed: pendingSession.avgSpeed,
      detectedMode: 'vehicle',
      confirmedMode: vehicleType.toLowerCase(),
    );

    await _logRepository.saveLog(confirmedLog);
    state = state.copyWith(
      clearPendingVehicleSession: true,
      lastUpdated: DateTime.now(),
    );
    dev.log('tracking: vehicle session saved as $vehicleType');
    return true;
  }

  double _vehicleEmissionFactor(String vehicleType) {
    switch (vehicleType.toLowerCase()) {
      case 'car':
        return const MapEntry('Petrol Car', 0.19).value;
      case 'bike':
        return 0.0;
      case 'bus':
        return const MapEntry('Bus', 0.10).value;
      case 'train':
        return const MapEntry('Train', 0.04).value;
      default:
        return const MapEntry('Petrol Car', 0.19).value;
    }
  }

  void _publishStreams() {
    _stepController.add(state.steps);
    _speedController.add(state.speed);
    _distanceController.add(state.distance);
    _modeController.add(state.detectedMode);
  }
}

final trackingStateProvider = NotifierProvider<TrackingNotifier, TrackingState>(
  TrackingNotifier.new,
);

final trackingServiceProvider = Provider<TrackingNotifier>((ref) {
  return ref.read(trackingStateProvider.notifier);
});

final trackingProvider = trackingStateProvider;

final stepStreamProvider = StreamProvider<int>((ref) {
  return ref.watch(trackingServiceProvider).stepStream;
});

final speedStreamProvider = StreamProvider<double>((ref) {
  return ref.watch(trackingServiceProvider).speedStream;
});

final distanceStreamProvider = StreamProvider<double>((ref) {
  return ref.watch(trackingServiceProvider).distanceStream;
});

final modeProvider = StreamProvider<String>((ref) {
  return ref.watch(trackingServiceProvider).modeStream;
});

final trackingStatusProvider = Provider<TrackingStatus>((ref) {
  return ref.watch(trackingStateProvider).status;
});

final stepCountProvider = Provider<int>((ref) {
  return ref.watch(trackingStateProvider).steps;
});

final distanceProvider = Provider<double>((ref) {
  return ref.watch(trackingStateProvider).distance;
});

final speedProvider = Provider<double>((ref) {
  return ref.watch(trackingStateProvider).speed;
});

final detectedModeProvider = Provider<String>((ref) {
  return ref.watch(trackingStateProvider).detectedMode;
});
