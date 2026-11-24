import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestionale_sicurezza/dialogs/dichiarazione_prenotazione_dialog.dart';
import 'package:gestionale_sicurezza/services/dichiarazione_prenotazione_context.dart';
import 'package:gestionale_sicurezza/widgets/dichiarazione_prenotazione_button.dart';

DichiarazionePrenotazioneContext creaContesto(int numero) {
  return DichiarazionePrenotazioneContext(
    protocollo: 'PREN010-DEMO',
    titoloCorso: 'Corso Demo',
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

final pulsante = find.byKey(const Key('pren010_genera_dichiarazione'));

final continua = find.byKey(const Key('pren010_continua'));

final annulla = find.byKey(const Key('pren010_annulla'));

Future<void> prepara(
  WidgetTester tester, {
  Set<int> selezionati = const {7},
  int numero = 5,
  CaricaDichiarazionePrenotazione? carica,
  Future<String?> Function()? scegli,
  SalvaDichiarazionePrenotazione? salva,
  Future<void> Function(String)? apri,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: DichiarazionePrenotazioneButton(
            selezionati: selezionati,
            caricaContesto: carica ?? (_) async => creaContesto(numero),
            scegliCartella: scegli ?? () async => null,
            salvaDocumento: salva ?? (_, _, _) async => File('demo.docx'),
            apriDocumento: apri,
          ),
        ),
      ),
    ),
  );
}

Future<void> avvia(WidgetTester tester) async {
  await tester.tap(pulsante);

  // L'indicatore di caricamento rimane animato durante
  // l'anteprima: pumpAndSettle non puo terminare.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));

  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets('PREN010 disabilita selezione assente o multipla', (
    tester,
  ) async {
    for (final ids in <Set<int>>[
      {},
      {1, 2},
    ]) {
      await prepara(tester, selezionati: ids);

      final widget = tester.widget<ElevatedButton>(pulsante);

      expect(widget.onPressed, isNull);
    }
  });

  testWidgets('PREN010 flusso completo anteprima salvataggio apertura', (
    tester,
  ) async {
    var idCaricato = 0;
    var salvataggi = 0;
    String? aperto;

    final contesto = creaContesto(5);

    await prepara(
      tester,
      carica: (id) async {
        idCaricato = id;
        return contesto;
      },
      scegli: () async => 'cartella-demo',
      salva: (cartella, dati, opzioni) async {
        salvataggi++;

        expect(cartella, 'cartella-demo');
        expect(dati.numeroPartecipanti, 5);
        expect(opzioni.luogoEmissione, 'Roma');

        return File('demo.docx');
      },
      apri: (percorso) async {
        aperto = percorso;
      },
    );

    await avvia(tester);

    expect(idCaricato, 7);
    expect(find.text('Partecipanti: 5 / 25'), findsOneWidget);

    await tester.tap(continua);
    await tester.pumpAndSettle();

    expect(salvataggi, 1);

    expect(find.text('Documento Word creato correttamente.'), findsOneWidget);

    await tester.tap(find.text('Apri Word'));
    await tester.pumpAndSettle();

    expect(aperto, 'demo.docx');
  });

  testWidgets('PREN010 annullamento anteprima non salva', (tester) async {
    var richiesteCartella = 0;

    await prepara(
      tester,
      scegli: () async {
        richiesteCartella++;
        return null;
      },
    );

    await avvia(tester);

    await tester.tap(annulla);
    await tester.pumpAndSettle();

    expect(richiesteCartella, 0);

    expect(find.byType(DichiarazionePrenotazioneDialog), findsNothing);
  });

  testWidgets('PREN010 annullamento cartella non salva', (tester) async {
    var salvataggi = 0;

    await prepara(
      tester,
      scegli: () async => null,
      salva: (_, _, _) async {
        salvataggi++;
        return File('demo.docx');
      },
    );

    await avvia(tester);

    await tester.tap(continua);
    await tester.pumpAndSettle();

    expect(salvataggi, 0);

    expect(tester.widget<ElevatedButton>(pulsante).onPressed, isNotNull);
  });

  testWidgets('PREN010 blocca generazione oltre 25 corsisti', (tester) async {
    await prepara(tester, numero: 26);

    await avvia(tester);

    expect(find.text('Partecipanti: 26 / 25'), findsOneWidget);

    expect(tester.widget<FilledButton>(continua).onPressed, isNull);
  });

  testWidgets('PREN010 gestisce errore recupero gruppo', (tester) async {
    await prepara(
      tester,
      carica: (_) async {
        throw StateError('Gruppo non valido');
      },
    );

    await avvia(tester);

    expect(find.textContaining('Gruppo non valido'), findsOneWidget);

    expect(tester.widget<ElevatedButton>(pulsante).onPressed, isNotNull);
  });

  testWidgets('PREN010 gestisce errore salvataggio', (tester) async {
    await prepara(
      tester,
      scegli: () async => 'cartella-demo',
      salva: (_, _, _) async {
        throw const FileSystemException('Scrittura non consentita');
      },
    );

    await avvia(tester);

    await tester.tap(continua);
    await tester.pumpAndSettle();

    expect(find.textContaining('Salvataggio non riuscito'), findsOneWidget);

    expect(tester.widget<ElevatedButton>(pulsante).onPressed, isNotNull);
  });
}
