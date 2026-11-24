import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

import 'package:gestionale_sicurezza/services/dichiarazione_prenotazione_context.dart';
import 'package:gestionale_sicurezza/services/dichiarazione_prenotazione_docx_service.dart';

const assetModello = 'assets/modelli/dichiarazione_prenotazione_corso.docx';

const wordNamespace =
    'http://schemas.openxmlformats.org/wordprocessingml/2006/main';

DichiarazionePrenotazioneContext creaContesto({
  int numero = 1,
  String sede = 'Aula Roma',
}) {
  return DichiarazionePrenotazioneContext(
    protocollo: 'FP-2026-001',
    titoloCorso: 'Formazione lavoratori rischio alto',
    dataCorso: '30/11/2026',
    impresa: 'F&P Societ\u00e0 S.r.l.',
    sedeCorso: sede,
    partecipanti: List.generate(
      numero,
      (i) => PartecipantePrenotazione(
        discenteId: i + 1,
        nome: 'Nome ${i + 1}',
        cognome: 'Cognome ${(i + 1).toString().padLeft(3, '0')}',
      ),
    ),
  );
}

XmlDocument leggiXml(Uint8List bytes, String nomeFile) {
  final archivio = ZipDecoder().decodeBytes(bytes);
  final file = archivio.files.firstWhere(
    (elemento) => elemento.name == nomeFile,
  );

  return XmlDocument.parse(utf8.decode(file.content as List<int>));
}

String testoNodo(XmlNode nodo) {
  return nodo
      .findAllElements('t', namespace: wordNamespace)
      .map((elemento) => elemento.innerText)
      .join();
}

