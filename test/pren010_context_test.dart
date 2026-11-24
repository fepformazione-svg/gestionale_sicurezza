import 'package:flutter_test/flutter_test.dart';
import 'package:gestionale_sicurezza/services/dichiarazione_prenotazione_context.dart';

DichiarazionePrenotazioneContext creaContesto({
  String protocollo = 'FP-2026-001',
  List<PartecipantePrenotazione> partecipanti = const [
    PartecipantePrenotazione(
      discenteId: 1,
      nome: 'Mario',
      cognome: 'Rossi',
    ),
  ],
}) {
  return DichiarazionePrenotazioneContext(
    protocollo: protocollo,
    titoloCorso: 'Formazione lavoratori',
    dataCorso: '30/11/2026',
    impresa: 'Impresa Demo S.r.l.',
    sedeCorso: 'Roma',
    partecipanti: partecipanti,
  );
}

void main() {
  group('PREN010 - Contesto dichiarazione prenotazione', () {
    test('conserva i dati del corso e della prenotazione', () {
      final contesto = creaContesto();

      expect(contesto.protocollo, 'FP-2026-001');
      expect(contesto.titoloCorso, 'Formazione lavoratori');
      expect(contesto.dataCorso, '30/11/2026');
      expect(contesto.impresa, 'Impresa Demo S.r.l.');
      expect(contesto.sedeCorso, 'Roma');
      expect(contesto.partecipanti, hasLength(1));
      expect(contesto.partecipanti.first.nome, 'Mario');
      expect(contesto.partecipanti.first.cognome, 'Rossi');
    });

    test('ordina i partecipanti per cognome e nome', () {
      final contesto = creaContesto(
        partecipanti: const [
          PartecipantePrenotazione(
            discenteId: 3,
            nome: 'Mario',
            cognome: 'Verdi',
          ),
          PartecipantePrenotazione(
            discenteId: 2,
            nome: 'Luca',
            cognome: 'Bianchi',
          ),
          PartecipantePrenotazione(
            discenteId: 1,
            nome: 'Anna',
            cognome: 'Bianchi',
          ),
        ],
      );

      expect(
        contesto.partecipanti.map((p) => p.discenteId).toList(),
        [1, 2, 3],
      );
    });

    test('gestisce 50 partecipanti senza troncare la lista', () {
      final contesto = creaContesto(
        partecipanti: List.generate(
          50,
          (i) => PartecipantePrenotazione(
            discenteId: i + 1,
            nome: 'Nome ${i + 1}',
            cognome: 'Cognome ${i + 1}',
          ),
        ),
      );

      expect(contesto.partecipanti, hasLength(50));
      expect(
        contesto.partecipanti.map((p) => p.discenteId).toSet(),
        hasLength(50),
      );
    });

    test('rifiuta una dichiarazione senza partecipanti', () {
      expect(
        () => creaContesto(partecipanti: const []),
        throwsArgumentError,
      );
    });

    test('rifiuta un protocollo vuoto', () {
      expect(
        () => creaContesto(protocollo: '   '),
        throwsArgumentError,
      );
    });

    test('rifiuta partecipanti con ID discente duplicato', () {
      expect(
        () => creaContesto(
          partecipanti: const [
            PartecipantePrenotazione(
              discenteId: 1,
              nome: 'Mario',
              cognome: 'Rossi',
            ),
            PartecipantePrenotazione(
              discenteId: 1,
              nome: 'Mario',
              cognome: 'Rossi',
            ),
          ],
        ),
        throwsArgumentError,
      );
    });
  });
}