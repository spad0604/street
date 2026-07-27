import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/design_system/app_theme.dart';
import 'app_binding.dart';
import 'app_pages.dart';
import 'app_routes.dart';
import 'bootstrap/app_bootstrapper.dart';

final class RouteLabApp extends StatelessWidget {
  const RouteLabApp({required this.bootstrapResult, super.key});

  final BootstrapResult bootstrapResult;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'RouteLab',
      debugShowCheckedModeBanner: false,
      initialBinding: AppBinding(bootstrapResult),
      initialRoute: AppRoutes.bootstrap,
      getPages: AppPages.pages,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      locale: const Locale('vi'),
      fallbackLocale: const Locale('en'),
    );
  }
}