List<XmlElement> righePartecipanti(XmlDocument documento) {
  final tabelle = documento
      .findAllElements('tbl', namespace: wordNamespace)
      .toList();

  expect(tabelle, hasLength(4));

  return tabelle[2].findElements('tr', namespace: wordNamespace).toList();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Uint8List modello;
  late DichiarazionePrenotazioneDocxService service;

  setUpAll(() async {
    final dati = await rootBundle.load(assetModello);

    modello = dati.buffer.asUint8List(dati.offsetInBytes, dati.lengthInBytes);
  });

  setUp(() {
    service = DichiarazionePrenotazioneDocxService();
  });

  Future<Uint8List> genera({
    int numero = 1,
    String sede = 'Aula Roma',
    String orario = '09:00 - 18:00',
    DichiarazionePrenotazioneContext? contesto,
  }) async {
    return await service.genera(
      modelloBytes: modello,
      contesto: contesto ?? creaContesto(numero: numero, sede: sede),
      orarioCorso: orario,
      luogoEmissione: 'Roma',
      dataEmissione: DateTime(2026, 11, 24),
    );
  }

  group('PREN010 - Generazione Word', () {
    test('carica il modello originale dalle risorse Flutter', () {
      expect(modello, isNotEmpty);

      expect(
        sha256.convert(modello).toString().toUpperCase(),
        'F0582CD9203BB3210163BD4635FFBEB00A4A49F44BD978F09A4D90A19A7EA5CF',
      );
    });

    test('compila tutti i dati generali', () async {
      final bytes = await genera();
      final documento = leggiXml(bytes, 'word/document.xml');
      final testo = testoNodo(documento);

      expect(testo, contains('FP-2026-001'));
      expect(testo, contains('30/11/2026'));
      expect(testo, contains('Formazione lavoratori rischio alto'));
      expect(testo, contains('F&P Societ\u00e0 S.r.l.'));
      expect(testo, contains('Aula Roma'));
      expect(testo, contains('09:00 - 18:00'));
      expect(testo, contains('Roma, 24/11/2026'));
    });

    for (final numero in [1, 5, 10, 11, 25]) {
      test('genera esattamente $numero partecipanti', () async {
        final bytes = await genera(numero: numero);
        final documento = leggiXml(bytes, 'word/document.xml');
        final righe = righePartecipanti(documento);

        expect(righe, hasLength(numero + 1));

        for (var i = 1; i <= numero; i++) {
          final celle = righe[i]
              .findElements('tc', namespace: wordNamespace)
              .toList();

          expect(celle, hasLength(3));

          expect(testoNodo(celle[0]), i.toString().padLeft(2, '0'));

          expect(testoNodo(celle[1]), 'Nome $i');

          expect(
            testoNodo(celle[2]),
            'Cognome ${i.toString().padLeft(3, '0')}',
          );
        }
      });
    }

    test('non lascia segnaposto residui nel documento', () async {
      final bytes = await genera(numero: 15);
      final archivio = ZipDecoder().decodeBytes(bytes);

      for (final file in archivio.files) {
        if (!RegExp(
          r'^word/(document|header\d+|footer\d+)\.xml$',
        ).hasMatch(file.name)) {
          continue;
        }

        final documento = XmlDocument.parse(
          utf8.decode(file.content as List<int>),
        );

        expect(
          testoNodo(documento),
          isNot(matches(RegExp(r'\{\{[^{}]+\}\}'))),
          reason: file.name,
        );
      }
    });

    test('mantiene validi accenti e caratteri speciali XML', () async {
      final contesto = DichiarazionePrenotazioneContext(
        protocollo: 'FP-2026-001',
        titoloCorso: 'Corso A & B',
        dataCorso: '30/11/2026',
        impresa: 'Societ\u00e0 A & B',
        sedeCorso: 'Aula <Roma>',
        partecipanti: const [
          PartecipantePrenotazione(
            discenteId: 1,
            nome: 'Jos\u00e9',
            cognome: "D'Angi\u00f2",
          ),
        ],
      );

      final bytes = await genera(contesto: contesto);
      final documento = leggiXml(bytes, 'word/document.xml');
      final testo = testoNodo(documento);

      expect(testo, contains('Corso A & B'));
      expect(testo, contains('Societ\u00e0 A & B'));
      expect(testo, contains('Aula <Roma>'));
      expect(testo, contains('Jos\u00e9'));
      expect(testo, contains("D'Angi\u00f2"));
    });

    test('gestisce sede e orario mancanti', () async {
      final bytes = await genera(sede: '', orario: '');

      final documento = leggiXml(bytes, 'word/document.xml');
      final testo = testoNodo(documento);

      expect(RegExp('Da definire').allMatches(testo), hasLength(2));
    });

    test('preserva intestazione footer e testo dichiarazione', () async {
      final bytes = await genera(numero: 25);

      final header = leggiXml(bytes, 'word/header1.xml');
      final footer = leggiXml(bytes, 'word/footer1.xml');
      final documento = leggiXml(bytes, 'word/document.xml');

      expect(testoNodo(header), contains('FORMAZIONE E PRIVACY'));

      final campi = footer
          .findAllElements('instrText', namespace: wordNamespace)
          .map((elemento) => elemento.innerText.trim())
          .toList();

      expect(campi, containsAll(['PAGE', 'NUMPAGES']));

      expect(
        testoNodo(documento),
        contains('attesta esclusivamente la prenotazione'),
      );

      expect(testoNodo(documento), contains('Firma del responsabile / timbro'));
    });

    test('non modifica il modello master originale', () async {
      final hashPrima = sha256.convert(modello).toString();

      await genera(numero: 5);
      await genera(numero: 25);

      final hashDopo = sha256.convert(modello).toString();

      expect(hashDopo, hashPrima);
    });
  });

  group('PREN010 - Dimensioni e limite', () {
    test('rifiuta 26 partecipanti', () async {
      await expectLater(genera(numero: 26), throwsArgumentError);
    });

    test('rifiuta 50 partecipanti senza troncare la lista', () async {
      await expectLater(genera(numero: 50), throwsArgumentError);
    });

    test('imposta larghezza fissa entro i margini della pagina', () async {
      final bytes = await genera(numero: 25);
      final documento = leggiXml(bytes, 'word/document.xml');

      final tabella = documento
          .findAllElements('tbl', namespace: wordNamespace)
          .toList()[2];

      final proprieta = tabella
          .findElements('tblPr', namespace: wordNamespace)
          .single;

      final larghezza = proprieta
          .findElements('tblW', namespace: wordNamespace)
          .single;

      expect(larghezza.getAttribute('type', namespace: wordNamespace), 'dxa');

      expect(larghezza.getAttribute('w', namespace: wordNamespace), '9723');

      final layout = proprieta
          .findElements('tblLayout', namespace: wordNamespace)
          .single;

      expect(layout.getAttribute('type', namespace: wordNamespace), 'fixed');

      final griglia = tabella
          .findElements('tblGrid', namespace: wordNamespace)
          .single;

      final colonne = griglia
          .findElements('gridCol', namespace: wordNamespace)
          .map((c) => int.parse(c.getAttribute('w', namespace: wordNamespace)!))
          .toList();

      expect(colonne, [972, 4375, 4376]);

      final totale = colonne.reduce((a, b) => a + b);

      expect(totale, 9723);
      expect(totale, lessThan(9922));
    });

    test('allinea intestazione e tutte le celle alla stessa griglia', () async {
      final bytes = await genera(numero: 25);
      final documento = leggiXml(bytes, 'word/document.xml');
      final righe = righePartecipanti(documento);

      expect(righe, hasLength(26));

      for (final riga in righe) {
        final celle = riga
            .findElements('tc', namespace: wordNamespace)
            .toList();

        expect(celle, hasLength(3));

        final larghezze = <int>[];

        for (final cella in celle) {
          final proprieta = cella
              .findElements('tcPr', namespace: wordNamespace)
              .single;

          final larghezza = proprieta
              .findElements('tcW', namespace: wordNamespace)
              .single;

          expect(
            larghezza.getAttribute('type', namespace: wordNamespace),
            'dxa',
          );

          larghezze.add(
            int.parse(larghezza.getAttribute('w', namespace: wordNamespace)!),
          );
        }

        expect(larghezze, [972, 4375, 4376]);
      }
    });
  });
}
