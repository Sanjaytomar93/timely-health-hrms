import 'package:timelay_health/features/admin/permissions/data/models/admin_permission_model.dart';

class AdminPermissionEndpoints {
  const AdminPermissionEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String allPermissions({required String month}) => Uri.parse(
    '$_base/permissions/all',
  ).replace(queryParameters: {'month': month}).toString();

  static String decision(String id, PermissionDecision action) =>
      '$_base/permissions/${action.name}/${Uri.encodeComponent(id)}';
}
