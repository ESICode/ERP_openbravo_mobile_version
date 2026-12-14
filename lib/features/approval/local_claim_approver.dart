import '../../features/auth/domain/entities/auth_session.dart';

/// The HR account allowed to process local medical/reimbursement claims.
const String localClaimApproverAccount = 'haras@test.com';

/// Whether [session] may approve the local SQLite claim modules.
///
/// These modules have no backend, so only this seeded HR account sees their
/// queues. Everyone else sees an empty queue.
bool isLocalClaimApprover(AuthSession? session) {
  final email = session?.email?.trim().toLowerCase();
  if (email == localClaimApproverAccount) return true;

  final username = session?.username.trim().toLowerCase();
  return username == localClaimApproverAccount || username == 'haras';
}
