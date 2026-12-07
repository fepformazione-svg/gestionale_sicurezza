import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestionale_sicurezza/pages/prenotazioni_lan_page.dart';

void main() {
  group('NET015 - sicurezza errori Prenotazioni LAN', () {
    testWidgets('errore provider non espone dettagli tecnici', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: PrenotazioniLanPage(
            prenotazioniProvider:
                ({
                  required int limit,
                  required int offset,
                  required String ricerca,
                  required String filtro,
                }) async {
                  throw StateError('SEGRETO_SIMULATO_NET015');
                },
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text(
          'Impossibile caricare le Prenotazioni LAN. '
          'Verificare la connessione e riprovare.',
        ),
        findsOneWidget,
      );

      expect(find.textContaining('SEGRETO_SIMULATO_NET015'), findsNothing);

      expect(find.text('LAN - SOLA LETTURA'), findsOneWidget);
    });

    testWidgets('provider assente non abilita la consultazione', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: PrenotazioniLanPage(prenotazioniProvider: null),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('Servizio Prenotazioni LAN non disponibile.'),
        findsOneWidget,
      );

      final ricerca = tester.widget<TextField>(find.byType(TextField));
      expect(ricerca.enabled, isFalse);

      expect(find.text('LAN - SOLA LETTURA'), findsOneWidget);
    });
  });
}
