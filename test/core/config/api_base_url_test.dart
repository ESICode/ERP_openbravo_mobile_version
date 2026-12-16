import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/config/api_base_url.dart';
import 'package:hr_app/core/config/env.dart';

void main() {
  group('Env', () {
    test('falls back to the built-in middleware address', () {
      expect(Env.defaultApiBaseUrl, 'http://192.168.242.47:8081');
      expect(Env.apiBaseUrl, Env.defaultApiBaseUrl);
    });
  });

  group('buildApiBaseUrl', () {
    test('uses the full override when present', () {
      expect(
        buildApiBaseUrl(
          override: 'https://api.example.com/mw',
          scheme: 'http',
          host: '10.0.0.2',
          port: '9000',
        ),
        'https://api.example.com/mw',
      );
    });

    test('composes the URL from scheme, host and port', () {
      expect(
        buildApiBaseUrl(
          override: '',
          scheme: 'https',
          host: '10.0.0.2',
          port: '9000',
        ),
        'https://10.0.0.2:9000',
      );
    });

    test('defaults the scheme to http and omits an empty port', () {
      expect(
        buildApiBaseUrl(override: '', scheme: '', host: '10.0.0.2', port: ''),
        'http://10.0.0.2',
      );
    });

    test('returns an empty string when nothing is configured', () {
      expect(
        buildApiBaseUrl(override: '', scheme: '', host: '', port: ''),
        isEmpty,
      );
    });

    test('strips trailing slashes from the override', () {
      expect(
        buildApiBaseUrl(
          override: 'http://10.0.0.2:8081//',
          scheme: '',
          host: '',
          port: '',
        ),
        'http://10.0.0.2:8081',
      );
    });
  });

  group('stripTrailingSlashes', () {
    test('trims spaces and every trailing slash', () {
      expect(
        stripTrailingSlashes('  https://erp.example.com/btv// '),
        'https://erp.example.com/btv',
      );
    });

    test('leaves a bare scheme intact', () {
      expect(stripTrailingSlashes('https://'), 'https://');
    });

    test('leaves a value without slashes unchanged', () {
      expect(
        stripTrailingSlashes('https://erp.example.com'),
        'https://erp.example.com',
      );
    });
  });
}
