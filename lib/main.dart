import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'app/bootstrap/app_bootstrapper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final bootstrapper = AppBootstrapper();
  final bootstrapResult = await bootstrapper.prepare();

  runApp(RouteLabApp(bootstrapResult: bootstrapResult));
}
