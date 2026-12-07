import 'package:flutter_test/flutter_test.dart';
import 'package:gestionale_sicurezza/services/lan_app_bootstrap.dart';
import 'package:gestionale_sicurezza/services/lan_client_configuration.dart';

void main() {
  group('NET015 - avvio LAN fail-closed', () {
    test('nessuna variabile LAN consente modalita locale', () {
      expect(LanAppBootstrap.fromEnvironment(const {}), isNull);
    });

    final configurazioniErrate = <String, Map<String, String>>{
      'solo URL': {
        LanClientConfiguration.urlEnvironmentVariable:
            'https://FEP:8766',
      },
      'solo token': {
        LanClientConfiguration.tokenEnvironmentVariable:
            'token-di-test',
      },
      'URL non valido': {
        LanClientConfiguration.urlEnvironmentVariable:
            'indirizzo-non-valido',
        LanClientConfiguration.tokenEnvironmentVariable:
            'token-di-test',
      },
      'token vuoto': {
        LanClientConfiguration.urlEnvironmentVariable:
            'https://FEP:8766',
        LanClientConfiguration.tokenEnvironmentVariable: '',
      },
    };

    for (final scenario in configurazioniErrate.entries) {
      test('${scenario.key} blocca avvio LAN', () {
        expect(
          () => LanAppBootstrap.fromEnvironment(scenario.value),
          throwsArgumentError,
        );
      });
    }
  });
}