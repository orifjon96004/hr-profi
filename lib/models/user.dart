class AppUser {
  const AppUser({
    required this.id,
    required this.login,
    required this.fullName,
    required this.phone,
    required this.locale,
    required this.mustChangePassword,
    required this.roleKey,
    required this.roleNameUz,
    required this.permissions,
  });

  final int id;
  final String login;
  final String fullName;
  final String? phone;
  final String locale;
  final bool mustChangePassword;
  final String roleKey;
  final String roleNameUz;
  final Set<String> permissions;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final role = (json['role'] as Map?)?.cast<String, dynamic>() ?? {};
    final perms = (json['permissions'] as List?)?.map((e) => '$e').toSet() ?? {};
    return AppUser(
      id: json['id'] as int,
      login: '${json['login']}',
      fullName: '${json['full_name']}',
      phone: json['phone'] as String?,
      locale: '${json['locale'] ?? 'uz'}',
      mustChangePassword: json['must_change_password'] == true,
      roleKey: '${role['key'] ?? ''}',
      roleNameUz: '${role['name_uz'] ?? role['key'] ?? ''}',
      permissions: perms,
    );
  }

  bool can(String permission) {
    if (permissions.contains('*') || permissions.contains(permission)) return true;
    final parts = permission.split('.');
    for (var i = parts.length - 1; i > 0; i--) {
      final wild = '${parts.take(i).join('.')}.*';
      if (permissions.contains(wild)) return true;
    }
    return permissions.contains('*.*');
  }

  bool get canMobileOwn => can('mobile.own');
  bool get canMobileRead => can('mobile.read') || can('mobile.manage');
}
