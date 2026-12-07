import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void verificaTesti(String percorso, List<String> attesi) {
  final sorgente = File(percorso).readAsStringSync();

  final mancanti = attesi.where((testo) => !sorgente.contains(testo)).toList();

  final anomali = RegExp(
    r'\u00C3|\u00C2|'
    r'\u00E2[\u0080-\u009F\u20AC\u2020]|'
    r'\uFFFD|[\u0080-\u009F]',
  );

  final righeAnomale = <int>[];
  final righe = sorgente.split('\n');

  for (var i = 0; i < righe.length; i++) {
    if (anomali.hasMatch(righe[i])) {
      righeAnomale.add(i + 1);
    }
  }

  expect(
    mancanti.isEmpty && righeAnomale.isEmpty,
    isTrue,
    reason:
        'Testi corretti mancanti: $mancanti\n'
        'Righe con codifica anomala: $righeAnomale',
  );
}

void main() {
  test('DASH002 Dashboard caratteri italiani corretti', () {
    verificaTesti('lib/pages/home_page.dart', [
      'Nessuna attivit\u00E0 urgente:',
      'Priorit\u00E0 massima: scadenze scadute.',
      'Priorit\u00E0 massima: visite mediche scadute.',
      'Priorit\u00E0 massima: pratiche da fatturare.',
      'Priorit\u00E0 massima: scadenze in scadenza.',
      'Priorit\u00E0 massima: visite mediche in scadenza.',
      'Priorit\u00E0 massima: '
          '\${assistenteItems.first.titolo.toLowerCase()}.',
      'Controllo locale delle priorit\u00E0 del gestionale',
      'Ordine operativo: scaduti \u2192 da gestire '
          '\u2192 in scadenza',
      'Non risultano attivit\u00E0 urgenti o in scadenza.',
      '\u00C8 presente 1 priorit\u00E0 operativa da gestire.',
      'Sono presenti \$totalePrioritaOperative '
          'priorit\u00E0 operative da gestire.',
      'Nessuna priorit\u00E0 operativa aperta.',
      'Clicca una voce per aprire il modulo collegato '
          'e gestire la priorit\u00E0.',
      'PRIORIT\u00C0 ALTA',
    ]);
  });

  test('DASH002 Imprese caratteri italiani corretti', () {
    verificaTesti('lib/pages/imprese_page.dart', [
      'Inserisci i dati dell\u2019impresa.',
      'Via / Piazza / Localit\u00E0',
      '   \u2022   ',
      'Aggiorna i dati dell\u2019impresa.',
    ]);
  });

  test('DASH002 Client LAN caratteri italiani corretti', () {
    verificaTesti('lib/services/lan_api_client.dart', [
      'Client LAN gi\u00E0 chiuso.',
    ]);
  });
}
