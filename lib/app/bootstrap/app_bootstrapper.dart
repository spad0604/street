import 'dart:convert';

import 'package:flutter/services.dart';

import '../../core/config/app_config.dart';
import '../../core/config/app_environment.dart';

final class BootstrapResult {
  const BootstrapResult({required this.config});

  final AppConfig config;
}

final class AppBootstrapper {
  const AppBootstrapper();

  Future<BootstrapResult> prepare() async {
    final localConfig = await _loadLocalConfig();
    final localKey = (localConfig['tomTomApiKey'] as String?)?.trim() ?? '';
    final base = const AppConfig.dev();
    final tomTomApiKey = AppEnvironment.tomTomApiKey.isNotEmpty
        ? AppEnvironment.tomTomApiKey
        : localKey;
    return BootstrapResult(
      config: AppConfig(
        appName: base.appName,
        defaultLocale: base.defaultLocale,
        initialCenter: base.initialCenter,
        initialZoom: base.initialZoom,
        graphVersion: base.graphVersion,
        regionId: base.regionId,
        tomTomApiKey: tomTomApiKey,
        mapStyleUrl: _resolveMapStyleUrl(
          tomTomApiKey: tomTomApiKey,
          localConfig: localConfig,
        ),
      ),
    );
  }

  Future<Map<String, Object?>> _loadLocalConfig() async {
    try {
      final jsonText = await rootBundle.loadString(
        'assets/config/app_config.local.json',
      );
      return jsonDecode(jsonText) as Map<String, Object?>;
    } on Object {
      return const <String, Object?>{};
    }
  }

  String _resolveMapStyleUrl({
    required String tomTomApiKey,
    required Map<String, Object?> localConfig,
  }) {
    if (AppEnvironment.mapStyleUrl.isNotEmpty) {
      return AppEnvironment.mapStyleUrl;
    }

    final localStyleUrl = (localConfig['mapStyleUrl'] as String?)?.trim();
    if (localStyleUrl != null && localStyleUrl.isNotEmpty) {
      return localStyleUrl;
    }

    if (tomTomApiKey.isEmpty) {
      return '';
    }

    return 'https://api.tomtom.com/style/1/style/24.*'
        '?key=$tomTomApiKey'
        '&map=2/basic_street-light'
        '&traffic_flow=2/flow_relative-light'
        '&poi=2/poi_light';
  }
}
