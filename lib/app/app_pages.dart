import 'package:get/get.dart';

import '../features/shell/presentation/bindings/shell_binding.dart';
import '../features/shell/presentation/pages/shell_page.dart';
import 'app_routes.dart';
import 'bootstrap/bootstrap_page.dart';

abstract final class AppPages {
  static final pages = <GetPage<void>>[
    GetPage<void>(name: AppRoutes.bootstrap, page: BootstrapPage.new),
    GetPage<void>(
      name: AppRoutes.shell,
      page: ShellPage.new,
      binding: ShellBinding(),
    ),
  ];
}
