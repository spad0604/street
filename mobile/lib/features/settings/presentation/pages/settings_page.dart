import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design_system/app_spacing.dart';

final class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text('Cài đặt', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          const Card(
            child: ListTile(
              leading: Icon(Icons.palette_outlined),
              title: Text('Theme'),
              subtitle: Text('Đang dùng ThemeMode.system'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Card(
            child: ListTile(
              leading: Icon(Icons.route_outlined),
              title: Text('Routing'),
              subtitle: Text('Benchmark mặc định: 1 warm-up, 5 measured runs'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: ListTile(
              leading: const Icon(Icons.traffic_outlined),
              title: const Text('TomTom Traffic'),
              subtitle: Text(
                Get.find<AppConfig>().hasTomTomApiKey
                    ? 'API key đã được cấu hình cho app local'
                    : 'Chưa có TOMTOM_API_KEY hoặc app_config.local.json',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: ListTile(
              leading: const Icon(Icons.map_outlined),
              title: const Text('Map style'),
              subtitle: Text(
                Get.find<AppConfig>().mapStyleUrl.contains('tomtom.com')
                    ? 'TomTom street + traffic flow style'
                    : 'MapLibre demo style',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
