import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/data/models/user_role_data.dart';

class UserRoleRepository {
  UserRoleRepository(this._client);

  final SupabaseClient _client;

  Future<UserRoleData> fetchRole() async {
    final user = _client.auth.currentUser;
    if (user == null) return UserRoleData.empty;

    final response = await _client
        .from('user_roles')
        .select('role, organization_id, department_id')
        .eq('user_id', user.id);

    final roles = List<Map<String, dynamic>>.from(response as List);
    if (roles.isEmpty) {
      return const UserRoleData(
        role: UserRole.volunteer,
        isSuperAdmin: false,
        isAdmin: false,
        isCoordinator: false,
        isVolunteer: true,
        organizationId: null,
        departmentId: null,
      );
    }

    final roleList = roles.map((r) => r['role'] as String).toList();
    final isSuperAdmin = roleList.contains('super_admin');
    final isAdmin = roleList.contains('admin');
    final isCoordinator = roleList.contains('coordinator');

    UserRole primaryRole = UserRole.volunteer;
    if (isSuperAdmin) {
      primaryRole = UserRole.superAdmin;
    } else if (isAdmin) {
      primaryRole = UserRole.admin;
    } else if (isCoordinator) {
      primaryRole = UserRole.coordinator;
    }

    Map<String, dynamic>? adminRole;
    Map<String, dynamic>? coordRole;
    for (final r in roles) {
      final role = r['role'] as String?;
      if (role == 'admin' || role == 'super_admin') adminRole = r;
      if (role == 'coordinator') coordRole = r;
    }

    return UserRoleData(
      role: primaryRole,
      isSuperAdmin: isSuperAdmin,
      isAdmin: isSuperAdmin || isAdmin,
      isCoordinator: !isSuperAdmin && !isAdmin && isCoordinator,
      isVolunteer:
          roleList.contains('volunteer') ||
          (!isSuperAdmin && !isAdmin && !isCoordinator),
      organizationId:
          adminRole?['organization_id'] as String? ??
          coordRole?['organization_id'] as String?,
      departmentId: coordRole?['department_id'] as String?,
    );
  }
}
