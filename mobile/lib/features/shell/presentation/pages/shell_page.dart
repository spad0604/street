import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../benchmark/presentation/pages/benchmark_history_page.dart';
import '../../../map/presentation/pages/map_page.dart';
import '../../../regions/presentation/pages/regions_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../controllers/shell_controller.dart';

final class ShellPage extends GetView<ShellController> {
  const ShellPage({super.key});

  static const _pages = [
    MapPage(),
    BenchmarkHistoryPage(),
    RegionsPage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 600;
    return Obx(() {
      final selected = controller.selectedIndex.value;
      if (isWide) {
        return Scaffold(
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: selected,
                onDestinationSelected: controller.selectDestination,
                labelType: NavigationRailLabelType.all,
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.map_outlined),
                    selectedIcon: Icon(Icons.map),
                    label: Text('Bản đồ'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.analytics_outlined),
                    selectedIcon: Icon(Icons.analytics),
                    label: Text('Kết quả'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.download_outlined),
                    selectedIcon: Icon(Icons.download),
                    label: Text('Dữ liệu'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings),
                    label: Text('Cài đặt'),
                  ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: IndexedStack(index: selected, children: _pages),
              ),
            ],
          ),
        );
      }

      return Scaffold(
        body: IndexedStack(index: selected, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: selected,
          onDestinationSelected: controller.selectDestination,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map),
              label: 'Bản đồ',
            ),
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined),
              selectedIcon: Icon(Icons.analytics),
              label: 'Kết quả',
            ),
            NavigationDestination(
              icon: Icon(Icons.download_outlined),
              selectedIcon: Icon(Icons.download),
              label: 'Dữ liệu',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Cài đặt',
            ),
          ],
        ),
      );
    });
  }
}
