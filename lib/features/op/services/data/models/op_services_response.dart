class OpServicesResponse {
  const OpServicesResponse({required this.services});

  final List<Map<String, dynamic>> services;

  factory OpServicesResponse.fromJson(Map<String, dynamic> json) {
    final raw =
        json['services'] ?? (json['data'] is List ? json['data'] : null);
    final services = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    return OpServicesResponse(services: services);
  }
}
