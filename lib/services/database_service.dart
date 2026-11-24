import 'package:sqflite/sqflite.dart';

import '../models/discente.dart';
import '../models/impresa.dart';
import '../models/corso.dart';
import '../models/corso_piattaforma.dart';
import '../models/prezzario.dart';
import 'app_database.dart';
import 'documento_word_context.dart';
import 'dichiarazione_prenotazione_context.dart';
import 'dichiarazione_prenotazione_repository.dart';

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  Future<Database> get _db async => await AppDatabase.instance.database;

  /// Recupera il gruppo completo associato alla prenotazione.
  ///
  /// Operazione di sola lettura, indipendente dalla paginazione UI.
  Future<DichiarazionePrenotazioneContext> getDichiarazionePrenotazioneContext(
    int prenotazioneId,
  ) async {
    if (prenotazioneId <= 0) {
      throw ArgumentError.value(
        prenotazioneId,
        'prenotazioneId',
        'Identificativo prenotazione non valido.',
      );
    }

    final db = await _db;

    return DichiarazionePrenotazioneRepository(
      db,
    ).caricaContesto(prenotazioneId);
  }

  // =========================
  // DISCENTI
  // =========================

  Future<List<Discente>> getDiscenti() async {
    final db = await _db;

    final rows = await db.rawQuery('''
      SELECT
        d.id,
        d.nome,
        d.cognome,
        d.luogo_nascita,
        d.data_nascita,
        d.codice_fiscale,
        d.impresa_id,
        d.visita_medica_svolta,
        d.data_visita_medica,
        d.scadenza_visita_medica,
        i.intestazione AS nome_impresa
      FROM discenti d
      LEFT JOIN imprese i ON i.id = d.impresa_id
      ORDER BY d.cognome ASC, d.nome ASC
    ''');

    return rows.map((e) => Discente.fromMap(e)).toList();
  }

  Future<int> contaDiscenti({String ricerca = ''}) async {
    final db = await _db;
    final whereParts = <String>[];
    final args = <Object?>[];

    final ricercaPulita = ricerca.trim();
    if (ricercaPulita.isNotEmpty) {
      final q = '%$ricercaPulita%';
      whereParts.add('''
        (
          d.nome LIKE ?
          OR d.cognome LIKE ?
          OR (COALESCE(d.cognome, '') || ' ' || COALESCE(d.nome, '')) LIKE ?
          OR (COALESCE(d.nome, '') || ' ' || COALESCE(d.cognome, '')) LIKE ?
          OR d.luogo_nascita LIKE ?
          OR d.data_nascita LIKE ?
          OR d.codice_fiscale LIKE ?
          OR i.intestazione LIKE ?
        )
      ''');

      args.addAll([q, q, q, q, q, q, q, q]);
    }

    final whereSql = whereParts.isEmpty
        ? ''
        : 'WHERE ${whereParts.join(' AND ')}';

    final result = await db.rawQuery('''
      SELECT COUNT(*)
      FROM discenti d
      LEFT JOIN imprese i ON i.id = d.impresa_id
      $whereSql
      ''', args);

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<Discente>> getDiscentiPaged({
    required int limit,
    required int offset,
    String ricerca = '',
  }) async {
    final db = await _db;
    final whereParts = <String>[];
    final args = <Object?>[];

    final ricercaPulita = ricerca.trim();
    if (ricercaPulita.isNotEmpty) {
      final q = '%$ricercaPulita%';
      whereParts.add('''
        (
          d.nome LIKE ?
          OR d.cognome LIKE ?
          OR (COALESCE(d.cognome, '') || ' ' || COALESCE(d.nome, '')) LIKE ?
          OR (COALESCE(d.nome, '') || ' ' || COALESCE(d.cognome, '')) LIKE ?
          OR d.luogo_nascita LIKE ?
          OR d.data_nascita LIKE ?
          OR d.codice_fiscale LIKE ?
          OR i.intestazione LIKE ?
        )
      ''');

      args.addAll([q, q, q, q, q, q, q, q]);
    }

    final whereSql = whereParts.isEmpty
        ? ''
        : 'WHERE ${whereParts.join(' AND ')}';

    final rows = await db.rawQuery(
      '''
      SELECT
        d.id,
        d.nome,
        d.cognome,
        d.luogo_nascita,
        d.data_nascita,
        d.codice_fiscale,
        d.impresa_id,
        d.visita_medica_svolta,
        d.data_visita_medica,
        d.scadenza_visita_medica,
        i.intestazione AS nome_impresa
      FROM discenti d
      LEFT JOIN imprese i ON i.id = d.impresa_id
      $whereSql
      ORDER BY d.cognome ASC, d.nome ASC, d.id ASC
      LIMIT ? OFFSET ?
      ''',
      [...args, limit, offset],
    );

    return rows.map((e) => Discente.fromMap(e)).toList();
  }

  Future<Discente?> getDiscenteById(int id) async {
    final db = await _db;

    final rows = await db.rawQuery(
      '''
    SELECT
      d.id,
      d.nome,
      d.cognome,
      d.luogo_nascita,
      d.data_nascita,
      d.codice_fiscale,
      d.impresa_id,
      d.visita_medica_svolta,
      d.data_visita_medica,
      d.scadenza_visita_medica,
      i.intestazione AS nome_impresa
    FROM discenti d
    LEFT JOIN imprese i ON i.id = d.impresa_id
    WHERE d.id = ?
    LIMIT 1
    ''',
      [id],
    );

    if (rows.isEmpty) return null;

    return Discente.fromMap(rows.first);
  }

  Future<void> insertDiscente(Discente discente) async {
    final db = await _db;

    await db.insert(
      'discenti',
      discente.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateDiscente(Discente discente) async {
    final db = await _db;

    await db.update(
      'discenti',
      discente.toMap(),
      where: 'id = ?',
      whereArgs: [discente.id],
    );
  }

  Future<List<Discente>> getDiscentiByImpresaId(int impresaId) async {
    final db = await _db;

    final rows = await db.rawQuery(
      '''
      SELECT
        d.id,
        d.nome,
        d.cognome,
        d.luogo_nascita,
        d.data_nascita,
        d.codice_fiscale,
        d.impresa_id,
        d.visita_medica_svolta,
        d.data_visita_medica,
        d.scadenza_visita_medica,
        i.intestazione AS nome_impresa
      FROM discenti d
      LEFT JOIN imprese i ON i.id = d.impresa_id
      WHERE d.impresa_id = ?
      ORDER BY d.cognome ASC, d.nome ASC
    ''',
      [impresaId],
    );

    return rows.map((e) => Discente.fromMap(e)).toList();
  }

  Future<bool> discenteHaCollegamenti(int id) async {
    final db = await _db;

    final diario =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM diario WHERE discente_id = ?',
            [id],
          ),
        ) ??
        0;

    final prenotazioni =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM prenotazioni WHERE discente_id = ?',
            [id],
          ),
        ) ??
        0;

    final scadenze =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM scadenze WHERE discente_id = ?',
            [id],
          ),
        ) ??
        0;

    return diario > 0 || prenotazioni > 0 || scadenze > 0;
  }

  Future<bool> discenteHaStorico(int id) async {
    final db = await _db;

    final diario = Sqflite.firstIntValue(
      await db.rawQuery(
        '''
        SELECT COUNT(*)
        FROM diario
        WHERE discente_id = ?
        ''',
        [id],
      ),
    );

    return (diario ?? 0) > 0;
  }

  Future<void> deleteDiscente(int id) async {
    final db = await _db;

    await db.delete('discenti', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteStoriciByIds(List<int> ids) async {
    final db = await _db;

    await db.transaction((txn) async {
      for (final id in ids) {
        await txn.delete('scadenze', where: 'diario_id = ?', whereArgs: [id]);

        await txn.delete('diario', where: 'id = ?', whereArgs: [id]);
      }
    });
  }

  Future<List<Map<String, dynamic>>> getDiscentiLookup() async {
    final db = await _db;

    return await db.rawQuery('''
      SELECT
        d.id,
        d.nome,
        d.cognome,
        d.codice_fiscale,
        d.impresa_id,
        i.intestazione AS nome_impresa
      FROM discenti d
      LEFT JOIN imprese i ON i.id = d.impresa_id
      ORDER BY d.cognome ASC, d.nome ASC
    ''');
  }

  Future<int> collegaDiscenteAPrenotazione({
    required int prenotazioneId,
    required int discenteId,
  }) async {
    final db = await _db;

    final discenteEsiste =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM discenti WHERE id = ?', [
            discenteId,
          ]),
        ) ??
        0;

    if (discenteEsiste == 0) {
      throw ArgumentError('Discente non trovato: $discenteId');
    }

    return await db.rawUpdate(
      '''
      UPDATE prenotazioni
      SET
        discente_id = ?,
        updated_at = ?
      WHERE id = ?
        AND discente_id IS NULL
      ''',
      [discenteId, DateTime.now().toIso8601String(), prenotazioneId],
    );
  }

  // =========================
  // IMPRESE
  // =========================

  Future<List<Impresa>> getImprese() async {
    final db = await _db;

    final rows = await db.query('imprese', orderBy: 'intestazione ASC');

    return rows.map((e) => Impresa.fromMap(e)).toList();
  }

  Future<void> insertImpresa(Impresa impresa) async {
    final db = await _db;

    await db.insert(
      'imprese',
      impresa.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateImpresa(Impresa impresa) async {
    final db = await _db;

    await db.update(
      'imprese',
      impresa.toMap(),
      where: 'id = ?',
      whereArgs: [impresa.id],
    );
  }

  Future<List<Map<String, dynamic>>> getImpreseLookup() async {
    final db = await _db;

    return await db.query('imprese', orderBy: 'intestazione ASC');
  }

  Future<bool> impresaHaCollegamenti(int idImpresa) async {
    final db = await _db;

    final discenti =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM discenti WHERE impresa_id = ?',
            [idImpresa],
          ),
        ) ??
        0;

    final prenotazioni =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM prenotazioni WHERE impresa_id = ?',
            [idImpresa],
          ),
        ) ??
        0;

    final diario =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM diario WHERE impresa_id = ?',
            [idImpresa],
          ),
        ) ??
        0;

    return discenti > 0 || prenotazioni > 0 || diario > 0;
  }

  Future<void> deleteImpresa(int id) async {
    final db = await _db;

    await db.delete('imprese', where: 'id = ?', whereArgs: [id]);
  }

  // =========================
  // CORSI
  // =========================

  Future<List<Corso>> getCorsi() async {
    final db = await _db;

    final rows = await db.query('corsi', orderBy: 'denominazione ASC');

    return rows.map((e) => Corso.fromMap(e)).toList();
  }

  Future<void> insertCorso(Corso corso) async {
    final db = await _db;

    await db.insert(
      'corsi',
      corso.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateCorso(Corso corso) async {
    final db = await _db;

    if (corso.id == null) return;

    await db.update(
      'corsi',
      corso.toMap(),
      where: 'id = ?',
      whereArgs: [corso.id],
    );
  }

  Future<Map<String, int>> contaCollegamentiCorso(int idCorso) async {
    final db = await _db;

    final prenotazioni =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM prenotazioni WHERE corso_id = ?',
            [idCorso],
          ),
        ) ??
        0;

    final diario =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM diario WHERE corso_id = ?', [
            idCorso,
          ]),
        ) ??
        0;

    final scadenze =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM scadenze WHERE corso_id = ?',
            [idCorso],
          ),
        ) ??
        0;

    return {
      'prenotazioni': prenotazioni,
      'diario': diario,
      'scadenze': scadenze,
    };
  }

  Future<bool> corsoHaCollegamenti(int idCorso) async {
    final collegamenti = await contaCollegamentiCorso(idCorso);

    return collegamenti.values.any((totale) => totale > 0);
  }

  Future<void> deleteCorso(int id) async {
    final db = await _db;

    await db.transaction((txn) async {
      await txn.delete(
        'corso_piattaforme',
        where: 'corso_id = ?',
        whereArgs: [id],
      );

      await txn.delete('corsi', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<CorsoPiattaforma>> getCorsoPiattaforme({
    int? corsoId,
    bool soloAttive = false,
  }) async {
    final db = await _db;
    final condizioni = <String>[];
    final argomenti = <Object?>[];

    if (corsoId != null) {
      condizioni.add('corso_id = ?');
      argomenti.add(corsoId);
    }

    if (soloAttive) {
      condizioni.add('attivo = 1');
    }

    final righe = await db.query(
      'corso_piattaforme',
      where: condizioni.isEmpty ? null : condizioni.join(' AND '),
      whereArgs: argomenti.isEmpty ? null : argomenti,
      orderBy:
          'corso_id ASC, '
          'piattaforma COLLATE NOCASE ASC, '
          'codice COLLATE NOCASE ASC',
    );

    return righe.map(CorsoPiattaforma.fromMap).toList();
  }

  Future<int> insertCorsoPiattaforma(CorsoPiattaforma collegamento) async {
    final db = await _db;

    return db.insert(
      'corso_piattaforme',
      collegamento.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<void> updateCorsoPiattaforma(CorsoPiattaforma collegamento) async {
    final id = collegamento.id;

    if (id == null) {
      throw ArgumentError(
        'Impossibile aggiornare un codice piattaforma senza ID',
      );
    }

    final db = await _db;

    await db.update(
      'corso_piattaforme',
      collegamento.toMap(),
      where: 'id = ?',
      whereArgs: [id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<void> deleteCorsoPiattaforma(int id) async {
    final db = await _db;

    await db.delete('corso_piattaforme', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> contaCodiciPiattaformaCorso(int corsoId) async {
    final db = await _db;

    final risultato = await db.rawQuery(
      '''
      SELECT COUNT(*)
      FROM corso_piattaforme
      WHERE corso_id = ?
      ''',
      [corsoId],
    );

    return Sqflite.firstIntValue(risultato) ?? 0;
  }

  Future<List<Map<String, dynamic>>> getCorsiLookup() async {
    final db = await _db;

    return await db.query('corsi', orderBy: 'denominazione ASC');
  }

  Future<List<Map<String, dynamic>>> getDocentiLookup() async {
    final db = await _db;

    return await db.rawQuery('''
    SELECT
      id,
      nome,
      cognome,
      qualifica,
      attivo
    FROM docenti
    WHERE attivo = 1
    ORDER BY cognome ASC, nome ASC
  ''');
  }

  Future<int> collegaDocenteAPrenotazione({
    required int prenotazioneId,
    required int docenteId,
  }) async {
    final db = await _db;

    final docenteEsiste =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM docenti WHERE id = ? AND attivo = 1',
            [docenteId],
          ),
        ) ??
        0;

    if (docenteEsiste == 0) {
      throw ArgumentError('Docente non trovato o non attivo: $docenteId');
    }

    return await db.rawUpdate(
      '''
      UPDATE prenotazioni
      SET
        docente_id = ?,
        updated_at = ?
      WHERE id = ?
        AND docente_id IS NULL
      ''',
      [docenteId, DateTime.now().toIso8601String(), prenotazioneId],
    );
  }

  Future<List<Map<String, dynamic>>> getAuleSediLookup() async {
    final db = await _db;

    return await db.rawQuery('''
    SELECT
      id,
      codice,
      denominazione,
      tipo,
      indirizzo,
      comune,
      attiva
    FROM aule_sedi
    WHERE attiva = 1
    ORDER BY denominazione ASC
  ''');
  }

  Future<List<Map<String, dynamic>>> getEntiAttestatiLookup() async {
    final db = await _db;

    return await db.rawQuery('''
    SELECT
      id,
      denominazione,
      tipo,
      codice_accreditamento,
      attivo
    FROM enti_attestati
    WHERE attivo = 1
    ORDER BY denominazione ASC
  ''');
  }

  // =========================
  // PREZZARIO
  // ======

  Future<List<Prezzario>> getPrezzario() async {
    final db = await _db;

    final result = await db.rawQuery('''
      SELECT
        p.id,
        p.impresa_id,
        p.corso_id,
        p.prezzo,
        p.note,
        p.created_at,
        p.updated_at,
        i.intestazione AS impresa,
        c.denominazione AS corso
      FROM prezzario p
      LEFT JOIN imprese i ON i.id = p.impresa_id
      LEFT JOIN corsi c ON c.id = p.corso_id
      WHERE p.impresa_id IS NOT NULL
        AND p.corso_id IS NOT NULL
      ORDER BY i.intestazione COLLATE NOCASE ASC,
               c.denominazione COLLATE NOCASE ASC
    ''');

    return result.map((map) => Prezzario.fromMap(map)).toList();
  }

  Future<Prezzario?> getPrezzarioByImpresaCorso({
    required int impresaId,
    required int corsoId,
  }) async {
    final db = await _db;

    final result = await db.rawQuery(
      '''
      SELECT
        p.id,
        p.impresa_id,
        p.corso_id,
        p.prezzo,
        p.note,
        p.created_at,
        p.updated_at,
        i.intestazione AS impresa,
        c.denominazione AS corso
      FROM prezzario p
      LEFT JOIN imprese i ON i.id = p.impresa_id
      LEFT JOIN corsi c ON c.id = p.corso_id
      WHERE p.impresa_id = ?
        AND p.corso_id = ?
      LIMIT 1
      ''',
      [impresaId, corsoId],
    );

    if (result.isEmpty) {
      return null;
    }

    return Prezzario.fromMap(result.first);
  }

  Future<int> insertPrezzario(Prezzario prezzario) async {
    final db = await _db;

    return db.insert('prezzario', prezzario.toInsertMap());
  }

  Future<int> updatePrezzario(Prezzario prezzario) async {
    final db = await _db;

    if (prezzario.id == null) {
      throw ArgumentError('ID prezzario mancante per aggiornamento');
    }

    return db.update(
      'prezzario',
      prezzario.toUpdateMap(),
      where: 'id = ?',
      whereArgs: [prezzario.id],
    );
  }

  Future<int> deletePrezzario(int id) async {
    final db = await _db;

    return db.delete('prezzario', where: 'id = ?', whereArgs: [id]);
  }

  // =========================
  // PRENOTAZIONI
  // =========================

  Future<List<Map<String, dynamic>>> getPrenotazioni() async {
    final db = await _db;

    final result = await db.rawQuery('''
      SELECT
        p.id,
        p.discente_id,
        p.impresa_id,
        p.corso_id,
        p.data,
        p.prot,
        p.aperto,
        p.conferma,
        p.ok,
        p.registro,
        p.seleziona,

        CASE
          WHEN p.discente_id IS NULL
            AND p.impresa_id IS NOT NULL
            AND p.corso_id IS NOT NULL THEN 'AZIENDALE / SENZA DISCENTE'
          WHEN p.discente_id IS NULL THEN 'PRENOTAZIONE NON CLASSIFICATA'
          WHEN d.id IS NULL THEN 'DISCENTE NON TROVATO'
          ELSE COALESCE(d.nome, '')
        END AS discente_nome,
        COALESCE(d.cognome, '') AS discente_cognome,
        i.intestazione AS impresa_nome,
        c.denominazione AS corso_nome

      FROM prenotazioni p
      LEFT JOIN discenti d ON d.id = p.discente_id
      LEFT JOIN imprese i ON i.id = p.impresa_id
      LEFT JOIN corsi c ON c.id = p.corso_id
      ORDER BY p.id DESC
    ''');

    return result.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  String _wherePrenotazioniSql({
    required String ricerca,
    required String filtro,
    required List<Object?> args,
  }) {
    final condizioni = <String>[];

    switch (filtro) {
      case 'registro':
        condizioni.add('COALESCE(p.registro, 0) = 1');
        break;

      case 'chiuse':
        condizioni.add('''
        COALESCE(p.registro, 0) = 0
        AND COALESCE(p.conferma, 0) = 1
      ''');
        break;

      case 'aperte':
        condizioni.add('''
        COALESCE(p.registro, 0) = 0
        AND COALESCE(p.conferma, 0) = 0
        AND COALESCE(p.aperto, 0) = 1
      ''');
        break;

      case 'da_fare':
        condizioni.add('''
        COALESCE(p.registro, 0) = 0
        AND COALESCE(p.conferma, 0) = 0
        AND COALESCE(p.aperto, 0) = 0
      ''');
        break;

      case 'senza_discente':
        condizioni.add('''
        (
          p.discente_id IS NULL
          OR d.id IS NULL
        )
      ''');
        break;

      case 'aziendali_senza_discente':
        condizioni.add('''
        p.discente_id IS NULL
        AND p.impresa_id IS NOT NULL
        AND p.corso_id IS NOT NULL
      ''');
        break;

      case 'senza_docente':
        condizioni.add('''
        (
          p.docente_id IS NULL
          OR (
            p.docente_id IS NOT NULL
            AND doc.id IS NULL
          )
        )
      ''');
        break;

      case 'recenti_da_sistemare':
        condizioni.add('''
        p.id IN (
          SELECT pr.id
          FROM prenotazioni pr
          ORDER BY pr.id DESC
          LIMIT 250
        )
        AND (
          p.discente_id IS NULL
          OR d.id IS NULL
          OR p.docente_id IS NULL
          OR (
            p.docente_id IS NOT NULL
            AND doc.id IS NULL
          )
        )
      ''');
        break;

      case 'tutte':
      default:
        break;
    }

    final query = ricerca.trim().toLowerCase();

    if (query.isNotEmpty) {
      final like = '%$query%';

      condizioni.add('''
      (
        LOWER(
          CASE
            WHEN p.discente_id IS NULL
              AND p.impresa_id IS NOT NULL
              AND p.corso_id IS NOT NULL THEN 'AZIENDALE / SENZA DISCENTE'
            WHEN p.discente_id IS NULL THEN 'PRENOTAZIONE NON CLASSIFICATA'
            WHEN d.id IS NULL THEN 'DISCENTE NON TROVATO'
            ELSE COALESCE(d.nome, '')
          END
        ) LIKE ?
        OR LOWER(COALESCE(d.cognome, '')) LIKE ?
        OR LOWER(TRIM(COALESCE(d.cognome, '') || ' ' || COALESCE(d.nome, ''))) LIKE ?
        OR LOWER(TRIM(COALESCE(d.nome, '') || ' ' || COALESCE(d.cognome, ''))) LIKE ?
        OR LOWER(COALESCE(i.intestazione, '')) LIKE ?
        OR LOWER(COALESCE(c.denominazione, '')) LIKE ?
        OR LOWER(COALESCE(p.data, '')) LIKE ?
        OR LOWER(COALESCE(p.prot, '')) LIKE ?
        OR LOWER(
          CASE
            WHEN COALESCE(p.registro, 0) = 1 THEN 'registro'
            WHEN COALESCE(p.conferma, 0) = 1 THEN 'chiuso'
            WHEN COALESCE(p.aperto, 0) = 1 THEN 'aperto'
            ELSE 'da fare'
          END
        ) LIKE ?
      )
    ''');

      args.addAll(List<Object?>.filled(9, like));
    }

    if (condizioni.isEmpty) return '';

    return 'WHERE ${condizioni.join(' AND ')}';
  }

  Future<int> contaPrenotazioniFiltrate({
    String ricerca = '',
    String filtro = 'tutte',
  }) async {
    final db = await _db;
    final args = <Object?>[];

    final whereSql = _wherePrenotazioniSql(
      ricerca: ricerca,
      filtro: filtro,
      args: args,
    );

    final result = await db.rawQuery('''
    SELECT COUNT(*) AS totale
    FROM prenotazioni p
    LEFT JOIN discenti d ON d.id = p.discente_id
    LEFT JOIN imprese i ON i.id = p.impresa_id
    LEFT JOIN corsi c ON c.id = p.corso_id
    LEFT JOIN docenti doc ON doc.id = p.docente_id
    $whereSql
  ''', args);

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<Map<String, int>> contaPrenotazioniFiltratePerStato({
    String ricerca = '',
  }) async {
    return {
      'tutte': await contaPrenotazioniFiltrate(
        ricerca: ricerca,
        filtro: 'tutte',
      ),
      'aperte': await contaPrenotazioniFiltrate(
        ricerca: ricerca,
        filtro: 'aperte',
      ),
      'registro': await contaPrenotazioniFiltrate(
        ricerca: ricerca,
        filtro: 'registro',
      ),
      'chiuse': await contaPrenotazioniFiltrate(
        ricerca: ricerca,
        filtro: 'chiuse',
      ),
      'da_fare': await contaPrenotazioniFiltrate(
        ricerca: ricerca,
        filtro: 'da_fare',
      ),
      'senza_discente': await contaPrenotazioniFiltrate(
        ricerca: ricerca,
        filtro: 'senza_discente',
      ),
      'aziendali_senza_discente': await contaPrenotazioniFiltrate(
        ricerca: ricerca,
        filtro: 'aziendali_senza_discente',
      ),
      'senza_docente': await contaPrenotazioniFiltrate(
        ricerca: ricerca,
        filtro: 'senza_docente',
      ),
      'recenti_da_sistemare': await contaPrenotazioniFiltrate(
        ricerca: ricerca,
        filtro: 'recenti_da_sistemare',
      ),
    };
  }

  Future<List<Map<String, dynamic>>> getPrenotazioniPaged({
    required int limit,
    required int offset,
    String ricerca = '',
    String filtro = 'tutte',
  }) async {
    final db = await _db;

    final args = <Object?>[];

    final whereSql = _wherePrenotazioniSql(
      ricerca: ricerca,
      filtro: filtro,
      args: args,
    );

    final result = await db.rawQuery(
      '''
    SELECT
      p.id,
      p.discente_id,
      p.impresa_id,
      p.corso_id,
      p.data,
      p.prot,
      p.aperto,
      p.conferma,
      p.ok,
      p.registro,
      p.seleziona,
      p.docente_id,
      p.aula_sede_id,
      p.ente_attestato_id,

      CASE
          WHEN p.discente_id IS NULL
            AND p.impresa_id IS NOT NULL
            AND p.corso_id IS NOT NULL THEN 'AZIENDALE / SENZA DISCENTE'
          WHEN p.discente_id IS NULL THEN 'PRENOTAZIONE NON CLASSIFICATA'
          WHEN d.id IS NULL THEN 'DISCENTE NON TROVATO'
          ELSE COALESCE(d.nome, '')
        END AS discente_nome,
      COALESCE(d.cognome, '') AS discente_cognome,
      i.intestazione AS impresa_nome,
      c.denominazione AS corso_nome,

      doc.nome AS docente_nome,
      doc.cognome AS docente_cognome,
      doc.qualifica AS docente_qualifica,

      aula.codice AS aula_sede_codice,
      aula.denominazione AS aula_sede_denominazione,
      aula.comune AS aula_sede_comune,

      ente.denominazione AS ente_attestato_denominazione,
ente.tipo AS ente_attestato_tipo,

(
  SELECT GROUP_CONCAT(
    a.denominazione ||
    ' x' ||
    CASE
      WHEN COALESCE(pa.quantita, 1) = CAST(COALESCE(pa.quantita, 1) AS INTEGER)
      THEN CAST(COALESCE(pa.quantita, 1) AS INTEGER)
      ELSE COALESCE(pa.quantita, 1)
    END ||
    CASE
      WHEN pa.note IS NOT NULL AND TRIM(pa.note) <> ''
      THEN ' - ' || pa.note
      ELSE ''
    END,
    ', '
  )
  FROM prenotazioni_attrezzature pa
  INNER JOIN attrezzature a ON a.id = pa.attrezzatura_id
  WHERE pa.prenotazione_id = p.id
) AS attrezzature_sintesi

FROM prenotazioni p
    LEFT JOIN discenti d ON d.id = p.discente_id
    LEFT JOIN imprese i ON i.id = p.impresa_id
    LEFT JOIN corsi c ON c.id = p.corso_id
        LEFT JOIN docenti doc ON doc.id = p.docente_id
    LEFT JOIN aule_sedi aula ON aula.id = p.aula_sede_id
    LEFT JOIN enti_attestati ente ON ente.id = p.ente_attestato_id

    $whereSql

    ORDER BY p.id DESC

    LIMIT ? OFFSET ?
  ''',
      [...args, limit, offset],
    );

    return result.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<int> chiudiPrenotazioniSelezionate(List<int> ids) async {
    if (ids.isEmpty) return 0;

    final db = await _db;

    final placeholders = List.filled(ids.length, '?').join(',');

    return await db.rawUpdate('''
    UPDATE prenotazioni
    SET
      conferma = 1,
      aperto = 0,
      registro = 0
    WHERE id IN ($placeholders)
  ''', ids);
  }

  Future<int> apriPrenotazioniSelezionate(List<int> ids) async {
    if (ids.isEmpty) return 0;

    final db = await _db;

    final placeholders = List.filled(ids.length, '?').join(',');

    return await db.rawUpdate('''
    UPDATE prenotazioni
    SET
      conferma = 0,
      aperto = 1,
      registro = 0
    WHERE id IN ($placeholders)
  ''', ids);
  }

  void _validaCollegamentiPrenotazione(Map<String, dynamic> dati) {
    if (dati['discente_id'] == null) {
      throw Exception(
        'Seleziona un discente prima di salvare la prenotazione.',
      );
    }

    if (dati['impresa_id'] == null) {
      throw Exception(
        'Seleziona un\'impresa prima di salvare la prenotazione.',
      );
    }

    if (dati['corso_id'] == null) {
      throw Exception('Seleziona un corso prima di salvare la prenotazione.');
    }
  }

  Future<DocumentoWordContext?> getDocumentoWordContextByPrenotazioneId(
    int prenotazioneId,
  ) async {
    final db = await _db;

    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(d.nome, '') AS nome,
        COALESCE(d.cognome, '') AS cognome,
        COALESCE(d.codice_fiscale, '') AS codice_fiscale,
        COALESCE(d.luogo_nascita, '') AS luogo_nascita,
        COALESCE(d.data_nascita, '') AS data_nascita,
        COALESCE(c.denominazione, '') AS corso,
        COALESCE(p.prot, '') AS protocollo,
        COALESCE(p.data, '') AS data_corso,
        COALESCE(aula.denominazione, '') AS sede,
        COALESCE(aula.indirizzo, '') AS indirizzo_sede,
        COALESCE(aula.comune, '') AS comune_sede,
        COALESCE(doc.nome, '') AS docente_nome,
        COALESCE(doc.cognome, '') AS docente_cognome,
        COALESCE(doc.qualifica, '') AS docente_qualifica,
        COALESCE(i.intestazione, '') AS impresa
      FROM prenotazioni p
      LEFT JOIN discenti d
        ON d.id = p.discente_id
      LEFT JOIN imprese i
        ON i.id = p.impresa_id
      LEFT JOIN corsi c
        ON c.id = p.corso_id
      LEFT JOIN docenti doc
        ON doc.id = p.docente_id
      LEFT JOIN aule_sedi aula
        ON aula.id = p.aula_sede_id
      WHERE p.id = ?
      LIMIT 1
      ''',
      [prenotazioneId],
    );

    if (rows.isEmpty) {
      return null;
    }

    final row = rows.first;

    String testo(String campo) {
      return row[campo]?.toString().trim() ?? '';
    }

    return DocumentoWordContext(
      nome: testo('nome'),
      cognome: testo('cognome'),
      codiceFiscale: testo('codice_fiscale'),
      luogoNascita: testo('luogo_nascita'),
      dataNascita: testo('data_nascita'),
      corso: testo('corso'),
      protocollo: testo('protocollo'),
      dataCorso: testo('data_corso'),
      sede: testo('sede'),
      indirizzoSede: testo('indirizzo_sede'),
      comuneSede: testo('comune_sede'),
      docenteNome: testo('docente_nome'),
      docenteCognome: testo('docente_cognome'),
      docenteQualifica: testo('docente_qualifica'),
      impresa: testo('impresa'),
    );
  }

  Future<int> insertPrenotazione(Map<String, dynamic> dati) async {
    _validaCollegamentiPrenotazione(dati);

    final db = await _db;

    final id = await db.insert('prenotazioni', {
      'discente_id': dati['discente_id'],
      'impresa_id': dati['impresa_id'],
      'corso_id': dati['corso_id'],
      'docente_id': dati['docente_id'],
      'aula_sede_id': dati['aula_sede_id'],
      'ente_attestato_id': dati['ente_attestato_id'],
      'data': dati['data'],
      'prot': dati['prot'],
      'aperto': dati['aperto'] ?? 1,
      'conferma': dati['conferma'] ?? 0,
      'registro': dati['registro'] ?? 0,
      'updated_at': DateTime.now().toIso8601String(),
    });

    if ((dati['conferma'] ?? 0) == 1) {
      await confermaPrenotazioneWorkflow(id);
    }

    return id;
  }

  Future<void> updatePrenotazione(int id, Map<String, dynamic> dati) async {
    _validaCollegamentiPrenotazione(dati);

    final db = await _db;

    await db.update(
      'prenotazioni',
      {
        'discente_id': dati['discente_id'],
        'impresa_id': dati['impresa_id'],
        'corso_id': dati['corso_id'],
        'docente_id': dati['docente_id'],
        'aula_sede_id': dati['aula_sede_id'],
        'ente_attestato_id': dati['ente_attestato_id'],
        'data': dati['data'],
        'prot': dati['prot'],
        'aperto': dati['aperto'] ?? 1,
        'conferma': dati['conferma'] ?? 0,
        'registro': dati['registro'] ?? 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    if ((dati['conferma'] ?? 0) == 1) {
      await confermaPrenotazioneWorkflow(id);
    } else {
      await annullaConfermaPrenotazioneWorkflow(id);
    }
  }

  Future<void> deletePrenotazione(int id) async {
    final db = await _db;

    await db.delete('diario', where: 'prenotazione_id = ?', whereArgs: [id]);

    await db.delete('prenotazioni', where: 'id = ?', whereArgs: [id]);

    await aggiornaScadenzeDaDiario();
  }

  Future<void> deleteDiario(int id) async {
    final db = await _db;

    await db.delete('scadenze', where: 'diario_id = ?', whereArgs: [id]);

    await db.delete('diario', where: 'id = ?', whereArgs: [id]);

    await aggiornaScadenzeDaDiario();
  }

  Future<void> confermaPrenotazioneWorkflow(int prenotazioneId) async {
    final db = await _db;

    await db.transaction((txn) async {
      final prenotazioni = await txn.query(
        'prenotazioni',
        where: 'id = ?',
        whereArgs: [prenotazioneId],
        limit: 1,
      );

      if (prenotazioni.isEmpty) return;

      final p = prenotazioni.first;

      final esiste = await txn.query(
        'diario',
        where: 'prenotazione_id = ?',
        whereArgs: [prenotazioneId],
        limit: 1,
      );

      final dataCorso = p['data']?.toString();
      final corsoId = p['corso_id'];

      String? scadenza;

      if (dataCorso != null && dataCorso.isNotEmpty && corsoId != null) {
        final corso = await txn.query(
          'corsi',
          where: 'id = ?',
          whereArgs: [corsoId],
          limit: 1,
        );

        final validita = corso.isNotEmpty
            ? corso.first['validita_anni'] as int? ?? 0
            : 0;

        scadenza = _calcolaScadenza(dataCorso, validita);
      }

      final adesso = DateTime.now().toIso8601String();

      final datiDiario = {
        'prenotazione_id': prenotazioneId,
        'discente_id': p['discente_id'],
        'impresa_id': p['impresa_id'],
        'corso_id': p['corso_id'],
        'data': p['data'],
        'prot': p['prot'],
        'scadenza': scadenza,
        'updated_at': adesso,
      };

      final int diarioId;

      if (esiste.isEmpty) {
        diarioId = await txn.insert('diario', {
          ...datiDiario,
          'created_at': adesso,
        });
      } else {
        diarioId = esiste.first['id'] as int;

        await txn.update(
          'diario',
          datiDiario,
          where: 'id = ?',
          whereArgs: [diarioId],
        );
      }

      final datiScadenza = {
        'diario_id': diarioId,
        'discente_id': p['discente_id'],
        'impresa_id': p['impresa_id'],
        'corso_id': p['corso_id'],
        'data_corso': dataCorso,
        'data_scadenza': scadenza,
        'stato': _statoScadenza(scadenza),
        'updated_at': adesso,
      };

      final scadenzaEsistente = await txn.query(
        'scadenze',
        columns: ['id'],
        where: 'diario_id = ?',
        whereArgs: [diarioId],
        limit: 1,
      );

      if (scadenzaEsistente.isEmpty) {
        await txn.insert('scadenze', datiScadenza);
      } else {
        await txn.update(
          'scadenze',
          datiScadenza,
          where: 'diario_id = ?',
          whereArgs: [diarioId],
        );
      }
    });
  }

  Future<void> annullaConfermaPrenotazioneWorkflow(int prenotazioneId) async {
    final db = await _db;

    await db.transaction((txn) async {
      await txn.rawDelete(
        '''
        DELETE FROM scadenze
        WHERE diario_id IN (
          SELECT id
          FROM diario
          WHERE prenotazione_id = ?
        )
        ''',
        [prenotazioneId],
      );

      await txn.delete(
        'diario',
        where: 'prenotazione_id = ?',
        whereArgs: [prenotazioneId],
      );
    });
  }

  // =========================
  // DIARIO
  // =========================

  Future<List<Map<String, dynamic>>> caricaDiario({String ricerca = ''}) async {
    final db = await _db;
    final q = '%${ricerca.trim()}%';

    if (ricerca.trim().isEmpty) {
      return await db.rawQuery('''
        SELECT
          d.id,
          d.prenotazione_id,
          d.discente_id,
          d.impresa_id,
          d.corso_id,
          d.data,
          d.prot,
          COALESCE(
  NULLIF(TRIM(s.data_scadenza), ''),
  NULLIF(TRIM(d.scadenza), '')
) AS scadenza,
          d.da_fatturare,
          d.fattura,
          d.invio,
          d.rinnovo,
          d.pdf_attestato,

          dis.nome,
          dis.cognome,
          imp.intestazione AS impresa,
          c.denominazione AS corso

        FROM diario d
        LEFT JOIN discenti dis ON dis.id = d.discente_id
        LEFT JOIN imprese imp ON imp.id = d.impresa_id
        LEFT JOIN corsi c ON c.id = d.corso_id
        LEFT JOIN scadenze s ON s.diario_id = d.id
        ORDER BY d.id DESC
      ''');
    }

    return await db.rawQuery(
      '''
      SELECT
        d.id,
        d.prenotazione_id,
        d.discente_id,
        d.impresa_id,
        d.corso_id,
        d.data,
        d.prot,
        COALESCE(
  NULLIF(TRIM(s.data_scadenza), ''),
  NULLIF(TRIM(d.scadenza), '')
) AS scadenza,
        d.da_fatturare,
        d.fattura,
        d.invio,
        d.rinnovo,
        d.pdf_attestato,

        dis.nome,
        dis.cognome,
        imp.intestazione AS impresa,
        c.denominazione AS corso

      FROM diario d
      LEFT JOIN discenti dis ON dis.id = d.discente_id
      LEFT JOIN imprese imp ON imp.id = d.impresa_id
      LEFT JOIN corsi c ON c.id = d.corso_id
      LEFT JOIN scadenze s ON s.diario_id = d.id

      WHERE
        dis.nome LIKE ?
        OR dis.cognome LIKE ?
        OR imp.intestazione LIKE ?
        OR c.denominazione LIKE ?
        OR d.prot LIKE ?
        OR d.data LIKE ?

      ORDER BY d.id DESC
    ''',
      [q, q, q, q, q, q],
    );
  }

  Future<int> contaDiario({
    String ricerca = '',
    bool soloDaFatturare = false,
  }) async {
    final db = await _db;
    final whereParts = <String>[];
    final args = <Object?>[];

    final ricercaPulita = ricerca.trim();
    if (ricercaPulita.isNotEmpty) {
      final q = '%$ricercaPulita%';
      whereParts.add('''
        (
          dis.nome LIKE ?
          OR dis.cognome LIKE ?
          OR imp.intestazione LIKE ?
          OR c.denominazione LIKE ?
          OR d.prot LIKE ?
          OR d.data LIKE ?
          OR d.fattura LIKE ?
          OR d.scadenza LIKE ?
          OR s.data_scadenza LIKE ?
        )
      ''');

      args.addAll([q, q, q, q, q, q, q, q, q]);
    }

    if (soloDaFatturare) {
      whereParts.add('d.da_fatturare = 1');
    }

    final whereSql = whereParts.isEmpty
        ? ''
        : 'WHERE ${whereParts.join(' AND ')}';

    final result = await db.rawQuery('''
      SELECT COUNT(DISTINCT d.id)
      FROM diario d
      LEFT JOIN discenti dis ON dis.id = d.discente_id
      LEFT JOIN imprese imp ON imp.id = d.impresa_id
      LEFT JOIN corsi c ON c.id = d.corso_id
      LEFT JOIN scadenze s ON s.diario_id = d.id
      $whereSql
      ''', args);

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<Map<String, dynamic>>> caricaDiarioPaged({
    required int limit,
    required int offset,
    String ricerca = '',
    bool soloDaFatturare = false,
  }) async {
    final db = await _db;
    final whereParts = <String>[];
    final args = <Object?>[];

    final ricercaPulita = ricerca.trim();
    if (ricercaPulita.isNotEmpty) {
      final q = '%$ricercaPulita%';
      whereParts.add('''
        (
          dis.nome LIKE ?
          OR dis.cognome LIKE ?
          OR imp.intestazione LIKE ?
          OR c.denominazione LIKE ?
          OR d.prot LIKE ?
          OR d.data LIKE ?
          OR d.fattura LIKE ?
          OR d.scadenza LIKE ?
          OR s.data_scadenza LIKE ?
        )
      ''');

      args.addAll([q, q, q, q, q, q, q, q, q]);
    }

    if (soloDaFatturare) {
      whereParts.add('d.da_fatturare = 1');
    }

    final whereSql = whereParts.isEmpty
        ? ''
        : 'WHERE ${whereParts.join(' AND ')}';

    final result = await db.rawQuery(
      '''
      SELECT
        d.id,
        d.prenotazione_id,
        d.discente_id,
        d.impresa_id,
        d.corso_id,
        d.data,
        d.prot,
        COALESCE(
          NULLIF(TRIM(s.data_scadenza), ''),
          NULLIF(TRIM(d.scadenza), '')
        ) AS scadenza,
        d.da_fatturare,
        d.fattura,
        d.invio,
        d.rinnovo,
        d.pdf_attestato,

        dis.nome,
        dis.cognome,
        imp.intestazione AS impresa,
        c.denominazione AS corso

      FROM diario d
      LEFT JOIN discenti dis ON dis.id = d.discente_id
      LEFT JOIN imprese imp ON imp.id = d.impresa_id
      LEFT JOIN corsi c ON c.id = d.corso_id
      LEFT JOIN scadenze s ON s.diario_id = d.id

      $whereSql

      GROUP BY d.id
      ORDER BY d.id DESC
      LIMIT ? OFFSET ?
      ''',
      [...args, limit, offset],
    );

    return result.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<void> aggiornaDaFatturareDiario({
    required int id,
    required bool valore,
  }) async {
    final db = await _db;

    await db.update(
      'diario',
      {
        'da_fatturare': valore ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> aggiornaInvioDiario({
    required int idDiario,
    required int invio,
  }) async {
    final db = await _db;

    await db.update(
      'diario',
      {'invio': invio},
      where: 'id = ?',
      whereArgs: [idDiario],
    );
  }

  Future<void> aggiornaFatturaDiario({
    required int idDiario,
    required String fattura,
  }) async {
    final db = await _db;

    await db.update(
      'diario',
      {'fattura': fattura.trim()},
      where: 'id = ?',
      whereArgs: [idDiario],
    );
  }

  // =========================
  // SCADENZE
  // =========================

  Future<void> aggiornaScadenzeDaDiario() async {
    final db = await _db;

    await db.delete(
      'scadenze',
      where: '''
    discente_id IS NULL
    OR discente_id NOT IN (SELECT id FROM discenti)
    OR diario_id IS NULL
    OR diario_id NOT IN (SELECT id FROM diario)
  ''',
    );

    final diario = await db.rawQuery('''
      SELECT
        d.id,
        d.discente_id,
        d.impresa_id,
        d.corso_id,
        d.data,
        d.rinnovo,
        c.validita_anni
      FROM diario d
      LEFT JOIN corsi c ON c.id = d.corso_id
    ''');

    for (final riga in diario) {
      final dataCorso = riga['data']?.toString();
      final validitaAnni =
          int.tryParse(riga['validita_anni']?.toString() ?? '0') ?? 0;

      final dataScadenza = _calcolaScadenza(dataCorso, validitaAnni);
      final rinnovato = riga['rinnovo']?.toString() == '1';
      final stato = rinnovato ? 'RINNOVATO' : _statoScadenza(dataScadenza);

      final dati = {
        'diario_id': riga['id'],
        'discente_id': riga['discente_id'],
        'impresa_id': riga['impresa_id'],
        'corso_id': riga['corso_id'],
        'data_corso': dataCorso,
        'data_scadenza': dataScadenza,
        'stato': stato,
        'updated_at': DateTime.now().toIso8601String(),
      };

      final esiste = await db.query(
        'scadenze',
        where: 'diario_id = ?',
        whereArgs: [riga['id']],
      );

      if (esiste.isEmpty) {
        await db.insert('scadenze', dati);
      } else {
        await db.update(
          'scadenze',
          dati,
          where: 'diario_id = ?',
          whereArgs: [riga['id']],
        );
      }
    }
  }

  Future<List<Map<String, dynamic>>> caricaScadenze() async {
    final db = await _db;

    return await db.rawQuery('''
    SELECT
      s.id,
      s.diario_id,
      s.discente_id,
      s.impresa_id,
      s.corso_id,
      s.discente_id AS id_discente,
      s.impresa_id AS id_impresa,
      s.corso_id AS id_corso,
      s.data_corso,
      s.data_scadenza,
      s.stato,
      s.note,
      d.nome,
      d.cognome,
      d.nome || ' ' || d.cognome AS discente,
      i.intestazione AS impresa,
      c.denominazione AS corso,
      s.data_corso AS data,
      s.data_scadenza AS scadenza
    FROM scadenze s
    LEFT JOIN discenti d ON d.id = s.discente_id
    LEFT JOIN imprese i ON i.id = s.impresa_id
    LEFT JOIN corsi c ON c.id = s.corso_id
    ORDER BY
      CASE s.stato
        WHEN 'SCADUTO' THEN 1
        WHEN 'IN SCADENZA' THEN 2
        ELSE 3
      END,
      s.data_scadenza ASC
  ''');
  }

  Future<Map<String, int>> contaScadenzeRiepilogo() async {
    final db = await _db;

    final result = await db.rawQuery('''
      SELECT
        COUNT(*) AS totale,
        SUM(CASE WHEN stato = 'SCADUTO' THEN 1 ELSE 0 END) AS scadute,
        SUM(CASE WHEN stato = 'IN SCADENZA' THEN 1 ELSE 0 END) AS in_scadenza,
        SUM(CASE WHEN stato = 'VALIDO' THEN 1 ELSE 0 END) AS valide
      FROM scadenze
      ''');

    final row = result.isEmpty ? <String, Object?>{} : result.first;

    int valore(Object? value) {
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    return {
      'totale': valore(row['totale']),
      'scadute': valore(row['scadute']),
      'in_scadenza': valore(row['in_scadenza']),
      'valide': valore(row['valide']),
    };
  }

  Future<int> contaScadenzeFiltrate({
    String ricerca = '',
    String filtroStato = 'Tutte',
  }) async {
    final db = await _db;
    final whereParts = <String>[];
    final args = <Object?>[];

    switch (filtroStato) {
      case 'Scadute':
        whereParts.add("s.stato = 'SCADUTO'");
        break;
      case 'In scadenza':
        whereParts.add("s.stato = 'IN SCADENZA'");
        break;
      case 'Valide':
        whereParts.add("s.stato = 'VALIDO'");
        break;
    }

    final ricercaPulita = ricerca.trim();
    if (ricercaPulita.isNotEmpty) {
      final q = '%$ricercaPulita%';

      whereParts.add('''
        (
          d.nome LIKE ?
          OR d.cognome LIKE ?
          OR (COALESCE(d.cognome, '') || ' ' || COALESCE(d.nome, '')) LIKE ?
          OR (COALESCE(d.nome, '') || ' ' || COALESCE(d.cognome, '')) LIKE ?
          OR i.intestazione LIKE ?
          OR c.denominazione LIKE ?
          OR s.data_corso LIKE ?
          OR s.data_scadenza LIKE ?
          OR s.stato LIKE ?
        )
      ''');

      args.addAll([q, q, q, q, q, q, q, q, q]);
    }

    final whereSql = whereParts.isEmpty
        ? ''
        : 'WHERE ${whereParts.join(' AND ')}';

    final result = await db.rawQuery('''
      SELECT COUNT(*)
      FROM scadenze s
      LEFT JOIN discenti d ON d.id = s.discente_id
      LEFT JOIN imprese i ON i.id = s.impresa_id
      LEFT JOIN corsi c ON c.id = s.corso_id
      $whereSql
      ''', args);

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<Map<String, dynamic>>> caricaScadenzePaged({
    required int limit,
    required int offset,
    String ricerca = '',
    String filtroStato = 'Tutte',
  }) async {
    final db = await _db;
    final whereParts = <String>[];
    final args = <Object?>[];

    switch (filtroStato) {
      case 'Scadute':
        whereParts.add("s.stato = 'SCADUTO'");
        break;
      case 'In scadenza':
        whereParts.add("s.stato = 'IN SCADENZA'");
        break;
      case 'Valide':
        whereParts.add("s.stato = 'VALIDO'");
        break;
    }

    final ricercaPulita = ricerca.trim();
    if (ricercaPulita.isNotEmpty) {
      final q = '%$ricercaPulita%';

      whereParts.add('''
        (
          d.nome LIKE ?
          OR d.cognome LIKE ?
          OR (COALESCE(d.cognome, '') || ' ' || COALESCE(d.nome, '')) LIKE ?
          OR (COALESCE(d.nome, '') || ' ' || COALESCE(d.cognome, '')) LIKE ?
          OR i.intestazione LIKE ?
          OR c.denominazione LIKE ?
          OR s.data_corso LIKE ?
          OR s.data_scadenza LIKE ?
          OR s.stato LIKE ?
        )
      ''');

      args.addAll([q, q, q, q, q, q, q, q, q]);
    }

    final whereSql = whereParts.isEmpty
        ? ''
        : 'WHERE ${whereParts.join(' AND ')}';

    final result = await db.rawQuery(
      '''
      SELECT
        s.id,
        s.diario_id,
        s.discente_id,
        s.impresa_id,
        s.corso_id,
        s.discente_id AS id_discente,
        s.impresa_id AS id_impresa,
        s.corso_id AS id_corso,
        s.data_corso,
        s.data_scadenza,
        s.stato,
        s.note,
        d.nome,
        d.cognome,
        d.nome || ' ' || d.cognome AS discente,
        i.intestazione AS impresa,
        c.denominazione AS corso,
        s.data_corso AS data,
        s.data_scadenza AS scadenza
      FROM scadenze s
      LEFT JOIN discenti d ON d.id = s.discente_id
      LEFT JOIN imprese i ON i.id = s.impresa_id
      LEFT JOIN corsi c ON c.id = s.corso_id
      $whereSql
      ORDER BY
        CASE s.stato
          WHEN 'SCADUTO' THEN 1
          WHEN 'IN SCADENZA' THEN 2
          ELSE 3
        END,
        s.data_scadenza ASC
      LIMIT ? OFFSET ?
      ''',
      [...args, limit, offset],
    );

    return result.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<int> contaScaduti() async {
    final db = await _db;
    final result = await db.rawQuery(
      "SELECT COUNT(*) AS totale FROM scadenze WHERE stato = 'SCADUTO'",
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> contaInScadenza() async {
    final db = await _db;
    final result = await db.rawQuery(
      "SELECT COUNT(*) AS totale FROM scadenze WHERE stato = 'IN SCADENZA'",
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> contaValidi() async {
    final db = await _db;
    final result = await db.rawQuery(
      "SELECT COUNT(*) AS totale FROM scadenze WHERE stato = 'VALIDO'",
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> rinnovaCorso({
    required int idDiscente,
    required int idImpresa,
    required int idCorso,
    int? idDiarioOrigine,
  }) async {
    final db = await _db;
    final adesso = DateTime.now();
    final data = adesso.toIso8601String().substring(0, 10);
    final aggiornatoIl = adesso.toIso8601String();

    await db.transaction((txn) async {
      final corsoOrigine = await txn.query(
        'corsi',
        where: 'id = ?',
        whereArgs: [idCorso],
        limit: 1,
      );

      if (corsoOrigine.isEmpty) {
        throw StateError('Corso originale non trovato.');
      }

      final denominazioneOrigine =
          corsoOrigine.first['denominazione']?.toString().trim() ?? '';

      var idCorsoRinnovo = idCorso;

      if (denominazioneOrigine.isNotEmpty &&
          !denominazioneOrigine.toUpperCase().startsWith('AGG.')) {
        final denominazioneAggiornamento = 'AGG. $denominazioneOrigine'
            .toUpperCase();

        final corsoAggiornamento = await txn.query(
          'corsi',
          where: 'UPPER(TRIM(denominazione)) = ?',
          whereArgs: [denominazioneAggiornamento],
          limit: 1,
        );

        if (corsoAggiornamento.isNotEmpty) {
          idCorsoRinnovo =
              int.tryParse(corsoAggiornamento.first['id']?.toString() ?? '') ??
              idCorso;
        }
      }

      final corsoRinnovo = await txn.query(
        'corsi',
        where: 'id = ?',
        whereArgs: [idCorsoRinnovo],
        limit: 1,
      );

      if (corsoRinnovo.isEmpty) {
        throw StateError('Corso di rinnovo non trovato.');
      }

      final validita =
          int.tryParse(
            corsoRinnovo.first['validita_anni']?.toString() ?? '0',
          ) ??
          0;

      final scadenza = validita > 0
          ? DateTime(
              adesso.year + validita,
              adesso.month,
              adesso.day,
            ).toIso8601String().substring(0, 10)
          : null;

      final duplicato = await txn.query(
        'diario',
        where: '''
          discente_id = ?
          AND impresa_id = ?
          AND corso_id = ?
          AND data = ?
        ''',
        whereArgs: [idDiscente, idImpresa, idCorsoRinnovo, data],
        limit: 1,
      );

      if (duplicato.isEmpty) {
        await txn.insert('diario', {
          'discente_id': idDiscente,
          'impresa_id': idImpresa,
          'corso_id': idCorsoRinnovo,
          'data': data,
          'scadenza': scadenza,
          'da_fatturare': 0,
          'created_at': aggiornatoIl,
          'updated_at': aggiornatoIl,
        });
      }

      if (idDiarioOrigine != null) {
        await txn.update(
          'diario',
          {'rinnovo': 1, 'updated_at': aggiornatoIl},
          where: 'id = ? AND discente_id = ?',
          whereArgs: [idDiarioOrigine, idDiscente],
        );

        await txn.update(
          'scadenze',
          {'stato': 'RINNOVATO', 'updated_at': aggiornatoIl},
          where: 'diario_id = ?',
          whereArgs: [idDiarioOrigine],
        );
      }
    });

    await aggiornaScadenzeDaDiario();
  }

  Future<List<Map<String, dynamic>>> getStoricoDiscente(int discenteId) async {
    final db = await _db;

    return await db.rawQuery(
      '''
    SELECT
      d.id,
      d.data,
      d.prot,
      d.rinnovo,
      s.data_scadenza AS scadenza,
      s.stato AS stato_db,
      c.denominazione AS corso,
      c.durata_ore,
      c.validita_anni

    FROM diario d

    LEFT JOIN corsi c
      ON c.id = d.corso_id

    LEFT JOIN scadenze s
      ON s.diario_id = d.id

    WHERE d.discente_id = ?

    ORDER BY d.data DESC
  ''',
      [discenteId],
    );
  }

  // =========================
  // DASHBOARD KPI
  // =========================

  Future<Map<String, int>> caricaKpiDashboard() async {
    final db = await _db;

    Future<int> count(String sql) async {
      final result = await db.rawQuery(sql);
      return Sqflite.firstIntValue(result) ?? 0;
    }

    return {
      'prenotazioni': await count('SELECT COUNT(*) FROM prenotazioni'),
      'diario': await count('SELECT COUNT(*) FROM diario'),
      'scadenze': await count('SELECT COUNT(*) FROM scadenze'),
      'in_scadenza': await count(
        "SELECT COUNT(*) FROM scadenze WHERE stato = 'IN SCADENZA'",
      ),
      'scaduti': await count(
        "SELECT COUNT(*) FROM scadenze WHERE stato = 'SCADUTO'",
      ),
      'discenti': await count('SELECT COUNT(*) FROM discenti'),
      'imprese': await count('SELECT COUNT(*) FROM imprese'),
      'corsi': await count('SELECT COUNT(*) FROM corsi'),
      'da_fatturare': await count(
        'SELECT COUNT(*) FROM diario WHERE da_fatturare = 1',
      ),
    };
  }

  // =========================
  // HELPERS
  // =========================

  String? _calcolaScadenza(String? dataCorso, int? validitaAnni) {
    if (dataCorso == null || dataCorso.trim().isEmpty) return null;
    if (validitaAnni == null || validitaAnni <= 0) return null;

    DateTime? data;

    if (dataCorso.contains('/')) {
      final parti = dataCorso.split('/');
      if (parti.length == 3) {
        data = DateTime(
          int.parse(parti[2]),
          int.parse(parti[1]),
          int.parse(parti[0]),
        );
      }
    } else {
      data = DateTime.tryParse(dataCorso);
    }

    if (data == null) return null;

    final scadenza = DateTime(data.year + validitaAnni, data.month, data.day);

    return scadenza.toIso8601String().substring(0, 10);
  }

  String _statoScadenza(String? scadenza) {
    if (scadenza == null || scadenza.trim().isEmpty) return 'VALIDO';

    final dataScadenza = DateTime.tryParse(scadenza);
    if (dataScadenza == null) return 'VALIDO';

    final oggi = DateTime.now();
    final oggiPulito = DateTime(oggi.year, oggi.month, oggi.day);
    final scadenzaPulita = DateTime(
      dataScadenza.year,
      dataScadenza.month,
      dataScadenza.day,
    );

    final giorni = scadenzaPulita.difference(oggiPulito).inDays;

    if (giorni < 0) return 'SCADUTO';
    if (giorni <= 90) return 'IN SCADENZA';
    return 'VALIDO';
  }
  // =========================
  // KPI PRENOTAZIONI
  // =========================

  Future<int> contaPrenotazioniAperte() async {
    final db = await _db;

    final result = await db.rawQuery('''
      SELECT COUNT(*) AS totale
      FROM prenotazioni
      WHERE COALESCE(aperto, 0) = 1
        AND COALESCE(registro, 0) = 0
        AND COALESCE(conferma, 0) = 0
    ''');

    return result.first['totale'] as int? ?? 0;
  }

  Future<int> contaPrenotazioniChiuse() async {
    final db = await _db;

    final result = await db.rawQuery('''
      SELECT COUNT(*) AS totale
      FROM prenotazioni
      WHERE COALESCE(registro, 0) = 0
        AND COALESCE(conferma, 0) = 1
    ''');

    return result.first['totale'] as int? ?? 0;
  }

  Future<int> contaPrenotazioniTotali() async {
    final db = await _db;

    final result = await db.rawQuery('''
      SELECT COUNT(*) AS totale
      FROM prenotazioni
    ''');

    return result.first['totale'] as int? ?? 0;
  }

  Future<void> aggiornaStatoPrenotazione({
    required int id,
    required int aperto,
    required int registro,
    required int conferma,
  }) async {
    final db = await _db;

    await db.update(
      'prenotazioni',
      {'aperto': aperto, 'registro': registro, 'conferma': conferma},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
