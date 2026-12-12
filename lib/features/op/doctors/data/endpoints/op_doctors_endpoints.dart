class OpDoctorsEndpoints {
  const OpDoctorsEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String getAllDoctors({int page = 1, int limit = 100}) {
    return Uri.parse('$_base/doctors/getalldoctors')
        .replace(
          queryParameters: {
            'page': '$page',
            'limit': '$limit',
          },
        )
        .toString();
  }

  /// Add Customer — Select Doctor (OP only)
  static String getAllDoctorsForOp({int page = 1, int limit = 100}) {
    return Uri.parse('$_base/doctors/getalldoctorsforop')
        .replace(
          queryParameters: {
            'page': '$page',
            'limit': '$limit',
          },
        )
        .toString();
  }

  static String addDoctor() => '$_base/doctors/adddoctor';

  static String updateDoctor(String id) => '$_base/doctors/updatedoctor/$id';

  static String deleteDoctor(String id) => '$_base/doctors/deletedoctor/$id';
}
