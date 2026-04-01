import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';

import '../blocs/food/food_bloc.dart';
import '../blocs/food/food_event.dart';
import '../blocs/food/food_state.dart';
import '../repositories/food_repository.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';
import '../widgets/food_item_card.dart';
import '../widgets/stat_card.dart';
import 'profile_screen.dart';

class DonorDashboard extends StatefulWidget {
  const DonorDashboard({super.key});

  @override
  State<DonorDashboard> createState() => _DonorDashboardState();
}

class _DonorDashboardState extends State<DonorDashboard> {
  final FoodRepository _foodRepository = FoodRepository();
  int _pendingQueueCount = 0;
  List<Map<String, dynamic>> _offlineQueue = const [];

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final summary = await _foodRepository.syncPendingDonations();
    final queueCount = await _foodRepository.pendingOfflineDonations();
    final queue = await _foodRepository.getOfflineQueue();
    if (!mounted) return;
    setState(() {
      _pendingQueueCount = queueCount;
      _offlineQueue = queue;
    });
    final synced = summary['synced'] ?? 0;
    final duplicate = summary['duplicate'] ?? 0;
    if (synced > 0) {
      showToast(context, '$synced ${AppCopy.text('offline_sync_synced')}');
    }
    if (duplicate > 0) {
      showToast(context, '$duplicate ${AppCopy.text('offline_sync_duplicate')}');
    }
    context.read<FoodBloc>().add(LoadDonorStats());
  }

  Future<void> _retrySync() async {
    final summary = await _foodRepository.syncPendingDonations();
    final queueCount = await _foodRepository.pendingOfflineDonations();
    final queue = await _foodRepository.getOfflineQueue();
    if (!mounted) return;
    setState(() {
      _pendingQueueCount = queueCount;
      _offlineQueue = queue;
    });
    final synced = summary['synced'] ?? 0;
    if (synced > 0) {
      showToast(context, '$synced ${AppCopy.text('offline_sync_synced')}');
    }
  }

  Future<void> _updateInventory(int donationId, String currentValue) async {
    final controller = TextEditingController(text: currentValue);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppCopy.text('remaining_quantity')),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(hintText: AppCopy.textOr('8 servings', 'remaining_quantity')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(AppCopy.text('cancel'))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(AppCopy.text('update'))),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await _foodRepository.updateInventory(donationId, controller.text.trim());
      if (!mounted) return;
      showToast(context, AppCopy.textOr('Inventory updated successfully.', 'update'));
      context.read<FoodBloc>().add(LoadDonorStats());
    } catch (error) {
      if (!mounted) return;
      showToast(context, error, isError: true);
    }
  }

  Future<void> _showReceipt(int donationId) async {
    try {
      final receipt = await _foodRepository.getReceipt(donationId);
      if (!mounted) return;
      final donation = Map<String, dynamic>.from(receipt['donation'] as Map);
      final receiptData = receipt['receipt'] as Map<String, dynamic>?;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(AppCopy.text('receipt')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${AppCopy.text('donation')}: ${donation['item_name']}'),
              Text('${AppCopy.text('donation_status')}: ${donation['status']}'),
              Text('${AppCopy.text('receipt_code')}: ${receiptData?['receipt_code'] ?? AppCopy.text('pending_delivery')}'),
              if (receiptData != null) Text('${AppCopy.text('generated')}: ${receiptData['generated_at']}'),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(AppCopy.text('close'))),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      showToast(context, error, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppCopy.text('event_organizer_dashboard')),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/notifications'),
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
            icon: const CircleAvatar(
              backgroundColor: AppTheme.secondaryColor,
              child: Icon(Icons.person_outline, color: AppTheme.primaryColor),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: BlocBuilder<FoodBloc, FoodState>(
        builder: (context, state) {
          if (state is FoodLoading) {
            return _buildShimmerLoading();
          } else if (state is FoodStatsLoaded) {
            final stats = state.stats;
            final activeDonations = List<dynamic>.from(stats['activeDonations'] as List? ?? []);
            final history = List<dynamic>.from(stats['history'] as List? ?? []);

            return RefreshIndicator(
              onRefresh: () async => context.read<FoodBloc>().add(LoadDonorStats()),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_pendingQueueCount > 0)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFAEB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFF79009)),
                        ),
                        child: Text('$_pendingQueueCount ${AppCopy.text('donation_queued_offline')}'),
                      ),
                    if (_offlineQueue.isNotEmpty) _buildOfflineSyncPanel(),
                    Row(
                      children: [
                        Expanded(
                          child: StatCard(
                            title: AppCopy.text('food_saved'),
                            value: '${stats['totalFoodSaved'] ?? 0} kg',
                            trend: '${stats['peopleServed'] ?? 0} ${AppCopy.text('people_served')}',
                            icon: Icons.volunteer_activism,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: StatCard(
                            title: AppCopy.text('ngo_partners'),
                            value: '${stats['ngoParticipationCount'] ?? 0}',
                            trend: '${stats['donationsCount'] ?? 0} ${AppCopy.text('active_donations')}',
                            icon: Icons.business,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: () => Navigator.pushNamed(context, '/add-food'),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_circle_outline),
                          const SizedBox(width: 8),
                          Text(AppCopy.text('create_event_donation')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),
                    Text(AppCopy.text('active_donations'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    if (activeDonations.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: Text(AppCopy.text('no_active_donations')),
                        ),
                      )
                    else
                      ...activeDonations.map((food) {
                        final item = Map<String, dynamic>.from(food as Map);
                        return Column(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.pushNamed(context, '/freshness-timer', arguments: item['id']),
                              child: FoodItemCard(
                                title: item['item_name']?.toString() ?? AppCopy.text('donation'),
                                weight: item['quantity']?.toString() ?? '-',
                                info: '${AppCopy.text('donation_status')}: ${item['status']}',
                                status: item['status']?.toString() ?? AppCopy.text('pending_delivery'),
                                icon: Icons.fastfood_outlined,
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () => _updateInventory(
                                    item['id'] as int,
                                    (item['remaining_quantity'] ?? item['quantity'] ?? '').toString(),
                                  ),
                                  child: Text(AppCopy.text('remaining_quantity')),
                                ),
                              ],
                            ),
                          ],
                        );
                      }),
                    const SizedBox(height: 28),
                    Text(AppCopy.text('donation_history'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    if (history.isEmpty)
                      Text(AppCopy.text('no_donation_history'), style: const TextStyle(color: Colors.grey))
                    else
                      ...history.take(6).map((entry) {
                        final item = Map<String, dynamic>.from(entry as Map);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.receipt_long_outlined, color: AppTheme.primaryColor),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item['item_name']?.toString() ?? AppCopy.text('donation'), style: const TextStyle(fontWeight: FontWeight.bold)),
                                    Text(
                                      '${item['event_name'] ?? AppCopy.text('create_event_donation')} - ${item['status']}',
                                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.pushNamed(context, '/donation-qr', arguments: item['id'] as int),
                                icon: const Icon(Icons.qr_code_2),
                              ),
                              TextButton(
                                onPressed: () => _showReceipt(item['id'] as int),
                                child: Text(AppCopy.text('receipt')),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            );
          } else if (state is FoodError) {
            return Center(child: Text('${AppCopy.textOr('Error', 'notifications')}: ${state.message}'));
          }
          return Center(child: Text(AppCopy.text('start_sharing')));
        },
      ),
    );
  }

  Widget _buildOfflineSyncPanel() {
    final pending = _offlineQueue.where((item) => item['status'] == 'pending' || item['status'] == 'syncing').length;
    final failed = _offlineQueue.where((item) => item['status'] == 'failed').length;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppCopy.text('offline_sync_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${AppCopy.text('offline_sync_pending')}: $pending'),
              Text('${AppCopy.text('offline_sync_failed')}: $failed'),
              TextButton(onPressed: _retrySync, child: Text(AppCopy.text('offline_sync_retry'))),
            ],
          ),
          if (failed > 0) ...[
            const SizedBox(height: 6),
            Text(AppCopy.text('offline_sync_note'), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          ],
        ],
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Container(height: 120, color: Colors.white)),
                const SizedBox(width: 16),
                Expanded(child: Container(height: 120, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 32),
            Container(height: 56, width: double.infinity, color: Colors.white),
            const SizedBox(height: 40),
            Container(height: 24, width: 150, color: Colors.white),
            const SizedBox(height: 16),
            Container(height: 80, width: double.infinity, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
