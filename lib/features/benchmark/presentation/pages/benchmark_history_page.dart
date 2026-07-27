import 'package:flutter/material.dart';

import '../../../../core/design_system/app_spacing.dart';

final class BenchmarkHistoryPage extends StatelessWidget {
  const BenchmarkHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: _PlaceholderPage(
        icon: Icons.analytics_outlined,
        title: 'Kết quả đã lưu',
        message: 'SQLite history và export CSV/JSON thuộc milestone tiếp theo.',
      ),
    );
  }
}

final class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: AppSpacing.md),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
