import 'package:flutter/material.dart';

import '../../../../core/design_system/app_radius.dart';
import '../../../../core/design_system/app_spacing.dart';
import '../../../../core/formatters/route_lab_formatters.dart';
import '../../../routing/domain/entities/route_endpoint.dart';
import '../models/map_view_state.dart';

final class RoutePointSelectorCard extends StatelessWidget {
  const RoutePointSelectorCard({
    required this.start,
    required this.destination,
    required this.selectionMode,
    required this.onStartTap,
    required this.onDestinationTap,
    required this.onSwap,
    required this.onClear,
    super.key,
  });

  final RouteEndpoint? start;
  final RouteEndpoint? destination;
  final RoutePointSelectionMode selectionMode;
  final VoidCallback onStartTap;
  final VoidCallback onDestinationTap;
  final VoidCallback onSwap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _EndpointRow(
                    marker: 'A',
                    title: start?.label ?? 'Chọn điểm bắt đầu',
                    subtitle: start == null
                        ? 'Chạm để chọn, rồi nhấn điểm trên bản đồ'
                        : 'Snap ${RouteLabFormatters.distance(start!.snapDistanceMeters)}',
                    isSelected: selectionMode == RoutePointSelectionMode.start,
                    onTap: onStartTap,
                  ),
                  Divider(color: scheme.outlineVariant),
                  _EndpointRow(
                    marker: 'B',
                    title: destination?.label ?? 'Chọn điểm đến',
                    subtitle: destination == null
                        ? 'Chạm để chọn, rồi nhấn điểm trên bản đồ'
                        : 'Snap ${RouteLabFormatters.distance(destination!.snapDistanceMeters)}',
                    isSelected:
                        selectionMode == RoutePointSelectionMode.destination,
                    onTap: onDestinationTap,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Đổi điểm',
                  onPressed: onSwap,
                  icon: const Icon(Icons.swap_vert),
                ),
                IconButton(
                  tooltip: 'Xóa điểm',
                  onPressed: onClear,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class _EndpointRow extends StatelessWidget {
  const _EndpointRow({
    required this.marker,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final String marker;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: isSelected
            ? scheme.primaryContainer
            : scheme.surfaceContainerHighest,
        child: Text(
          marker,
          style: theme.textTheme.labelMedium?.copyWith(
            color: isSelected
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}
