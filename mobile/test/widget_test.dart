import 'package:flutter_test/flutter_test.dart';
import 'package:street/app/app.dart';
import 'package:street/app/bootstrap/app_bootstrapper.dart';
import 'package:street/core/config/app_config.dart';

void main() {
  testWidgets('RouteLab app boots into splash', (tester) async {
    await tester.pumpWidget(
      const RouteLabApp(
        bootstrapResult: BootstrapResult(config: AppConfig.dev()),
      ),
    );

    expect(find.text('RouteLab'), findsOneWidget);
    expect(find.textContaining('Đang'), findsOneWidget);
  });
}
