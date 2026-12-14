import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/services/file_opener.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(FileOpener.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('sends the saved location and MIME type to the platform', () async {
    MethodCall? received;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      return true;
    });

    final opened = await const FileOpener().open(
      location: 'content://downloads/att_1.pdf',
      extension: 'PDF',
    );

    expect(opened, isTrue);
    expect(received?.method, 'open');
    expect(received?.arguments, {
      'uri': 'content://downloads/att_1.pdf',
      'mimeType': 'application/pdf',
    });
  });

  test('returns false when the platform reports no viewer', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => false);

    expect(
      await const FileOpener().open(location: 'content://x', extension: 'bin'),
      isFalse,
    );
  });

  test('returns false when the platform throws', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => throw PlatformException(code: 'open_failed'),
    );

    expect(
      await const FileOpener().open(location: 'content://x', extension: 'pdf'),
      isFalse,
    );
  });

  test('maps common extensions to MIME types', () {
    expect(FileOpener.mimeTypeFor('pdf'), 'application/pdf');
    expect(FileOpener.mimeTypeFor('JPG'), 'image/jpeg');
    expect(FileOpener.mimeTypeFor('docx'), contains('wordprocessingml'));
    expect(FileOpener.mimeTypeFor('unknown'), '*/*');
  });
}
