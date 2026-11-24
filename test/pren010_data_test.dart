import 'package:flutter_test/flutter_test.dart';

import 'package:gestionale_sicurezza/services/dichiarazione_prenotazione_data.dart';

void main() {
  group('PREN010 - Normalizzazione date', () {
    test('normalizza il formato italiano', () {
      expect(
        DichiarazionePrenotazioneData.normalizza('30/11/2026'),
        '2026-11-30',
      );
    });

    test('riconosce il formato ISO equivalente', () {
      expect(
        DichiarazionePrenotazioneData.normalizza('2026-11-30'),
        DichiarazionePrenotazioneData.normalizza('30/11/2026'),
      );
    });

    test('gestisce gli spazi esterni', () {
      expect(
        DichiarazionePrenotazioneData.normalizza(' 30/11/2026 '),
        '2026-11-30',
      );
    });

    test('rifiuta date mancanti impossibili o ambigue', () {
      for (final data in [
        '',
        ' ',
        '31/02/2026',
        '2026-02-30',
        '29/02/2026',
        '31/04/2026',
        '00/11/2026',
        '30/13/2026',
        '2026-13-01',
        '01/02/26',
        'domani',
      ]) {
        expect(
          () => DichiarazionePrenotazioneData.normalizza(data),
          throwsFormatException,
          reason: 'Data non valida: $data',
        );
      }
    });

    test('mantiene distinti giorni differenti', () {
      expect(
        DichiarazionePrenotazioneData.normalizza('30/11/2026'),
        isNot(DichiarazionePrenotazioneData.normalizza('01/12/2026')),
      );
    });

    test('gestisce correttamente gli anni bisestili', () {
      expect(
        DichiarazionePrenotazioneData.normalizza('29/02/2028'),
        '2028-02-29',
      );

      expect(
        DichiarazionePrenotazioneData.normalizza('2028-02-29'),
        '2028-02-29',
      );

      expect(
        () => DichiarazionePrenotazioneData.normalizza('29/02/2100'),
        throwsFormatException,
      );
    });
  });
}
