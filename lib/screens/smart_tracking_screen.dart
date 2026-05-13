import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/activity_log.dart';
import '../providers/tracking_provider.dart';

class SmartTrackingScreen extends ConsumerStatefulWidget {
  const SmartTrackingScreen({super.key});

  @override
  ConsumerState<SmartTrackingScreen> createState() =>
      _SmartTrackingScreenState();
}

class _SmartTrackingScreenState extends ConsumerState<SmartTrackingScreen> {
  String? _promptedVehicleSessionId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final started = await ref.read(trackingServiceProvider).ensureTracking();
      if (!started && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location and activity permissions are required for smart tracking.',
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TrackingState>(trackingStateProvider, (previous, next) {
      final pendingSession = next.pendingVehicleSession;
      final pendingSessionId = pendingSession?.sessionId ?? pendingSession?.id;

      if (pendingSession != null &&
          pendingSessionId != _promptedVehicleSessionId) {
        _promptedVehicleSessionId = pendingSessionId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showVehicleTypeDialog(pendingSession);
          }
        });
      }

      if (pendingSession == null) {
        _promptedVehicleSessionId = null;
      }
    });

    final trackingState = ref.watch(trackingStateProvider);
    final isTracking = trackingState.status == TrackingStatus.active;
    final stepCount =
        ref.watch(stepStreamProvider).value ?? trackingState.steps;
    final distance =
        ref.watch(distanceStreamProvider).value ?? trackingState.distance;
    final speed = ref.watch(speedStreamProvider).value ?? trackingState.speed;
    final detectedMode =
        ref.watch(modeProvider).value ?? trackingState.detectedMode;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F5),
      appBar: AppBar(
        title: const Text(
          'Smart Tracking',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isTracking
                      ? [const Color(0xFF1B5E20), const Color(0xFF43A047)]
                      : [const Color(0xFF4E342E), const Color(0xFF8D6E63)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    height: 54,
                    width: 54,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      Icons.track_changes,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Smart Tracking',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isTracking ? 'Tracking Active' : 'Tracking Stopped',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (trackingState.lastUpdated != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Last update ${DateFormat('HH:mm:ss').format(trackingState.lastUpdated!)}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _buildStatusPill(isTracking),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'Live Metrics',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            _MetricGrid(
              children: [
                _buildMetricCard(
                  label: 'Steps Count',
                  value: '$stepCount',
                  icon: Icons.directions_walk,
                  color: const Color(0xFFEF6C00),
                ),
                _buildMetricCard(
                  label: 'Distance',
                  value: '${distance.toStringAsFixed(2)} km',
                  icon: Icons.place_outlined,
                  color: const Color(0xFF1565C0),
                ),
                _buildMetricCard(
                  label: 'Speed',
                  value: '${speed.toStringAsFixed(1)} km/h',
                  icon: Icons.speed,
                  color: const Color(0xFF6A1B9A),
                ),
                _buildMetricCard(
                  label: 'Detected Mode',
                  value: _formatModeLabel(detectedMode, speed),
                  icon: _modeIcon(detectedMode, speed),
                  color: _modeColor(detectedMode, speed),
                  subtitle: trackingState.confidence,
                ),
              ],
            ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: trackingState.pendingVehicleSession != null
                    ? const Color(0xFFFFF8E1)
                    : isTracking
                    ? const Color(0xFFE8F5E9)
                    : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: trackingState.pendingVehicleSession != null
                      ? const Color(0xFFFFD54F)
                      : isTracking
                      ? const Color(0xFFA5D6A7)
                      : const Color(0xFFE0E0E0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trackingState.pendingVehicleSession != null
                        ? 'Ride session finished'
                        : 'Auto-managed session engine',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    trackingState.pendingVehicleSession != null
                        ? 'Select the vehicle type to finalize CO₂ and save the ride session.'
                        : 'Walking sessions auto-save after 60 seconds without meaningful steps. Ride sessions wait for a vehicle type when they end.',
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isTracking ? const Color(0xFFE8F5E9) : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isTracking
                      ? const Color(0xFFA5D6A7)
                      : const Color(0xFFE0E0E0),
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    height: 42,
                    width: 42,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      isTracking
                          ? 'Tracking is live. GPS and pedometer streams are updating the dashboard in real time.'
                          : 'Tracking is waiting for permission. After approval, it runs continuously for this app session.',
                      style: const TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill(bool isTracking) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isTracking ? 'Active' : 'Stopped',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatModeLabel(String mode, double speedKmH) {
    if (speedKmH < 1.0) {
      return 'Sitting';
    }
    return mode == 'Vehicle' ? 'Vehicle 🚗' : 'By Foot 🚶';
  }

  IconData _modeIcon(String mode, double speedKmH) {
    if (speedKmH < 1.0) {
      return Icons.event_seat;
    }
    return mode == 'Vehicle' ? Icons.directions_car : Icons.directions_walk;
  }

  Color _modeColor(String mode, double speedKmH) {
    if (speedKmH < 1.0) {
      return const Color(0xFF455A64);
    }
    return mode == 'Vehicle'
        ? const Color(0xFFC62828)
        : const Color(0xFF2E7D32);
  }

  Future<void> _showVehicleTypeDialog(ActivityLog session) async {
    String selectedVehicle = 'Car';

    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Select vehicle type'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Ride session distance: ${session.distance?.toStringAsFixed(2) ?? '0.00'} km',
                  ),
                  const SizedBox(height: 12),
                  ...['Car', 'Bike', 'Bus', 'Train'].map(
                    (option) => RadioListTile<String>(
                      value: option,
                      groupValue: selectedVehicle,
                      title: Text(option),
                      onChanged: (value) {
                        setState(() {
                          selectedVehicle = value ?? selectedVehicle;
                        });
                      },
                    ),
                  ),
                ],
              ),
              actions: [
                ElevatedButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, selectedVehicle),
                  child: const Text('Confirm & Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (choice != null && mounted) {
      final saved = await ref
          .read(trackingServiceProvider)
          .confirmVehicleSession(choice);
      if (saved && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ride session saved as $choice.')),
        );
      }
    }
  }
}

class _MetricGrid extends StatelessWidget {
  final List<Widget> children;

  const _MetricGrid({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: children
              .map((child) => SizedBox(width: cardWidth, child: child))
              .toList(),
        );
      },
    );
  }
}
