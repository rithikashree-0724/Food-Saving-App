import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/volunteer/volunteer_bloc.dart';
import '../blocs/volunteer/volunteer_event.dart';
import '../blocs/volunteer/volunteer_state.dart';
import '../config/app_config.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';
import '../widgets/task_discovery_card.dart';

class VolunteerTasksScreen extends StatefulWidget {
  const VolunteerTasksScreen({super.key});

  @override
  State<VolunteerTasksScreen> createState() => _VolunteerTasksScreenState();
}

class _VolunteerTasksScreenState extends State<VolunteerTasksScreen> {
  Map<String, dynamic>? _activeTask;

  void _updateTaskStatusWithLocation(String status) {
    if (_activeTask == null) return;
    final taskId = _activeTask!['task_id'] as int;
    final latitude = (_activeTask!['latitude'] as num?)?.toDouble();
    final longitude = (_activeTask!['longitude'] as num?)?.toDouble();

    context.read<VolunteerBloc>().add(
          UpdateStatus(
            taskId,
            status,
            latitude: latitude,
            longitude: longitude,
            eta: status == 'Delivered' ? '0 mins' : '15 mins',
          ),
        );
  }

  @override
  void initState() {
    super.initState();
    context.read<VolunteerBloc>().add(LoadTasks());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(AppCopy.text('app_name'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(AppCopy.text('volunteer_console'), style: AppTheme.lightTheme.textTheme.bodySmall),
          ],
        ),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: AppTheme.successColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: AppTheme.successColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(AppCopy.text('active'), style: const TextStyle(color: AppTheme.successColor, fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
      body: BlocConsumer<VolunteerBloc, VolunteerState>(
        listener: (context, state) {
          if (state is TaskAccepted) {
            showToast(context, AppCopy.text('task_accepted'));
            context.read<VolunteerBloc>().add(LoadTasks());
          } else if (state is TaskRejected) {
            showToast(context, 'Task rejected');
            context.read<VolunteerBloc>().add(LoadTasks());
          } else if (state is VolunteerError) {
            if (_activeTask != null) {
              setState(() => _activeTask = null);
            }
            showToast(context, state.message, isError: true);
          }
        },
        builder: (context, state) {
          final tasks = state is TasksLoaded ? state.tasks : <dynamic>[];
          final loading = state is VolunteerLoading;

          return Column(
            children: [
              Expanded(
                flex: 2,
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: NetworkImage('https://images.unsplash.com/photo-1526772662000-3f88f10405ff?auto=format&fit=crop&q=80&w=800'),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: 20,
                        right: 20,
                        child: Column(
                          children: [
                            _MapActionIcon(
                              icon: Icons.refresh,
                              onTap: () => context.read<VolunteerBloc>().add(LoadTasks()),
                            ),
                            const SizedBox(height: 12),
                            _MapActionIcon(
                              icon: Icons.local_shipping_outlined,
                              onTap: () => Navigator.pushNamed(
                                context,
                                '/live-tracking',
                                arguments: (_activeTask?['id'] ?? _activeTask?['food_id']) as int?,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        bottom: 20,
                        left: 20,
                        right: 20,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 10)],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle),
                                child: const Icon(Icons.info_outline, color: Colors.white, size: 16),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _activeTask != null
                                      ? '${AppCopy.text('map_active_pickup')}: ${_activeTask!['item_name']}'
                                      : '${tasks.length} ${AppCopy.text('map_available_pickups')}',
                                  style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(AppCopy.text('available_tasks'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          TextButton.icon(
                            onPressed: () => context.read<VolunteerBloc>().add(LoadTasks()),
                            icon: const Icon(Icons.refresh, size: 18),
                            label: Text(AppCopy.text('refresh')),
                          ),
                        ],
                      ),
                      if (_activeTask != null) ...[
                        const SizedBox(height: 12),
                        _ActiveTaskPanel(
                          task: _activeTask!,
                          onStatusUpdate: (status) {
                            _updateTaskStatusWithLocation(status);
                            showToast(context, '${AppCopy.text('task_updated')}: $status');
                            if (status == 'Picked Up' || status == 'In Transit') {
                              Navigator.pushNamed(
                                context,
                                '/live-tracking',
                                arguments: (_activeTask!['id'] ?? _activeTask!['food_id']) as int,
                              );
                            }
                            if (status == 'Delivered') {
                              setState(() => _activeTask = null);
                              context.read<VolunteerBloc>().add(LoadTasks());
                            }
                          },
                          onScanQr: () async {
                            final result = await Navigator.pushNamed(context, '/scan-qr');
                            if (!mounted || result == null) return;
                            final data = Map<String, dynamic>.from(result as Map);
                            final donationId = data['donation_id'];
                            final taskDonationId = _activeTask!['id'] ?? _activeTask!['food_id'];
                            if (donationId != taskDonationId) {
                              showToast(context, AppCopy.text('verification_failed'), isError: true);
                              return;
                            }
                            _updateTaskStatusWithLocation('Picked Up');
                            showToast(context, AppCopy.text('qr_verified'));
                          },
                        ),
                      ],
                      const SizedBox(height: 16),
                      Expanded(
                        child: loading && tasks.isEmpty
                            ? const Center(child: CircularProgressIndicator())
                            : tasks.isEmpty
                                ? Center(child: Text(AppCopy.text('no_volunteer_tasks')))
                                : ListView(
                                    children: tasks.map((rawTask) {
                                      final task = Map<String, dynamic>.from(rawTask as Map);
                                      return TaskDiscoveryCard(
                                        title: task['donor_name']?.toString() ?? AppCopy.text('donation'),
                                        subtitle: task['item_name']?.toString() ?? AppCopy.text('donation'),
                                        distance: _distanceLabel(task),
                                        weightInfo: task['quantity']?.toString() ?? AppCopy.textOr('Unspecified quantity', 'quantity_label'),
                                        type: _taskType(task),
                                        imageUrl: _imageUrl(task['image_url']?.toString()),
                                        onAccept: () {
                                          setState(() => _activeTask = task);
                                          context.read<VolunteerBloc>().add(AcceptTask(task['task_id'] as int));
                                        },
                                        onReject: () {
                                          context.read<VolunteerBloc>().add(RejectTask(task['task_id'] as int));
                                        },
                                      );
                                    }).toList(),
                                  ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        onTap: (index) {
          if (index == 1) {
            Navigator.pushNamed(
              context,
              '/live-tracking',
              arguments: (_activeTask?['id'] ?? _activeTask?['food_id']) as int?,
            );
          } else if (index == 2) {
            Navigator.pushNamed(context, '/volunteer-profile');
          }
        },
        selectedItemColor: AppTheme.primaryColor,
        unselectedItemColor: AppTheme.textSecondary,
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.assignment_outlined), label: AppCopy.text('volunteer_tasks').toUpperCase()),
          BottomNavigationBarItem(icon: const Icon(Icons.local_shipping_outlined), label: AppCopy.text('delivery_status').toUpperCase()),
          BottomNavigationBarItem(icon: const Icon(Icons.person_outline), label: AppCopy.text('profile').toUpperCase()),
        ],
      ),
    );
  }

  String _taskType(Map<String, dynamic> task) {
    final category = (task['category'] ?? '').toString().toLowerCase();
    if (category.contains('rice') || category.contains('curry')) return 'Immediate';
    if (category.contains('bread') || category.contains('snack')) return 'Regular';
    return 'Daily';
  }

  String _distanceLabel(Map<String, dynamic> task) {
    final latitude = task['latitude'];
    final longitude = task['longitude'];
    if (latitude == null || longitude == null) return AppCopy.textOr('Nearby', 'event_location');
    return '${latitude.toString()}, ${longitude.toString()}';
  }

  String _imageUrl(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return 'https://images.unsplash.com/photo-1509440159596-0249088772ff?auto=format&fit=crop&q=80&w=300';
    }
    if (imageUrl.startsWith('http')) return imageUrl;
    return '${AppConfig.serverOrigin}$imageUrl';
  }
}

class _ActiveTaskPanel extends StatelessWidget {
  final Map<String, dynamic> task;
  final ValueChanged<String> onStatusUpdate;
  final VoidCallback onScanQr;

  const _ActiveTaskPanel({
    required this.task,
    required this.onStatusUpdate,
    required this.onScanQr,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppCopy.text('active_task'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(task['item_name']?.toString() ?? AppCopy.text('donation'), style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${AppCopy.text('assigned_ngo')}: ${task['ngo_name'] ?? AppCopy.text('assigned_ngo')}'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onScanQr,
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(AppCopy.text('scan_qr_title')),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ActionButton(label: AppCopy.text('pickup'), onTap: () => onStatusUpdate('Picked Up')),
              _ActionButton(label: AppCopy.text('in_transit'), onTap: () => onStatusUpdate('In Transit')),
              _ActionButton(label: AppCopy.text('delivered_status'), onTap: () => onStatusUpdate('Delivered')),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ActionButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(minimumSize: const Size(0, 40)),
      child: Text(label),
    );
  }
}

class _MapActionIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _MapActionIcon({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: onTap == null ? Colors.white70 : Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppTheme.textPrimary, size: 24),
      ),
    );
  }
}
