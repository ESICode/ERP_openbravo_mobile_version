import 'overtime_request.dart';

/// A created overtime request together with the middleware's own response text.
///
/// The message is shown to the user instead of a frontend-invented sentence;
/// it is empty when the server did not send one.
class OvertimeCreateResult {
  const OvertimeCreateResult({required this.request, required this.message});

  final OvertimeRequest request;
  final String message;
}
