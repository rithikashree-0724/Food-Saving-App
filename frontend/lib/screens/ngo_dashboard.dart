import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/ngo/ngo_bloc.dart';
import '../blocs/ngo/ngo_event.dart';
import '../blocs/ngo/ngo_state.dart';
import '../repositories/food_repository.dart';
import 'ngo_profile_screen.dart';
import 'ngo_map_screen.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';
import '../widgets/food_item_card.dart';

class NgoDashboard extends StatefulWidget {
  const NgoDashboard({super.key});

  @override
  State<NgoDashboard> createState() => _NgoDashboardState();
}

class _NgoDashboardState extends State<NgoDashboard> {
  final FoodRepository _foodRepository = FoodRepository();

  @override
  void initState() {
    super.initState();
    context.read<NgoBloc>().add(LoadNgoDashboard());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppCopy.text('ngo_dashboard')),
        actions: [
          IconButton(
            onPressed: () => context.read<NgoBloc>().add(LoadNgoDashboard()),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NgoProfileScreen()),
              );
            },
            icon: const CircleAvatar(
              backgroundColor: AppTheme.secondaryColor,
              child: Icon(Icons.business_outlined, color: AppTheme.primaryColor),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'logout') {
                context.read<AuthBloc>().add(LogoutRequested());
                Navigator.pushNamedAndRemoveUntil(context, '/join', (_) => false);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'logout', child: Text('Log Out')),
            ],
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: BlocConsumer<NgoBloc, NgoState>(
        listener: (context, state) {
          if (state is NgoActionSuccess) {
            showToast(context, state.message);
          } else if (state is NgoError) {
            showToast(context, state.message, isError: true);
          }
        },
        builder: (context, state) {
          if (state is NgoLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is NgoDashboardLoaded) {
            final ngo = Map<String, dynamic>.from((state.data['ngo'] as Map?) ?? <String, dynamic>{});
            final available = state.data['availableFood'] as List;
            final history = state.data['history'] as List;

            return RefreshIndicator(
              onRefresh: () async => context.read<NgoBloc>().add(LoadNgoDashboard()),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildNgoProfilePanel(context, ngo),
                    const SizedBox(height: 18),
                    _buildNgoActionsPanel(context, ngo),
                    const SizedBox(height: 24),
                    Text(AppCopy.text('ngo_available_donations'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    if (available.isEmpty)
                      Card(child: Padding(padding: const EdgeInsets.all(32), child: Center(child: Text(AppCopy.text('ngo_no_available')))))
                    else
                      ...available.map((food) => _buildAvailableCard(context, food)),
                    const SizedBox(height: 40),
                    Text(AppCopy.text('ngo_request_history'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    if (history.isEmpty)
                      Text(AppCopy.text('ngo_no_history'), style: const TextStyle(color: Colors.grey))
                    else
                      ...history.map((item) => _buildHistoryItem(context, item)),
                  ],
                ),
              ),
            );
          }
          return Center(child: Text(AppCopy.text('ngo_connect_prompt')));
        },
      ),
    );
  }

  Widget _buildNgoProfilePanel(BuildContext context, Map<String, dynamic> ngo) {
    final orgName = (ngo['org_name'] ?? 'NGO Profile').toString();
    final address = (ngo['address'] ?? 'Address not set').toString();
    final capacity = (ngo['capacity'] ?? 'Unknown').toString();
    final urgency = (ngo['urgency_level'] ?? 'Normal').toString();
    final verified = (ngo['verified'] ?? 0) == 1;
    final operatingHours = (ngo['operating_hours'] ?? '09:00-18:00').toString();
    final autoAccept = (ngo['auto_accept_requests'] ?? 0) == 1;
    final minAlert = (ngo['min_capacity_alert'] ?? 50).toString();
    final contactPhone = (ngo['contact_phone'] ?? '').toString();
    final contactEmail = (ngo['contact_email'] ?? '').toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.business_outlined, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  orgName,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: verified ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  verified ? 'Verified' : 'Pending',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: verified ? Colors.green[800] : Colors.orange[900],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(address, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _pill('Capacity: $capacity'),
              _pill('Urgency: $urgency'),
              _pill('Hours: $operatingHours'),
              _pill('Auto Accept: ${autoAccept ? 'ON' : 'OFF'}'),
              _pill('Min Alert: $minAlert'),
            ],
          ),
          if (contactPhone.isNotEmpty || contactEmail.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Contact: ${contactPhone.isNotEmpty ? contactPhone : '-'}  ${contactEmail.isNotEmpty ? '| $contactEmail' : ''}',
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildNgoActionsPanel(BuildContext context, Map<String, dynamic> ngo) {
    final lat = (ngo['latitude'] as num?)?.toDouble();
    final lng = (ngo['longitude'] as num?)?.toDouble();
    final canOpenMap = lat != null && lng != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('NGO Tools', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const NgoProfileScreen()));
                },
                icon: const Icon(Icons.settings_outlined),
                label: const Text('Profile Settings'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: canOpenMap
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NgoMapScreen(
                              ngoName: (ngo['org_name'] ?? 'NGO').toString(),
                              address: (ngo['address'] ?? '').toString(),
                              latitude: lat!,
                              longitude: lng!,
                            ),
                          ),
                        );
                      }
                    : () => showToast(context, 'Set latitude/longitude in NGO Profile Settings', isError: true),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Open NGO Map'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAvailableCard(BuildContext context, Map food) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.fastfood_outlined, color: AppTheme.primaryColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(food['item_name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('${food['quantity']} - ${food['category']}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () {
                  final lat = (food['latitude'] as num?)?.toDouble();
                  final lng = (food['longitude'] as num?)?.toDouble();
                  if (lat == null || lng == null) {
                    showToast(context, 'Pickup location not available', isError: true);
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NgoMapScreen(
                        ngoName: (food['item_name'] ?? 'Donation').toString(),
                        address: (food['pickup_location'] ?? 'Pickup Location').toString(),
                        latitude: lat,
                        longitude: lng,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.location_on_outlined, size: 16),
                label: Text(AppCopy.text('view_location'), style: const TextStyle(fontSize: 12)),
              ),
              ElevatedButton(
                onPressed: () => context.read<NgoBloc>().add(RequestFoodDonation(food['id'])),
                style: ElevatedButton.styleFrom(minimumSize: const Size(120, 36), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                child: Text(AppCopy.text('claim_food')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(BuildContext context, Map item) {
    final status = item['task_status'];
    final bool canConfirm = status == 'Accepted' || status == 'Picked Up' || status == 'In Transit' || status == 'Volunteer Assigned';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.history, color: Colors.grey, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['item_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('${AppCopy.text('donation_status')}: $status', style: TextStyle(fontSize: 12, color: _getStatusColor(status))),
              ],
            ),
          ),
          if (canConfirm)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () => _scanQrForItem(context, item),
                  icon: const Icon(Icons.qr_code_scanner),
                ),
                ElevatedButton(
                  onPressed: () => _confirmWithOtp(context, item),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                    minimumSize: const Size(80, 28),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  child: Text(AppCopy.text('confirm_receipt'), style: const TextStyle(fontSize: 11)),
                ),
              ],
            )
          else
            Text(
              item['completed_at'] != null ? AppCopy.text('delivered_status') : AppCopy.text('pending_delivery'),
              style: TextStyle(
                color: item['completed_at'] != null ? Colors.green : Colors.orange,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Delivered':
        return Colors.green;
      case 'In Transit':
        return Colors.blue;
      default:
        return Colors.orange;
    }
  }

  Future<void> _scanQrForItem(BuildContext context, Map item) async {
    final result = await Navigator.pushNamed(context, '/scan-qr');
    if (!mounted || result == null) return;
    final data = Map<String, dynamic>.from(result as Map);
    final donationId = data['donation_id'];
    if (donationId != item['id']) {
      showToast(context, AppCopy.textOr('Scanned donation does not match.', 'verification_failed'), isError: true);
      return;
    }
    await _confirmWithOtp(context, item, prefillOtp: data['delivery_otp']?.toString());
  }

  Future<void> _confirmWithOtp(BuildContext context, Map item, {String? prefillOtp}) async {
    final donationId = item['id'] as int;
    final controller = TextEditingController(text: prefillOtp ?? '');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppCopy.text('delivery_otp_verification')),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: AppCopy.text('enter_otp')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(AppCopy.text('cancel'))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(AppCopy.text('verify'))),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _foodRepository.verifyDelivery(donationId, controller.text.trim());
      if (!mounted) return;
      context.read<NgoBloc>().add(ConfirmDelivery(item['task_id'] as int));
    } catch (error) {
      if (!mounted) return;
      showToast(context, error, isError: true);
    }
  }
}
