class OpDoctorsResponse {
  const OpDoctorsResponse({
    required this.doctors,
    required this.total,
  });

  final List<Map<String, dynamic>> doctors;
  final int total;

  factory OpDoctorsResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    final doctors = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    final pagination = json['pagination'];
    final total = pagination is Map ? pagination['total'] : null;
    return OpDoctorsResponse(
      doctors: doctors,
      total: total is num ? total.toInt() : doctors.length,
    );
  }
}
