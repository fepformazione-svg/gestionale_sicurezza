/// Normalizzazione rigorosa delle date per PREN010.
///
/// Accetta esclusivamente i formati dd/MM/yyyy e yyyy-MM-dd.
/// Non modifica i dati originali memorizzati nel database.
class DichiarazionePrenotazioneData {
  DichiarazionePrenotazioneData._();

  static final RegExp _formatoItaliano = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$');

  static final RegExp _formatoIso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  static String normalizza(String valore) {
    final testo = valore.trim();

    final italiano = _formatoItaliano.firstMatch(testo);
    final iso = _formatoIso.firstMatch(testo);

    late final int anno;
    late final int mese;
    late final int giorno;

    if (italiano != null) {
      giorno = int.parse(italiano.group(1)!);
      mese = int.parse(italiano.group(2)!);
      anno = int.parse(italiano.group(3)!);
    } else if (iso != null) {
      anno = int.parse(iso.group(1)!);
      mese = int.parse(iso.group(2)!);
      giorno = int.parse(iso.group(3)!);
    } else {
      throw FormatException('Formato della data non valido.', valore);
    }

    if (anno < 1 ||
        anno > 9999 ||
        mese < 1 ||
        mese > 12 ||
        giorno < 1 ||
        giorno > 31) {
      throw FormatException('Data non valida.', valore);
    }

    final data = DateTime.utc(anno, mese, giorno);

    // DateTime normalizza automaticamente le date impossibili.
    // Il confronto impedisce di accettare tali conversioni.
    if (data.year != anno || data.month != mese || data.day != giorno) {
      throw FormatException('Data inesistente nel calendario.', valore);
    }

    final a = anno.toString().padLeft(4, '0');
    final m = mese.toString().padLeft(2, '0');
    final g = giorno.toString().padLeft(2, '0');

    return '$a-$m-$g';
  }
}
