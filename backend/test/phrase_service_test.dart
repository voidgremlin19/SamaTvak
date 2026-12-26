import 'package:samatvak_backend/samatvak_backend.dart';
import 'package:test/test.dart';

void main() {
  final service = PhraseService();

  group('sanitizeProductName', () {
    test('removes markup, control characters and collapses whitespace', () {
      final sanitized = service.sanitizeProductName('  <b>Glow\n\tCream</b>  ');
      expect(sanitized, 'bGlow Cream/b');
      expect(sanitized, isNot(contains('<')));
      expect(sanitized, isNot(contains('>')));
      expect(sanitized, isNot(contains('\n')));
      expect(sanitized, isNot(contains('  ')));
    });

    test('truncates to 40 characters and falls back when empty', () {
      final long = service.sanitizeProductName('A' * 80);
      expect(long.length, 40);
      expect(service.sanitizeProductName('<>"\n`\\'), 'This product');
    });
  });

  group('generate', () {
    test('returns a deterministic fallback line per call', () {
      final result = service.generate({
        'cycle': {
          'cycleDay': 20,
          'cycleLength': 28,
          'phase': 'luteal',
          'confidence': 'high',
        },
        'flare': {
          'inWindow': true,
          'warnToday': false,
          'flareOffset': 9,
          'confidence': 'high',
        },
        'calls': [
          {
            'productId': 'p-1',
            'productName': 'Retinoid',
            'action': 'pause',
            'reasonCode': 'high_redness',
            'numbers': {
              'rednessZ': 2.1,
              'zonesAboveRedness': 2,
            },
          },
        ],
      });
      expect(result['source'], 'fallback');
      final lines = result['lines'] as List;
      expect(lines, hasLength(1));
      final line = lines.first as Map;
      expect(line['productId'], 'p-1');
      expect(line['action'], 'pause');
      expect(line['reasonCode'], 'high_redness');
      expect(line['text'], contains('Retinoid: pause tonight'));
      expect((line['text'] as String).length, lessThanOrEqualTo(140));
      expect(
          service.generate({
            'calls': [
              {
                'productId': 'p-1',
                'productName': 'Retinoid',
                'action': 'use_',
                'reasonCode': 'default',
              },
            ],
          })['lines'],
          isNotEmpty);
    });

    test('accepts null optional cycle/flare values', () {
      final result = service.generate({
        'cycle': {'phase': null, 'confidence': null},
        'flare': {'flareOffset': null, 'confidence': null},
        'phase': null,
        'calls': const [],
      });
      expect(result['lines'], isEmpty);
    });

    test('sanitizes and bounds every output line', () {
      final result = service.generate({
        'calls': [
          {
            'productId': 'p-1',
            'productName': 'X' * 120,
            'action': 'use',
            'reasonCode': 'period_barrier',
          },
          {
            'productId': 'p-2',
            'productName': '<script>\nbad</script>',
            'action': 'swap',
            'reasonCode': 'unknown_code',
          },
        ],
      });
      final lines = result['lines'] as List;
      for (final raw in lines) {
        final line = raw as Map;
        final text = line['text'] as String;
        expect(text.length, lessThanOrEqualTo(kPhraseMaxLineLength));
        expect(text, isNot(contains('<')));
        expect(text, isNot(contains('>')));
        expect(text, isNot(contains('\n')));
      }
      expect(
        (lines.last as Map)['text'],
        startsWith('script bad/script: swap for a gentler option'),
      );
    });

    test('rejects invalid call payloads', () {
      expect(
        () => service.generate({'calls': 'not-a-list'}),
        throwsA(isA<ApiException>()),
      );
      expect(
        () => service.generate({
          'calls': List.filled(25, {
            'productId': 'p-1',
            'productName': 'X',
            'action': 'use',
            'reasonCode': 'default',
          }),
        }),
        throwsA(isA<ApiException>()),
      );
      expect(
        () => service.generate({
          'calls': [
            {
              'productId': '../evil',
              'productName': 'X',
              'action': 'use',
              'reasonCode': 'default',
            },
          ],
        }),
        throwsA(isA<ApiException>()),
      );
      expect(
        () => service.generate({
          'cycle': {'phase': 'invalid'},
          'calls': const [],
        }),
        throwsA(isA<ApiException>()),
      );
      expect(
        () => service.generate({
          'calls': [
            {
              'productId': 'p-1',
              'productName': 'X',
              'action': 'use',
              'reasonCode': 'default',
              'numbers': {
                'nested': {'not': 'allowed'},
              },
            },
          ],
        }),
        throwsA(isA<ApiException>()),
      );
    });
  });
}
