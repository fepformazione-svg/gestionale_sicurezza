import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:gestionale_sicurezza/services/app_database.dart';
import 'package:gestionale_sicurezza/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'PREN010 DatabaseService recupera il gruppo completo in sola lettura',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;

      final tempDir = await Directory.systemTemp.createTemp(
        'pren010_database_service_',
      );

      final path = '${tempDir.path}${Platform.pathSeparator}pren010_test.db';

      try {
        await AppDatabase.instance.close();
        await File(path).create(recursive: true);

        AppDatabase.setDatabasePathOverrideForTesting(path);

        final db = await AppDatabase.instance.database;

        final impresaId = await db.insert('imprese', {
          'intestazione': 'Impresa Demo PREN010',
        });

        final altraImpresaId = await db.insert('imprese', {
          'intestazione': 'Altra impresa PREN010',
        });

        final corsoId = await db.insert('corsi', {
          'denominazione': 'Corso Demo PREN010',
          'durata_ore': 8,
          'validita_anni': 5,
        });

        Future<int> inserisci({
          required int numero,
          required int azienda,
          required String data,
        }) async {
          final discenteId = await db.insert('discenti', {
            'nome': 'Nome $numero',
            'cognome': 'Cognome $numero',
            'luogo_nascita': 'Roma',
            'data_nascita': '01/01/1980',
            'codice_fiscale': 'DEMO${numero.toString().padLeft(12, '0')}',
            'impresa_id': azienda,
          });

          return db.insert('prenotazioni', {
            'discente_id': discenteId,
            'impresa_id': azienda,
            'corso_id': corsoId,
            'data': data,
            'prot': 'PREN010-DEMO',
          });
        }

        final riferimento = await inserisci(
          numero: 1,
          azienda: impresaId,
          data: '30/11/2026',
        );

        await inserisci(numero: 2, azienda: impresaId, data: '2026-11-30');

        await inserisci(numero: 3, azienda: impresaId, data: '01/12/2026');

        await inserisci(numero: 4, azienda: altraImpresaId, data: '30/11/2026');

        final prima = await db.query('prenotazioni', orderBy: 'id');

        await db.execute('PRAGMA query_only = ON');

        final contesto = await DatabaseService.instance
            .getDichiarazionePrenotazioneContext(riferimento);

        expect(contesto.protocollo, 'PREN010-DEMO');
        expect(contesto.titoloCorso, 'Corso Demo PREN010');
        expect(contesto.impresa, 'Impresa Demo PREN010');
        expect(contesto.dataCorso, '30/11/2026');
        expect(contesto.numeroPartecipanti, 2);

        expect(contesto.partecipanti.map((p) => p.nomeCognome).toList(), [
          'Nome 1 Cognome 1',
          'Nome 2 Cognome 2',
        ]);

        final dopo = await db.query('prenotazioni', orderBy: 'id');

        expect(dopo, prima);
      } finally {
        try {
          await AppDatabase.instance.close();
        } finally {
          AppDatabase.setDatabasePathOverrideForTesting(null);

          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        }
      }
    },
  );

  test('PREN010 DatabaseService rifiuta identificativo non valido', () async {
    await expectLater(
      DatabaseService.instance.getDichiarazionePrenotazioneContext(0),
      throwsArgumentError,
    );
  });
}
