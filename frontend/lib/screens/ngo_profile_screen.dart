import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../repositories/ngo_repository.dart';
import '../theme/app_theme.dart';
import '../utils/toast.dart';

class NgoProfileScreen extends StatefulWidget {
  const NgoProfileScreen({super.key});

  @override
  State<NgoProfileScreen> createState() => _NgoProfileScreenState();
}

class _NgoProfileScreenState extends State<NgoProfileScreen> {
  final NgoRepository _ngoRepository = NgoRepository();
  final TextEditingController _orgCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _capacityCtrl = TextEditingController();
  final TextEditingController _hoursCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _minAlertCtrl = TextEditingController();
  final TextEditingController _latCtrl = TextEditingController();
  final TextEditingController _lngCtrl = TextEditingController();
  String _urgency = 'Normal';
  bool _autoAcceptRequests = false;
  bool _verified = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _orgCtrl.dispose();
    _addressCtrl.dispose();
    _capacityCtrl.dispose();
    _hoursCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _minAlertCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final response = await _ngoRepository.getProfile();
      final ngo = Map<String, dynamic>.from(response['ngo'] as Map);
      if (!mounted) return;
      setState(() {
        _orgCtrl.text = (ngo['org_name'] ?? '').toString();
        _addressCtrl.text = (ngo['address'] ?? '').toString();
        _capacityCtrl.text = (ngo['capacity'] ?? '').toString();
        _hoursCtrl.text = (ngo['operating_hours'] ?? '09:00-18:00').toString();
        _emailCtrl.text = (ngo['contact_email'] ?? '').toString();
        _phoneCtrl.text = (ngo['contact_phone'] ?? '').toString();
        _minAlertCtrl.text = (ngo['min_capacity_alert'] ?? 50).toString();
        _latCtrl.text = (ngo['latitude'] ?? '').toString();
        _lngCtrl.text = (ngo['longitude'] ?? '').toString();
        _urgency = (ngo['urgency_level'] ?? 'Normal').toString();
        _autoAcceptRequests = (ngo['auto_accept_requests'] ?? 0) == 1;
        _verified = (ngo['verified'] ?? 0) == 1;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      showToast(context, error, isError: true);
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _saving = true);
    try {
      final payload = {
        'org_name': _orgCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'capacity': _capacityCtrl.text.trim(),
        'operating_hours': _hoursCtrl.text.trim(),
        'contact_email': _emailCtrl.text.trim(),
        'contact_phone': _phoneCtrl.text.trim(),
        'min_capacity_alert': int.tryParse(_minAlertCtrl.text.trim()) ?? 50,
        'auto_accept_requests': _autoAcceptRequests,
        'urgency_level': _urgency,
        'latitude': double.tryParse(_latCtrl.text.trim()),
        'longitude': double.tryParse(_lngCtrl.text.trim()),
      };
      await _ngoRepository.updateProfile(payload);
      if (!mounted) return;
      showToast(context, 'NGO profile updated');
    } catch (error) {
      if (!mounted) return;
      showToast(context, error, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is Unauthenticated) {
          Navigator.pushNamedAndRemoveUntil(context, '/join', (_) => false);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('NGO Profile')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: _verified ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                      ),
                      child: Row(
                        children: [
                          Icon(_verified ? Icons.verified : Icons.pending_actions, color: _verified ? Colors.green : Colors.orange),
                          const SizedBox(width: 10),
                          Text(_verified ? 'Verified NGO account' : 'Verification pending'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _field('Organization Name', _orgCtrl),
                    const SizedBox(height: 12),
                    _field('Address', _addressCtrl, maxLines: 2),
                    const SizedBox(height: 12),
                    _field('Capacity (meals/day)', _capacityCtrl),
                    const SizedBox(height: 12),
                    _field('Operating Hours (e.g., 09:00-18:00)', _hoursCtrl),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _field('Contact Email', _emailCtrl, keyboardType: TextInputType.emailAddress)),
                        const SizedBox(width: 12),
                        Expanded(child: _field('Contact Phone', _phoneCtrl, keyboardType: TextInputType.phone)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _field('Min Capacity Alert Threshold', _minAlertCtrl, keyboardType: TextInputType.number),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      value: _autoAcceptRequests,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto-accept matching requests'),
                      subtitle: const Text('Automatically accept compatible pickup requests.'),
                      onChanged: (value) => setState(() => _autoAcceptRequests = value),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _urgency,
                      decoration: const InputDecoration(labelText: 'Urgency Level'),
                      items: const ['Normal', 'High', 'Urgent']
                          .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                          .toList(),
                      onChanged: (value) => setState(() => _urgency = value ?? 'Normal'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _field('Latitude', _latCtrl, keyboardType: TextInputType.number)),
                        const SizedBox(width: 12),
                        Expanded(child: _field('Longitude', _lngCtrl, keyboardType: TextInputType.number)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _saving ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 46), backgroundColor: AppTheme.primaryColor),
                      child: _saving ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save Profile'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () {
                        final lat = double.tryParse(_latCtrl.text.trim());
                        final lng = double.tryParse(_lngCtrl.text.trim());
                        if (lat == null || lng == null) {
                          showToast(context, 'Please enter valid latitude and longitude', isError: true);
                          return;
                        }
                        Navigator.pushNamed(
                          context,
                          '/ngo-map',
                          arguments: {
                            'name': _orgCtrl.text.trim().isEmpty ? 'NGO' : _orgCtrl.text.trim(),
                            'address': _addressCtrl.text.trim(),
                            'latitude': lat,
                            'longitude': lng,
                          },
                        );
                      },
                      style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
                      child: const Text('View NGO Location on Map'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => context.read<AuthBloc>().add(LogoutRequested()),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 46),
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                      icon: const Icon(Icons.logout),
                      label: const Text('Log Out'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _field(String label, TextEditingController controller, {int maxLines = 1, TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
      ),
    );
  }
}
