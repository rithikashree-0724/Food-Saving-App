import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';

class TaskDiscoveryCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String distance;
  final String weightInfo;
  final String type;
  final String imageUrl;
  final VoidCallback onAccept;
  final VoidCallback? onReject;

  const TaskDiscoveryCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.distance,
    required this.weightInfo,
    required this.type,
    required this.imageUrl,
    required this.onAccept,
    this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    Color typeColor;
    Color typeBgColor;

    switch (type.toLowerCase()) {
      case 'immediate':
        typeColor = const Color(0xFFF04438);
        typeBgColor = const Color(0xFFFEF3F2);
        break;
      case 'regular':
        typeColor = const Color(0xFF175CD3);
        typeBgColor = const Color(0xFFEFF8FF);
        break;
      case 'daily':
        typeColor = const Color(0xFF067647);
        typeBgColor = const Color(0xFFECFDF3);
        break;
      default:
        typeColor = AppTheme.textSecondary;
        typeBgColor = AppTheme.backgroundColor;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: typeBgColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              type.toUpperCase(),
                              style: TextStyle(color: typeColor, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$distance ${AppCopy.textOr('away', 'event_location')}',
                            style: AppTheme.lightTheme.textTheme.bodyMedium?.copyWith(color: AppTheme.primaryColor),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: AppTheme.lightTheme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    imageUrl,
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => SvgPicture.asset(
                      'assets/images/placeholder_task.svg',
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined, size: 20, color: AppTheme.textSecondary),
                    const SizedBox(width: 8),
                    Text(
                      weightInfo,
                      style: AppTheme.lightTheme.textTheme.bodyMedium,
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: onAccept,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(120, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: Text(AppCopy.textOr('Accept Task', 'volunteer_tasks')),
                ),
                if (onReject != null) ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(90, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Text('Reject'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
