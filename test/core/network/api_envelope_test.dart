import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/network/api_envelope.dart';

void main() {
  group('ApiEnvelope.dataRows', () {
    test('returns every object in a list', () {
      const envelope = ApiEnvelope(
        status: 'SUCCESS',
        data: [
          {'id': 'a'},
          {'id': 'b'},
        ],
      );

      expect(envelope.dataRows.map((row) => row['id']), ['a', 'b']);
    });

    test('ignores non-object entries in a list', () {
      const envelope = ApiEnvelope(
        status: 'SUCCESS',
        data: [
          {'id': 'a'},
          null,
          'broken',
        ],
      );

      expect(envelope.dataRows, hasLength(1));
      expect(envelope.dataRows.single['id'], 'a');
    });

    test('treats an empty object as no rows', () {
      const envelope = ApiEnvelope(
        status: 'SUCCESS',
        data: <String, dynamic>{},
      );

      expect(envelope.dataRows, isEmpty);
    });

    test('treats a pagination wrapper as no rows', () {
      const envelope = ApiEnvelope(
        status: 'SUCCESS',
        data: {'content': <Object>[], 'totalElements': 0},
      );

      expect(envelope.dataRows, isEmpty);
    });

    test('treats a single object as no rows', () {
      const envelope = ApiEnvelope(status: 'SUCCESS', data: {'id': 'one'});

      expect(envelope.dataRows, isEmpty);
    });
  });

  group('ApiEnvelope.dataItem', () {
    test('returns a single object payload', () {
      const envelope = ApiEnvelope(status: 'SUCCESS', data: {'id': 'one'});

      expect(envelope.dataItem?['id'], 'one');
    });

    test('unwraps a one-element list from older middleware', () {
      const envelope = ApiEnvelope(
        status: 'SUCCESS',
        data: [
          {'id': 'one'},
        ],
      );

      expect(envelope.dataItem?['id'], 'one');
    });

    test('returns null for an empty or multi-row list', () {
      expect(
        const ApiEnvelope(status: 'SUCCESS', data: <Object>[]).dataItem,
        isNull,
      );
      expect(
        const ApiEnvelope(
          status: 'SUCCESS',
          data: [
            {'id': 'one'},
            {'id': 'two'},
          ],
        ).dataItem,
        isNull,
      );
    });

    test('returns null for a list endpoint payload', () {
      expect(
        const ApiEnvelope(status: 'SUCCESS', data: 'raw').dataItem,
        isNull,
      );
    });
  });
}
