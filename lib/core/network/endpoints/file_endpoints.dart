import '../../config/api_facade.dart';

/// File upload and download endpoints, rooted at the API host.
abstract final class FileEndpoints {
  static const String _root = '/api/files';

  /// Uploads one supporting document.
  static String get upload => ApiFacade.api('$_root/upload');

  /// Uploads two or more supporting documents at once.
  static String get uploadMultiple => ApiFacade.api('$_root/upload-multiple');

  /// Attachment URL on the middleware, e.g. `GET /api/files/att_123.pdf`.
  ///
  /// The API returns absolute URLs in `attachmentUrls`, but the host in those
  /// URLs is not always the host the app was built with. The downloader keeps
  /// only the file name and rebuilds the path here, so every download targets
  /// the configured middleware. The name is encoded because uploaded names may
  /// contain spaces or other reserved characters.
  static String download(String fileName) {
    final name = fileName.trim().split(RegExp(r'[/\\]')).last.trim();
    return ApiFacade.api('$_root/${Uri.encodeComponent(name)}');
  }
}
