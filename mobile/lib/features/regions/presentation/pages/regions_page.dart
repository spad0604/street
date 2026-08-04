import 'package:flutter/material.dart';

import '../../../../core/design_system/app_spacing.dart';

final class RegionsPage extends StatelessWidget {
  const RegionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            'Dữ liệu khu vực',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          const Card(
            child: ListTile(
              leading: Icon(Icons.map_outlined),
              title: Text('Trung tâm Hà Nội'),
              subtitle: Text('Graph OSM preload, 9.075 node, 17.151 cạnh'),
              trailing: Badge(label: Text('Active')),
            ),
          ),
        ],
      ),
    );
  }
}
