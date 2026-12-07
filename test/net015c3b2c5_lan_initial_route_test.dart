import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestionale_sicurezza/main.dart';
import 'package:gestionale_sicurezza/pages/home_page.dart';
import 'package:gestionale_sicurezza/pages/login_page.dart';
import 'package:gestionale_sicurezza/services/lan_app_bootstrap.dart';
import 'package:gestionale_sicurezza/services/lan_client_configuration.dart';
import 'package:gestionale_sicurezza/services/lan_client_runtime.dart';

void main() {
  group('NET015 - ingresso applicazione sicuro', () {
    testWidgets('modalita locale conserva login', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MyApp());

      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('modalita LAN usa schermata separata', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final runtime = LanAppBootstrap.fromEnvironment(
        const {
          LanClientConfiguration.urlEnvironmentVariable: 'https://FEP:8766',
          LanClientConfiguration.tokenEnvironmentVariable:
              'token-fittizio-per-test',
        },
        bindingsFactory: (_) => LanClientBindings(
          loadDiscenti: () async => <Map<String, dynamic>>[],
          close: () async {},
        ),
      );

      expect(runtime, isNotNull);

      addTearDown(() async {
        await runtime!.close();
      });

      await tester.pumpWidget(MyApp(lanRuntime: runtime));

      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(DashboardPage), findsNothing);

      expect(find.text('Collaudo LAN - sola lettura'), findsOneWidget);
    });
  });
}
