import '../../domain/entities/employee_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_datasource.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({required ProfileRemoteDataSource remote})
    : _remote = remote;

  final ProfileRemoteDataSource _remote;

  @override
  Future<EmployeeProfile> me({EmployeeProfile? fallback}) async {
    final dto = await _remote.me();
    return dto.toEntity(fallback: fallback);
  }
}
