import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:percent_indicator/percent_indicator.dart';

import '../config/app_config.dart';
import '../repositories/food_repository.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';

class FreshnessTimerScreen extends StatefulWidget {
  final int donationId;

  const FreshnessTimerScreen({super.key, required this.donationId});

  @override
  State<FreshnessTimerScreen> createState() => _FreshnessTimerScreenState();
}

class _FreshnessTimerScreenState extends State<FreshnessTimerScreen> {
  final FoodRepository _foodRepository = FoodRepository();
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;
  Timer? _timer;
  int _countdownSeconds = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await _foodRepository.getSafetyStatus(widget.donationId);
      if (!mounted) return;
      _timer?.cancel();
      _countdownSeconds = (response['countdownSeconds'] ?? 0) as int;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _countdownSeconds <= 0) return;
        setState(() => _countdownSeconds -= 1);
      });
      setState(() {
        _data = response;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(AppCopy.text('freshness_timer')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _load,
                  child: Text(AppCopy.text('retry')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final data = _data!;
    final status = (data['safetyStatus'] ?? 'REVIEW').toString();
    final decision = (data['smartDecision'] ?? 'NEEDS REVIEW').toString();
    final statusColor = status == 'SAFE'
        ? const Color(0xFF16A34A)
        : status == 'REVIEW'
            ? const Color(0xFFF59E0B)
            : const Color(0xFFDC2626);
    final reasons = (data['reasons'] as List?)?.cast<dynamic>() ?? [];
    final imageUrl = (data['imageUrl'] ?? '').toString();
    final displayImage = imageUrl.isNotEmpty ? '${AppConfig.serverOrigin}$imageUrl' : null;
    final totalLifetime = ((data['foodAgeHours'] ?? 0) as num).toDouble() + ((data['hoursRemaining'] ?? 0) as num).toDouble();
    final percent = totalLifetime <= 0 ? 0.0 : (((data['hoursRemaining'] ?? 0) as num).toDouble() / totalLifetime).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(AppCopy.text('freshness_timer')),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: displayImage != null
                  ? Image.network(
                      displayImage,
                      width: 210,
                      height: 210,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => SvgPicture.asset(
                        'assets/images/placeholder_food.svg',
                        width: 210,
                        height: 210,
                        fit: BoxFit.cover,
                      ),
                    )
                  : SvgPicture.asset(
                      'assets/images/placeholder_food.svg',
                      width: 210,
                      height: 210,
                      fit: BoxFit.cover,
                    ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 6),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    '${data['qualityScore'] ?? 0}',
                    style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    AppCopy.textOr('QUALITY SCORE', 'quality_score'),
                    style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              (data['itemName'] ?? AppCopy.text('donation')).toString(),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              '${AppCopy.textOr('Cooked', 'cooked_time')} ${_formatHours((data['foodAgeHours'] ?? 0) as num)} ${AppCopy.textOr('ago', 'current_time')}',
              style: AppTheme.lightTheme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: statusColor),
              ),
              child: Text(
                '${AppCopy.textOr('FINAL DECISION', 'status')}: $decision',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: statusColor,
                ),
              ),
            ),
            const SizedBox(height: 32),
            CircularPercentIndicator(
              radius: 120,
              lineWidth: 12,
              percent: percent,
              circularStrokeCap: CircularStrokeCap.round,
              backgroundColor: const Color(0xFFEAECF0),
              progressColor: statusColor,
              center: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _formatCountdown(_countdownSeconds),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  Text(
                    AppCopy.textOr('TIME REMAINING', 'delivery_status'),
                    style: const TextStyle(
                      fontSize: 12,
                      letterSpacing: 1,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, color: statusColor, size: 10),
                        const SizedBox(width: 8),
                        Text(
                          status,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _TimerDetailBox(
                  value: '${data['foodType'] ?? AppCopy.text('food_type')}',
                  label: AppCopy.textOr('TYPE', 'food_type'),
                ),
                _TimerDetailBox(
                  value: '${data['packagingType'] ?? AppCopy.text('packaging_type')}',
                  label: AppCopy.textOr('PACK', 'packaging_type'),
                ),
                _TimerDetailBox(
                  value: '${data['storageType'] ?? AppCopy.text('room_temp')}',
                  label: AppCopy.textOr('STORE', 'storage_requirements'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppCopy.textOr('Safety Notes', 'quality_score'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  Text('${AppCopy.textOr('Smell', 'smell_condition')}: ${data['smellCondition'] ?? 'Normal'}'),
                  Text('${AppCopy.textOr('Reheated', 'reheated')}: ${data['reheated'] == true ? AppCopy.textOr('Yes', 'confirm') : AppCopy.textOr('No', 'cancel')}'),
                  if ((data['reheatedCount'] ?? 0) != 0)
                    Text('${AppCopy.textOr('Reheat count', 'reheat_count')}: ${data['reheatedCount']}'),
                  const SizedBox(height: 12),
                  ...reasons.take(5).map(
                        (reason) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text('- $reason'),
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

  String _formatCountdown(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  String _formatHours(num hours) {
    if (hours >= 1) {
      return '${hours.toStringAsFixed(1)} hours';
    }
    return '${(hours * 60).round()} minutes';
  }
}

class _TimerDetailBox extends StatelessWidget {
  final String value;
  final String label;

  const _TimerDetailBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: 1,
              fontWeight: FontWeight.bold,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
