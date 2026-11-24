import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestionale_sicurezza/dialogs/dichiarazione_prenotazione_dialog.dart';
import 'package:gestionale_sicurezza/services/dichiarazione_prenotazione_context.dart';

DichiarazionePrenotazioneContext creaContesto(int numero) {
  return DichiarazionePrenotazioneContext(
    protocollo: 'FP-DEMO-2026',
    titoloCorso: 'Corso dimostrativo',
    dataCorso: '30/11/2026',
    impresa: 'Impresa Demo',
    sedeCorso: 'Aula Roma',
    partecipanti: List.generate(
      numero,
      (i) => PartecipantePrenotazione(
        discenteId: i + 1,
        nome: 'Nome ${i + 1}',
        cognome: 'Cognome ${i + 1}',
      ),
    ),
  );
}

Future<void> apriDialog(
  WidgetTester tester, {
  int numero = 5,
  required void Function(DichiarazionePrenotazioneOpzioni?) onResult,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () async {
                final risultato =
                    await showDialog<DichiarazionePrenotazioneOpzioni>(
                      context: context,
                      builder: (_) => DichiarazionePrenotazioneDialog(
                        contesto: creaContesto(numero),
                      ),
                    );

                onResult(risultato);
              },
              child: const Text('Apri'),
            );
          },
        ),
      ),
    ),
  );

  await tester.tap(find.text('Apri'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('PREN010 anteprima dati e partecipanti', (tester) async {
    await apriDialog(tester, onResult: (_) {});

    expect(find.text('FP-DEMO-2026'), findsOneWidget);
    expect(find.text('Corso dimostrativo'), findsOneWidget);
    expect(find.text('Impresa Demo'), findsOneWidget);
    expect(find.text('Partecipanti: 5 / 25'), findsOneWidget);

    expect(find.text('Nome 1 Cognome 1'), findsOneWidget);
    expect(find.text('Nome 5 Cognome 5'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('PREN010 restituisce le opzioni compilate', (tester) async {
    DichiarazionePrenotazioneOpzioni? risultato;

    await apriDialog(tester, onResult: (value) => risultato = value);

    final orario = find.byKey(const Key('pren010_orario'));

    final luogo = find.byKey(const Key('pren010_luogo'));

    await tester.ensureVisible(orario);
    await tester.enterText(orario, '09:00 - 18:00');

    await tester.ensureVisible(luogo);
    await tester.enterText(luogo, 'Tivoli');

    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('pren010_continua')));

    await tester.pumpAndSettle();

    expect(risultato, isNotNull);
    expect(risultato!.orarioCorso, '09:00 - 18:00');
    expect(risultato!.luogoEmissione, 'Tivoli');
  });

  testWidgets('PREN010 accetta orario vuoto', (tester) async {
    DichiarazionePrenotazioneOpzioni? risultato;

    await apriDialog(tester, onResult: (value) => risultato = value);

    await tester.tap(find.byKey(const Key('pren010_continua')));

    await tester.pumpAndSettle();

    expect(risultato, isNotNull);
    expect(risultato!.orarioCorso, isEmpty);
    expect(risultato!.luogoEmissione, 'Roma');
  });

  testWidgets('PREN010 luogo di emissione obbligatorio', (tester) async {
    await apriDialog(tester, onResult: (_) {});

    final luogo = find.byKey(const Key('pren010_luogo'));

    await tester.ensureVisible(luogo);
    await tester.enterText(luogo, '');

    await tester.tap(find.byKey(const Key('pren010_continua')));

    await tester.pumpAndSettle();

    expect(find.text('Inserire il luogo di emissione'), findsOneWidget);

    expect(find.byType(DichiarazionePrenotazioneDialog), findsOneWidget);
  });

  testWidgets('PREN010 consente 25 partecipanti', (tester) async {
    await apriDialog(tester, numero: 25, onResult: (_) {});

    expect(find.text('Partecipanti: 25 / 25'), findsOneWidget);

    final pulsante = tester.widget<FilledButton>(
      find.byKey(const Key('pren010_continua')),
    );

    expect(pulsante.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PREN010 blocca oltre 25 partecipanti', (tester) async {
    await apriDialog(tester, numero: 26, onResult: (_) {});

    expect(find.text('Partecipanti: 26 / 25'), findsOneWidget);

    final pulsante = tester.widget<FilledButton>(
      find.byKey(const Key('pren010_continua')),
    );

    expect(pulsante.onPressed, isNull);

    expect(
      find.textContaining('Limite massimo di 25 partecipanti superato'),
      findsOneWidget,
    );
  });

  testWidgets('PREN010 annullamento senza risultato', (tester) async {
    var chiuso = false;

    await apriDialog(
      tester,
      onResult: (value) {
        expect(value, isNull);
        chiuso = true;
      },
    );

    await tester.tap(find.byKey(const Key('pren010_annulla')));

    await tester.pumpAndSettle();

    expect(chiuso, isTrue);

    expect(find.byType(DichiarazionePrenotazioneDialog), findsNothing);
  });
}
