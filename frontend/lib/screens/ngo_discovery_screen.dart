import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';
import '../widgets/ngo_discovery_card.dart';

class NGODiscoveryScreen extends StatelessWidget {
  const NGODiscoveryScreen({super.key});

  static final List<Map<String, dynamic>> _ngoPartners = [
    {
      'name': 'City Harvest Hub',
      'distance': '0.8 km',
      'capacity': 'Food Inventory',
      'rating': 4.8,
      'imageUrl': 'https://images.unsplash.com/photo-1488521787991-ed7bbaae773c?auto=format&fit=crop&q=80&w=300',
      'latitude': 13.0827,
      'longitude': 80.2707,
      'address': 'George Town, Chennai',
      'note':
          'Runs evening redistribution drives. Best for cooked rice, curries, and packed meals. Pickup window: 6 PM - 9 PM.',
    },
    {
      'name': 'Green Table Foundation',
      'distance': '1.5 km',
      'capacity': 'Manual surplus support',
      'rating': 4.5,
      'imageUrl': 'https://images.unsplash.com/photo-1593113598332-cd288d649433?auto=format&fit=crop&q=80&w=300',
      'latitude': 13.0569,
      'longitude': 80.2425,
      'address': 'Teynampet, Chennai',
      'note':
          'Focuses on same-day surplus rescue for family events. Priority for perishable donations and medium-volume pickups.',
    },
    {
      'name': 'Hearts For Hunger',
      'distance': '2.4 km',
      'capacity': 'Flexible delivery',
      'rating': 4.9,
      'imageUrl': 'https://images.unsplash.com/photo-1532629345422-7515f3d16bb6?auto=format&fit=crop&q=80&w=300',
      'latitude': 13.0352,
      'longitude': 80.2308,
      'address': 'Adyar, Chennai',
      'note':
          'High response rate with volunteer network. Handles urgent pickups and late-night distribution for shelters.',
    },
  ];

  Future<void> _createPickupReminder(BuildContext context, String ngoName) async {
    try {
      final api = ApiService();
      await api.post('/notifications/pickup-reminder', {'ngoName': ngoName});
      if (!context.mounted) return;
      showToast(context, 'Pickup reminder added for $ngoName');
    } catch (error) {
      if (!context.mounted) return;
      showToast(context, error, isError: true);
    }
  }

  Future<void> _openNgoProfile(BuildContext context, Map<String, dynamic> ngo) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ngo['name'].toString()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Distance: ${ngo['distance']}'),
            Text('Capacity: ${ngo['capacity']}'),
            Text('Rating: ${ngo['rating']}'),
            const SizedBox(height: 10),
            Text('Address: ${ngo['address']}'),
            const SizedBox(height: 8),
            Text(ngo['note'].toString()),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/ngo-map', arguments: ngo);
            },
            child: const Text('Open Map'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(AppCopy.textOr('NGO Discovery', 'ngo_title')),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/ngo-dashboard'),
            icon: const Icon(Icons.dashboard_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 200,
            width: double.infinity,
            child: Stack(
              children: [
                Image.network(
                  'https://images.unsplash.com/photo-1526772662000-3f88f10405ff?auto=format&fit=crop&q=80&w=800',
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => SvgPicture.asset(
                    'assets/images/placeholder_ngo.svg',
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                ),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.near_me, color: AppTheme.primaryColor, size: 18),
                        const SizedBox(width: 8),
                        Text(AppCopy.textOr('Nearby NGO Partners', 'ngo_partners'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppCopy.textOr('Recommended Partners', 'ngo_partners'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  ..._ngoPartners.map(
                    (ngo) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: NGODiscoveryCard(
                        name: ngo['name'].toString(),
                        distance: ngo['distance'].toString(),
                        capacity: ngo['capacity'].toString(),
                        rating: (ngo['rating'] as num).toDouble(),
                        imageUrl: ngo['imageUrl'].toString(),
                        note: ngo['note'].toString(),
                        onRequest: () => _createPickupReminder(context, ngo['name'].toString()),
                        onViewProfile: () => _openNgoProfile(context, ngo),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
