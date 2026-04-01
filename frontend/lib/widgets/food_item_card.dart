import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class FoodItemCard extends StatelessWidget {
  final String title;
  final String weight;
  final String info;
  final String status;
  final IconData icon;

  const FoodItemCard({
    super.key,
    required this.title,
    required this.weight,
    required this.info,
    required this.status,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    Color statusBgColor;

    switch (status.toLowerCase()) {
      case 'waiting for pickup':
        statusColor = const Color(0xFFB54708);
        statusBgColor = const Color(0xFFFFFAEB);
        break;
      case 'in transit':
        statusColor = const Color(0xFF175CD3);
        statusBgColor = const Color(0xFFEFF8FF);
        break;
      case 'pending':
        statusColor = const Color(0xFF344054);
        statusBgColor = const Color(0xFFF2F4F7);
        break;
      default:
        statusColor = AppTheme.textSecondary;
        statusBgColor = AppTheme.backgroundColor;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppTheme.primaryColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$weight - $info',
                    style: AppTheme.lightTheme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusBgColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status.toUpperCase(),
                style: TextStyle(
                  color: statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
