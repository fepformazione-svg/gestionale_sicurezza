import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestionale_sicurezza/main.dart';
import 'package:gestionale_sicurezza/pages/login_page.dart';
import 'package:gestionale_sicurezza/pages/home_page.dart';
import 'package:gestionale_sicurezza/pages/prenotazioni_lan_page.dart';
import 'package:gestionale_sicurezza/services/lan_app_bootstrap.dart';
import 'package:gestionale_sicurezza/services/lan_client_configuration.dart';
import 'package:gestionale_sicurezza/services/lan_client_runtime.dart';

void main() {
  group('NET015 - apertura Prenotazioni LAN isolata', () {
    testWidgets('apertura usa esclusivamente il provider LAN', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var chiamate = 0;

      final runtime = LanAppBootstrap.fromEnvironment(
        const {
          LanClientConfiguration.urlEnvironmentVariable: 'https://FEP:8766',
          LanClientConfiguration.tokenEnvironmentVariable:
              'token-fittizio-per-test',
        },
        bindingsFactory: (_) => LanClientBindings(
          loadDiscenti: () async => <Map<String, dynamic>>[],
          loadPrenotazioni:
              ({
                required int limit,
                required int offset,
                required String ricerca,
                required String filtro,
              }) async {
                chiamate++;
                return {
                  'items': <Map<String, dynamic>>[
                    {
                      'discente_cognome': 'SIMULATO',
                      'discente_nome': 'LAN',
                      'corso_nome': 'CORSO_SIMULATO_NET015',
                    },
                  ],
                  'conteggi': <String, int>{'tutte': 1},
                };
              },
          close: () async {},
        ),
      );

      expect(runtime, isNotNull);
      addTearDown(() async => runtime!.close());

      await tester.pumpWidget(MyApp(lanRuntime: runtime));

      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(DashboardPage), findsNothing);
      expect(find.text('Apri Prenotazioni LAN'), findsOneWidget);

      await tester.tap(find.text('Apri Prenotazioni LAN'));
      await tester.pumpAndSettle();

      expect(find.byType(PrenotazioniLanPage), findsOneWidget);
      expect(find.text('CORSO_SIMULATO_NET015'), findsOneWidget);
      expect(chiamate, 1);
      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(DashboardPage), findsNothing);
    });

    testWidgets('provider assente mantiene apertura disabilitata', (
      tester,
    ) async {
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
      addTearDown(() async => runtime!.close());

      await tester.pumpWidget(MyApp(lanRuntime: runtime));

      final pulsante = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Apri Prenotazioni LAN'),
      );

      expect(pulsante.onPressed, isNull);
      expect(find.byType(PrenotazioniLanPage), findsNothing);
      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(DashboardPage), findsNothing);
    });
  });
}
