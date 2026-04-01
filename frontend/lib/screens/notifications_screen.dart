import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../services/api_service.dart';
import '../services/socket_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final ApiService _apiService = ApiService();
  SocketService? _socketService;
  List<Map<String, dynamic>> _notifications = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    WidgetsBinding.instance.addPostFrameCallback((_) => _connectSocket());
  }

  @override
  void dispose() {
    _socketService?.dispose();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await _apiService.get('/notifications');
      if (!mounted) return;
      setState(() {
        _notifications = List<Map<String, dynamic>>.from(response);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _connectSocket() {
    final authState = context.read<AuthBloc>().state;
    if (authState is! Authenticated) return;

    _socketService = SocketService()..init();
    _socketService!.joinUser(authState.user['id'] as int);
    _socketService!.onNotification((data) {
      if (!mounted || data is! Map) return;
      final incoming = Map<String, dynamic>.from(data);
      setState(() {
        _notifications = [incoming, ..._notifications.where((item) => item['id'] != incoming['id'])];
      });
      showToast(context, incoming['message'] ?? AppCopy.textOr('New notification', 'notifications'));
    });
  }

  Future<void> _markAsRead(int id) async {
    try {
      await _apiService.put('/notifications/$id/read');
      if (!mounted) return;
      setState(() {
        _notifications = _notifications
            .map((item) => item['id'] == id ? {...item, 'is_read': 1} : item)
            .toList();
      });
    } catch (error) {
      if (!mounted) return;
      showToast(context, error, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(AppCopy.text('notifications')),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _loadNotifications, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _loadNotifications, child: Text(AppCopy.text('retry'))),
            ],
          ),
        ),
      );
    }

    if (_notifications.isEmpty) {
      return Center(child: Text(AppCopy.text('notifications_empty')));
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final item = _notifications[index];
          return _NotificationItem(
            title: _titleForType((item['type'] ?? '').toString()),
            body: (item['message'] ?? '').toString(),
            time: _relativeTime(item['created_at']?.toString()),
            icon: _iconForType((item['type'] ?? '').toString()),
            color: _colorForType((item['type'] ?? '').toString()),
            isRead: (item['is_read'] ?? 0) == 1,
            onTap: () {
              if ((item['id'] ?? 0) is int && (item['is_read'] ?? 0) == 0) {
                _markAsRead(item['id'] as int);
              }
            },
          );
        },
      ),
    );
  }

  String _titleForType(String type) {
    switch (type) {
      case 'task_accepted':
        return AppCopy.textOr('Volunteer Accepted', 'task_accepted_label');
      case 'task_status':
        return AppCopy.textOr('Status Updated', 'status');
      case 'ngo_request':
        return AppCopy.textOr('NGO Request', 'ngo_dashboard');
      case 'delivered':
        return AppCopy.textOr('Donation Delivered', 'delivered');
      case 'pickup_reminder':
        return AppCopy.textOr('Pickup Reminder', 'pickup_reminders');
      default:
        return AppCopy.textOr('Notification', 'notifications');
    }
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'task_accepted':
        return Icons.check_circle_outline;
      case 'task_status':
        return Icons.local_shipping_outlined;
      case 'ngo_request':
        return Icons.business_outlined;
      case 'delivered':
        return Icons.volunteer_activism_outlined;
      case 'pickup_reminder':
        return Icons.alarm_on_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'task_accepted':
        return AppTheme.primaryColor;
      case 'task_status':
        return const Color(0xFF175CD3);
      case 'ngo_request':
        return AppTheme.warningColor;
      case 'delivered':
        return AppTheme.successColor;
      case 'pickup_reminder':
        return AppTheme.warningColor;
      default:
        return AppTheme.textSecondary;
    }
  }

  String _relativeTime(String? raw) {
    final timestamp = raw == null ? null : DateTime.tryParse(raw)?.toLocal();
    if (timestamp == null) return AppCopy.textOr('Just now', 'notifications');
    final difference = DateTime.now().difference(timestamp);
    if (difference.inMinutes < 1) return AppCopy.textOr('Just now', 'notifications');
    if (difference.inHours < 1) return '${difference.inMinutes} ${AppCopy.textOr('min ago', 'notifications')}';
    if (difference.inDays < 1) return '${difference.inHours} ${AppCopy.textOr('hr ago', 'notifications')}';
    return '${difference.inDays} ${AppCopy.textOr('day ago', 'notifications')}';
  }
}

class _NotificationItem extends StatelessWidget {
  final String title;
  final String body;
  final String time;
  final IconData icon;
  final Color color;
  final bool isRead;
  final VoidCallback onTap;

  const _NotificationItem({
    required this.title,
    required this.body,
    required this.time,
    required this.icon,
    required this.color,
    required this.isRead,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRead ? const Color(0xFFE5E7EB) : color.withValues(alpha: 0.35),
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(time, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(body, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.35)),
                  if (!isRead)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        AppCopy.textOr('Tap to mark as read', 'notifications'),
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.primaryColor),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
