import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../repositories/food_repository.dart';
import '../services/api_service.dart';
import '../services/app_settings_scope.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _apiService = ApiService();
  final FoodRepository _foodRepository = FoodRepository();
  Map<String, dynamic>? _preferences;
  bool _loadingPreferences = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = Map<String, dynamic>.from(await _apiService.get('/notifications/preferences/me') as Map);
      if (!mounted) return;
      setState(() {
        _preferences = prefs;
        _loadingPreferences = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPreferences = false);
    }
  }

  Future<void> _updatePreference(String key, bool value) async {
    final current = Map<String, dynamic>.from(_preferences ?? {});
    current[key] = value;
    try {
      final response = Map<String, dynamic>.from(
        await _apiService.put('/notifications/preferences/me', current) as Map,
      );
      if (!mounted) return;
      setState(() {
        _preferences = Map<String, dynamic>.from(response['preferences'] as Map);
      });
      showToast(context, AppCopy.textOr('Notification preferences updated.', 'notification_preferences'));
    } catch (error) {
      if (!mounted) return;
      showToast(context, error, isError: true);
    }
  }

  Future<void> _openOfflineQueue() async {
    late final List<Map<String, dynamic>> queue;
    late final List<Map<String, dynamic>> history;
    try {
      queue = await _foodRepository.getOfflineQueue();
      history = await _foodRepository.getOfflineHistory();
    } catch (error) {
      if (!mounted) return;
      showToast(context, error, isError: true);
      return;
    }
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 420,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppCopy.text('offline_sync_title'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 6),
                Text('${AppCopy.text('offline_sync_pending')}: ${queue.length}'),
                Text('${AppCopy.text('offline_sync_synced')}: ${history.length}'),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      final summary = await _foodRepository.syncPendingDonations();
                      final updatedQueue = await _foodRepository.getOfflineQueue();
                      final updatedHistory = await _foodRepository.getOfflineHistory();
                      if (!context.mounted) return;
                      queue
                        ..clear()
                        ..addAll(updatedQueue);
                      history
                        ..clear()
                        ..addAll(updatedHistory);
                      setModalState(() {});
                      showToast(context, '${summary['synced'] ?? 0} items synced');
                    } catch (error) {
                      if (!context.mounted) return;
                      showToast(context, error, isError: true);
                    }
                  },
                  child: Text(AppCopy.text('offline_sync_retry')),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: queue.isEmpty
                      ? Center(child: Text(AppCopy.textOr('No pending offline donations.', 'offline_sync_pending')))
                      : ListView.builder(
                          itemCount: queue.length,
                          itemBuilder: (context, index) {
                            final item = queue[index];
                            return ListTile(
                              leading: const Icon(Icons.inventory_2_outlined),
                              title: Text((item['payload']?['item_name'] ?? AppCopy.text('donation')).toString()),
                              subtitle: Text('Status: ${(item['status'] ?? 'pending').toString()}'),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppCopy.text('my_profile')),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _loadPreferences, icon: const Icon(Icons.settings_outlined)),
        ],
      ),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is Unauthenticated) {
            Navigator.pushNamedAndRemoveUntil(context, '/join', (_) => false);
          } else if (state is AuthError) {
            showToast(context, state.message, isError: true);
          }
        },
        builder: (context, state) {
          if (state is! Authenticated) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = state.user;
          final name = (user['name'] ?? AppCopy.text('users')).toString();
          final email = (user['email'] ?? AppCopy.textOr('Not available', 'email')).toString();
          final phone = (user['phone'] ?? AppCopy.textOr('Not available', 'phone')).toString();
          final role = (user['role'] ?? state.role).toString();
          final joined = _formatDate(user['createdAt']?.toString());
          final trimmedName = name.trim();
          final initial = trimmedName.isNotEmpty ? trimmedName[0].toUpperCase() : 'U';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 46,
                  backgroundColor: AppTheme.primaryColor.withOpacity(0.12),
                  child: Text(
                    initial,
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                  ),
                ),
                const SizedBox(height: 16),
                Text(name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  '${_roleLabel(role)} | $joined',
                  style: const TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                _buildInfoCard(Icons.email_outlined, AppCopy.text('email'), email),
                _buildInfoCard(Icons.phone_outlined, AppCopy.text('phone'), phone),
                _buildInfoCard(Icons.badge_outlined, AppCopy.text('role'), _roleLabel(role)),
                _buildInfoCard(
                  Icons.language_outlined,
                  AppCopy.text('language_preference'),
                  Localizations.localeOf(context).languageCode == 'ta' ? AppCopy.text('tamil') : AppCopy.text('english'),
                ),
                const SizedBox(height: 12),
                _buildLocalePanel(context),
                const SizedBox(height: 20),
                _buildActionItem(
                  Icons.history,
                  AppCopy.textOr('My Activity', 'profile'),
                  () => Navigator.pushNamed(context, '/notifications'),
                ),
                _buildActionItem(
                  Icons.cloud_off_outlined,
                  AppCopy.textOr('Offline cache enabled for donor stats and analytics', 'offline_sync_title'),
                  _openOfflineQueue,
                ),
                const SizedBox(height: 12),
                _buildPreferencePanel(),
                const SizedBox(height: 28),
                OutlinedButton(
                  onPressed: () => context.read<AuthBloc>().add(LogoutRequested()),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(AppCopy.text('log_out')),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPreferencePanel() {
    if (_loadingPreferences) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_preferences == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(AppCopy.textOr('Notification preferences will appear here once loaded.', 'notification_preferences')),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppCopy.text('notification_preferences'), style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(AppCopy.text('profile_stats'), style: const TextStyle(color: AppTheme.textSecondary)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(AppCopy.text('push_notifications')),
            value: (_preferences!['push_enabled'] ?? 1) == 1,
            onChanged: (value) => _updatePreference('push_enabled', value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(AppCopy.text('expiry_alerts')),
            value: (_preferences!['expiry_alerts'] ?? 1) == 1,
            onChanged: (value) => _updatePreference('expiry_alerts', value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(AppCopy.text('pickup_reminders')),
            value: (_preferences!['pickup_reminders'] ?? 1) == 1,
            onChanged: (value) => _updatePreference('pickup_reminders', value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(AppCopy.text('assignment_alerts')),
            value: (_preferences!['assignment_alerts'] ?? 1) == 1,
            onChanged: (value) => _updatePreference('assignment_alerts', value),
          ),
        ],
      ),
    );
  }

  Widget _buildLocalePanel(BuildContext context) {
    final controller = AppSettingsScope.of(context);
    final selectedCode = Localizations.localeOf(context).languageCode;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppCopy.text('language_preference'), style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: selectedCode == 'ta' ? 'ta' : 'en',
            decoration: const InputDecoration(prefixIcon: Icon(Icons.language_outlined)),
            items: [
              DropdownMenuItem(value: 'en', child: Text(AppCopy.text('english'))),
              DropdownMenuItem(value: 'ta', child: Text(AppCopy.text('tamil'))),
            ],
            onChanged: (value) {
              if (value != null) {
                controller.setLocale(value);
              }
            },
          ),
        ],
      ),
    );
  }

  static Widget _buildInfoCard(IconData icon, String label, String value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.primaryColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildActionItem(IconData icon, String title, VoidCallback? onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: AppTheme.primaryColor),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  static String _roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'donor':
      case 'organizer':
        return AppCopy.text('donor_title');
      case 'volunteer':
        return AppCopy.text('volunteer_title');
      case 'ngo':
        return AppCopy.text('ngo_title');
      case 'admin':
        return AppCopy.text('admin_title');
      default:
        return role;
    }
  }

  static String _formatDate(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return AppCopy.textOr('Member', 'profile');
    final parsed = DateTime.tryParse(rawDate);
    if (parsed == null) return AppCopy.textOr('Member', 'profile');
    final monthNames = <String>['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${AppCopy.textOr('Since', 'profile')} ${monthNames[parsed.month - 1]} ${parsed.year}';
  }
}
