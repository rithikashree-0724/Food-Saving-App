import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class NgoMapScreen extends StatelessWidget {
  final String ngoName;
  final String address;
  final double latitude;
  final double longitude;

  const NgoMapScreen({
    super.key,
    required this.ngoName,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  @override
  Widget build(BuildContext context) {
    final osmUrl = Uri.parse('https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude#map=15/$latitude/$longitude');
    return Scaffold(
      appBar: AppBar(
        title: Text('$ngoName Map'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Image.network(
              'https://staticmap.openstreetmap.de/staticmap.php?center=$latitude,$longitude&zoom=14&size=900x420&markers=$latitude,$longitude,red-pushpin',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFFF2F4F7),
                alignment: Alignment.center,
                child: const Text('Map preview unavailable'),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ngoName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(address),
                const SizedBox(height: 4),
                Text('Coordinates: ${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}'),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () async {
                    if (!await launchUrl(osmUrl, mode: LaunchMode.externalApplication) && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to open map link')));
                    }
                  },
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open Interactive Map'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
