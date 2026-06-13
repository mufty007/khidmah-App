enum UserRole { superAdmin, admin, coordinator, volunteer }

class UserRoleData {
  const UserRoleData({
    required this.role,
    required this.isSuperAdmin,
    required this.isAdmin,
    required this.isCoordinator,
    required this.isVolunteer,
    required this.organizationId,
    required this.departmentId,
  });

  final UserRole? role;
  final bool isSuperAdmin;
  final bool isAdmin;
  final bool isCoordinator;
  final bool isVolunteer;
  final String? organizationId;
  final String? departmentId;

  static const empty = UserRoleData(
    role: null,
    isSuperAdmin: false,
    isAdmin: false,
    isCoordinator: false,
    isVolunteer: false,
    organizationId: null,
    departmentId: null,
  );

  bool get canAccessVolunteerApp =>
      isSuperAdmin || isAdmin || isCoordinator || isVolunteer || role == null;
}
