class OpServicesEndpoints {
  const OpServicesEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String allServices() => '$_base/services/allservices';

  static String addService() => '$_base/services/addservice';

  static String updateService(String id) => '$_base/services/updateservice/$id';

  static String deleteService(String id) => '$_base/services/deleteservice/$id';
}
