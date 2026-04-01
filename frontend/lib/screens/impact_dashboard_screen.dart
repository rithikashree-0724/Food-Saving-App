import 'package:flutter/material.dart';

import '../repositories/food_repository.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';

class ImpactDashboardScreen extends StatefulWidget {
  const ImpactDashboardScreen({super.key});

  @override
  State<ImpactDashboardScreen> createState() => _ImpactDashboardScreenState();
}

class _ImpactDashboardScreenState extends State<ImpactDashboardScreen> {
  final FoodRepository _foodRepository = FoodRepository();
  Future<Map<String, dynamic>>? _analyticsFuture;

  @override
  void initState() {
    super.initState();
    _analyticsFuture = _foodRepository.getAnalytics();
  }

  Future<void> _refresh() async {
    setState(() {
      _analyticsFuture = _foodRepository.getAnalytics();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(AppCopy.text('impact_dashboard')),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _analyticsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              showToast(context, snapshot.error ?? 'Unable to load analytics', isError: true);
            });
            return Center(
              child: ElevatedButton(
                onPressed: _refresh,
                child: Text(AppCopy.text('retry')),
              ),
            );
          }

          final analytics = snapshot.data ?? <String, dynamic>{};
          final totalWeight = (analytics['totalFoodSaved'] as num? ?? 0).toDouble();
          final co2Saved = (analytics['co2Reduced'] as num? ?? 0).toDouble();
          final peopleServed = (analytics['peopleServed'] as num? ?? 0).toInt();
          final ngoCount = (analytics['ngoParticipationCount'] as num? ?? 0).toInt();
          final weekly = List<dynamic>.from(analytics['weeklySeries'] as List? ?? []);
          final monthlyReport = Map<String, dynamic>.from(
            analytics['monthlyReport'] as Map? ?? const {},
          );

          return RefreshIndicator(
            onRefresh: _refresh,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9F8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(AppCopy.text('impact_total_food_saved'), style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
                            const Icon(Icons.eco, color: AppTheme.primaryColor),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text('${totalWeight.toStringAsFixed(1)} kg', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        Text(
                          '${AppCopy.textOr('Equivalent to', 'impact_dashboard')} ${co2Saved.toStringAsFixed(1)} kg ${AppCopy.textOr('of CO2 reduced', 'impact_dashboard')}',
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _ImpactStatTile(label: AppCopy.text('people_served'), value: '$peopleServed', trend: AppCopy.text('estimated'), icon: Icons.flatware),
                      const SizedBox(width: 16),
                      _ImpactStatTile(label: AppCopy.textOr('NGO Participation', 'ngo_partners'), value: '$ngoCount', trend: AppCopy.text('partners'), icon: Icons.business),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(AppCopy.text('weekly_impact'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Container(
                    height: 220,
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFEAECF0)),
                    ),
                    child: weekly.isEmpty
                        ? Center(child: Text(AppCopy.text('impact_weekly_empty')))
                        : Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(AppCopy.text('impact_weekly_label'), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                                ],
                              ),
                              const Spacer(),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: weekly.map((entry) {
                                  final item = Map<String, dynamic>.from(entry as Map);
                                  final total = (item['total'] as num? ?? 0).toDouble();
                                  final height = (total / (totalWeight == 0 ? 1 : totalWeight)).clamp(0.15, 1.0);
                                  final rawDay = (item['day'] ?? '').toString();
                                  final label = rawDay.length >= 10 ? rawDay.substring(5, 10) : rawDay;
                                  return _Bar(height: height, label: label, value: total);
                                }).toList(),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFEAECF0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppCopy.text('impact_monthly_snapshot'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        Text('${AppCopy.text('impact_active_donations')}: ${monthlyReport['activeDonations'] ?? 0}'),
                        Text('${AppCopy.text('impact_history_entries')}: ${monthlyReport['historyCount'] ?? 0}'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ImpactStatTile extends StatelessWidget {
  final String label;
  final String value;
  final String trend;
  final IconData icon;

  const _ImpactStatTile({required this.label, required this.value, required this.trend, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEAECF0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 20),
            const SizedBox(height: 12),
            Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(trend, style: const TextStyle(color: Color(0xFF12B76A), fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double height;
  final String label;
  final double value;

  const _Bar({required this.height, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(value.toStringAsFixed(0), style: const TextStyle(fontSize: 10)),
        const SizedBox(height: 4),
        Container(
          width: 20,
          height: 120 * height,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.4),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }
}
