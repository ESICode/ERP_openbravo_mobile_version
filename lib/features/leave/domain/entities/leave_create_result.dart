import 'leave_request.dart';

/// A created leave request together with the middleware's own response text.
///
/// The message is shown to the user instead of a frontend-invented sentence;
/// it is empty when the server did not send one.
class LeaveCreateResult {
  const LeaveCreateResult({required this.request, required this.message});

  final LeaveRequest request;
  final String message;
}
