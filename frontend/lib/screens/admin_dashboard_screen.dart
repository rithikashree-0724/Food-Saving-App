import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  Future<Map<String, dynamic>>? _future;
  List<Map<String, dynamic>> _users = const [];
  String _roleFilter = '';
  String _statusFilter = '';

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() async {
    final dashboard = Map<String, dynamic>.from(await _apiService.get('/admin/dashboard') as Map);
    final query = _buildUserQuery();
    final users = List<Map<String, dynamic>>.from(await _apiService.get('/admin/users$query') as List);
    _users = users;
    return dashboard;
  }

  String _buildUserQuery() {
    final params = <String, String>{};
    if (_searchController.text.trim().isNotEmpty) {
      params['q'] = _searchController.text.trim();
    }
    if (_roleFilter.isNotEmpty) {
      params['role'] = _roleFilter;
    }
    if (_statusFilter.isNotEmpty) {
      params['active'] = _statusFilter == 'active' ? '1' : '0';
    }
    if (params.isEmpty) return '';
    final query = params.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&');
    return '?$query';
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
  }

  Future<void> _updateRole(int userId, String role) async {
    try {
      await _apiService.put('/admin/users/$userId/role', {'role': role});
      showToast(context, AppCopy.text('role_updated'));
      await _refresh();
    } catch (error) {
      showToast(context, error, isError: true);
    }
  }

  Future<void> _toggleActive(int userId, bool isActive) async {
    try {
      await _apiService.put('/admin/users/$userId/active', {'isActive': isActive});
      showToast(context, AppCopy.text('user_status_updated'));
      await _refresh();
    } catch (error) {
      showToast(context, error, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppCopy.text('admin_dashboard')),
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
          IconButton(
            onPressed: () {
              context.read<AuthBloc>().add(LogoutRequested());
              Navigator.pushNamedAndRemoveUntil(context, '/join', (_) => false);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(AppCopy.text('unable_load_admin')));
          }
          final data = snapshot.data ?? <String, dynamic>{};
          final totals = Map<String, dynamic>.from(data['totals'] as Map? ?? const {});
          final recentDonations = List<dynamic>.from(data['recentDonations'] as List? ?? const []);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _AdminMetric(title: AppCopy.text('users'), value: '${totals['users'] ?? 0}'),
                    _AdminMetric(title: AppCopy.text('donations'), value: '${totals['donations'] ?? 0}'),
                    _AdminMetric(title: AppCopy.text('delivered'), value: '${totals['delivered'] ?? 0}'),
                    _AdminMetric(title: AppCopy.text('ngos'), value: '${totals['ngos'] ?? 0}'),
                    _AdminMetric(title: AppCopy.text('volunteers'), value: '${totals['volunteers'] ?? 0}'),
                  ],
                ),
                const SizedBox(height: 24),
                Text(AppCopy.text('admin_user_management'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _buildFilters(),
                const SizedBox(height: 12),
                ..._users.map((user) {
                  final isActive = (user['is_active'] ?? 1) == 1;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user['name']?.toString() ?? AppCopy.text('users'), style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('${user['email'] ?? ''} - ${user['role'] ?? ''}'),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: (user['role'] ?? 'Donor').toString(),
                                  decoration: InputDecoration(labelText: AppCopy.text('role')),
                                  items: const ['Donor', 'Volunteer', 'NGO', 'Admin']
                                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) _updateRole(user['id'] as int, value);
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                children: [
                                  Text(AppCopy.text('active'), style: const TextStyle(fontSize: 12)),
                                  Switch(
                                    value: isActive,
                                    onChanged: (value) => _toggleActive(user['id'] as int, value),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 24),
                Text(AppCopy.text('recent_donations'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                ...recentDonations.map((donation) {
                  final item = Map<String, dynamic>.from(donation as Map);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.fastfood_outlined, color: AppTheme.primaryColor),
                    title: Text(item['item_name']?.toString() ?? AppCopy.text('donation')),
                    subtitle: Text('${item['category'] ?? ''} - ${item['status'] ?? ''}'),
                    trailing: Text(item['quantity']?.toString() ?? ''),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilters() {
    return Column(
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            labelText: AppCopy.text('search'),
            hintText: AppCopy.text('admin_search_hint'),
            suffixIcon: IconButton(onPressed: _refresh, icon: const Icon(Icons.search)),
          ),
          onSubmitted: (_) => _refresh(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _roleFilter.isEmpty ? null : _roleFilter,
                decoration: InputDecoration(labelText: AppCopy.text('filter_role')),
                items: const ['Donor', 'Volunteer', 'NGO', 'Admin']
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (value) {
                  setState(() => _roleFilter = value ?? '');
                  _refresh();
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _statusFilter.isEmpty ? null : _statusFilter,
                decoration: InputDecoration(labelText: AppCopy.text('filter_status')),
                items: [
                  DropdownMenuItem(value: 'active', child: Text(AppCopy.text('active'))),
                  DropdownMenuItem(value: 'inactive', child: Text(AppCopy.text('inactive'))),
                ],
                onChanged: (value) {
                  setState(() => _statusFilter = value ?? '');
                  _refresh();
                },
              ),
            ),
            const SizedBox(width: 12),
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _roleFilter = '';
                  _statusFilter = '';
                });
                _refresh();
              },
              child: Text(AppCopy.text('all')),
            ),
          ],
        ),
      ],
    );
  }
}

class _AdminMetric extends StatelessWidget {
  final String title;
  final String value;

  const _AdminMetric({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
