class AdminShiftEndpoints {
  const AdminShiftEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static const String assignments = '$_base/shifts/assignments';
  static const String assign = '$_base/shifts/assign';
  static const String create = '$_base/shifts/create';
  static const String workspaceData = '$_base/shifts/workspace-data';
  static String master(String id) => '$_base/shifts/master/$id';
}
