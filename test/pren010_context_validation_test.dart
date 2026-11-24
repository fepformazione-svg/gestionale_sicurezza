import 'package:flutter_test/flutter_test.dart';
import 'package:gestionale_sicurezza/services/dichiarazione_prenotazione_context.dart';

DichiarazionePrenotazioneContext creaContesto({
  String titolo = 'Corso dimostrativo',
  String data = '30/11/2026',
  String impresa = 'Impresa Demo S.r.l.',
  String sede = 'Roma',
  List<PartecipantePrenotazione> partecipanti = const [
    PartecipantePrenotazione(discenteId: 1, nome: 'Mario', cognome: 'Rossi'),
  ],
}) {
  return DichiarazionePrenotazioneContext(
    protocollo: 'FP-2026-001',
    titoloCorso: titolo,
    dataCorso: data,
    impresa: impresa,
    sedeCorso: sede,
    partecipanti: partecipanti,
  );
}

void main() {
  group('PREN010 - Validazione avanzata', () {
    test('rifiuta nome mancante', () {
      expect(
        () => creaContesto(
          partecipanti: const [
            PartecipantePrenotazione(discenteId: 1, nome: '', cognome: 'Rossi'),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('rifiuta cognome mancante', () {
      expect(
        () => creaContesto(
          partecipanti: const [
            PartecipantePrenotazione(
              discenteId: 1,
              nome: 'Mario',
              cognome: ' ',
            ),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('rifiuta identificativo discente non valido', () {
      for (final id in [0, -1]) {
        expect(
          () => creaContesto(
            partecipanti: [
              PartecipantePrenotazione(
                discenteId: id,
                nome: 'Mario',
                cognome: 'Rossi',
              ),
            ],
          ),
          throwsArgumentError,
        );
      }
    });

    test('rifiuta titolo corso mancante', () {
      expect(() => creaContesto(titolo: ' '), throwsArgumentError);
    });

    test('rifiuta data corso mancante', () {
      expect(() => creaContesto(data: ''), throwsArgumentError);
    });

    test('rifiuta impresa mancante', () {
      expect(() => creaContesto(impresa: ' '), throwsArgumentError);
    });

    test('consente sede non disponibile', () {
      final contesto = creaContesto(sede: ' ');
      expect(contesto.sedeCorso, isEmpty);
    });

    test('conserva accenti apostrofi e caratteri speciali', () {
      final contesto = creaContesto(
        impresa: 'F&P Societ\u00e0 S.r.l.',
        partecipanti: const [
          PartecipantePrenotazione(
            discenteId: 1,
            nome: 'Jos\u00e9',
            cognome: "D'Angi\u00f2",
          ),
        ],
      );

      expect(contesto.impresa, 'F&P Societ\u00e0 S.r.l.');
      expect(contesto.partecipanti.first.nome, 'Jos\u00e9');
      expect(contesto.partecipanti.first.cognome, "D'Angi\u00f2");
    });

    test('elimina gli spazi superflui ai margini', () {
      final contesto = creaContesto(
        titolo: '  Corso dimostrativo  ',
        impresa: '  Impresa Demo  ',
        sede: '  Roma  ',
        partecipanti: const [
          PartecipantePrenotazione(
            discenteId: 1,
            nome: '  Mario  ',
            cognome: '  Rossi  ',
          ),
        ],
      );

      expect(contesto.titoloCorso, 'Corso dimostrativo');
      expect(contesto.impresa, 'Impresa Demo');
      expect(contesto.sedeCorso, 'Roma');
      expect(contesto.partecipanti.first.nome, 'Mario');
      expect(contesto.partecipanti.first.cognome, 'Rossi');
    });

    test('protegge la lista dei partecipanti da modifiche esterne', () {
      final originali = [
        const PartecipantePrenotazione(
          discenteId: 1,
          nome: 'Mario',
          cognome: 'Rossi',
        ),
      ];

      final contesto = creaContesto(partecipanti: originali);

      originali.clear();

      expect(contesto.numeroPartecipanti, 1);

      expect(() => contesto.partecipanti.clear(), throwsUnsupportedError);
    });
  });
}
