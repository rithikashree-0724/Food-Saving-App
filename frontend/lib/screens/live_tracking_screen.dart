import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../blocs/food/food_bloc.dart';
import '../services/socket_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';

class LiveTrackingScreen extends StatefulWidget {
  final int? donationId;
  const LiveTrackingScreen({super.key, required this.donationId});

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  late SocketService _socketService;
  String currentStatus = 'In Transit';
  Map<String, dynamic> metrics = {'temp': 22.0, 'humidity': 45.0, 'freshness': 98};
  double _currentLatitude = 12.9716;
  double _currentLongitude = 77.5946;
  final double _destinationLatitude = 12.9352;
  final double _destinationLongitude = 77.6245;

  @override
  void initState() {
    super.initState();
    _socketService = SocketService(foodBloc: context.read<FoodBloc>());
    _socketService.init();
    if (widget.donationId != null) {
      _socketService.joinDonation(widget.donationId!);
    } else {
      currentStatus = AppCopy.textOr('Awaiting Assignment', 'pending_delivery');
    }

    _socketService.onStatusUpdate((data) {
      if (widget.donationId == null || !mounted || data is! Map) return;
      setState(() {
        currentStatus = data['status']?.toString() ?? currentStatus;
        if (data['metrics'] != null) {
          metrics = Map<String, dynamic>.from(data['metrics'] as Map);
        }
      });
    });

    _socketService.onLocationUpdate((data) {
      if (widget.donationId == null || !mounted || data is! Map) return;
      final location = Map<String, dynamic>.from(data['location'] as Map? ?? {});
      final latitude = (location['latitude'] as num?)?.toDouble();
      final longitude = (location['longitude'] as num?)?.toDouble();
      if (latitude == null || longitude == null) return;
      setState(() {
        _currentLatitude = latitude;
        _currentLongitude = longitude;
      });
    });
  }

  @override
  void dispose() {
    _socketService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppCopy.text('live_tracking'))),
      body: Stack(
        children: [
          _buildMap(),
          _buildTrackingOverlay(),
        ],
      ),
    );
  }

  Widget _buildMap() {
    return Image.network(
      'https://staticmap.openstreetmap.de/staticmap.php?center=$_currentLatitude,$_currentLongitude&zoom=12&size=900x520&markers=$_currentLatitude,$_currentLongitude,blue-pushpin|$_destinationLatitude,$_destinationLongitude,red-pushpin',
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: const Color(0xFFF2F4F7),
        alignment: Alignment.center,
        child: const Text('Live map preview unavailable'),
      ),
    );
  }

  Widget _buildTrackingOverlay() {
    final osmUrl = Uri.parse(
      'https://www.openstreetmap.org/directions?engine=fossgis_osrm_car&route=$_currentLatitude%2C$_currentLongitude%3B$_destinationLatitude%2C$_destinationLongitude',
    );
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(AppCopy.text('live_delivery_status'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                _buildStatusBadge(),
              ],
            ),
            if (widget.donationId == null) ...[
              const SizedBox(height: 12),
              Text(
                'No active delivery yet. Accept a volunteer task to start live tracking.',
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _SafetyMetric(
                  label: 'TEMP',
                  value: '${metrics['temp']} C',
                  status: currentStatus,
                  color: AppTheme.primaryColor,
                ),
                _SafetyMetric(
                  label: 'HUMIDITY',
                  value: '${metrics['humidity']}%',
                  status: AppCopy.textOr('Stable', 'status'),
                  color: AppTheme.warningColor,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _LocationRow(
              title: AppCopy.textOr('Current Position', 'event_location'),
              location: '${_currentLatitude.toStringAsFixed(4)}, ${_currentLongitude.toStringAsFixed(4)}',
              icon: Icons.my_location,
            ),
            const SizedBox(height: 12),
            _LocationRow(
              title: AppCopy.textOr('Destination', 'ngo_title'),
              location: '${_destinationLatitude.toStringAsFixed(4)}, ${_destinationLongitude.toStringAsFixed(4)}',
              icon: Icons.location_on_outlined,
              isLast: true,
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () async {
                if (!await launchUrl(osmUrl, mode: LaunchMode.externalApplication) && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to open map link')));
                }
              },
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open Interactive Route'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(20)),
      child: Text(currentStatus.toUpperCase(), style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}

class _SafetyMetric extends StatelessWidget {
  final String label;
  final String value;
  final String status;
  final Color color;

  const _SafetyMetric({required this.label, required this.value, required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary)),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color.withOpacity(0.7))),
      ],
    );
  }
}

class _LocationRow extends StatelessWidget {
  final String title;
  final String location;
  final IconData icon;
  final bool isLast;

  const _LocationRow({required this.title, required this.location, required this.icon, this.isLast = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Column(
          children: [
            Icon(icon, color: AppTheme.primaryColor),
            if (!isLast)
              Container(
                width: 2,
                height: 20,
                color: const Color(0xFFEAECF0),
              ),
          ],
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.bold, color: AppTheme.textSecondary)),
            const SizedBox(height: 4),
            Text(location, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
      ],
    );
  }
}
