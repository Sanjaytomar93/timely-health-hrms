class OpCustomerContact {
  const OpCustomerContact(this.json);

  final Map<String, dynamic> json;
}

class OpCustomerContactStats {
  const OpCustomerContactStats({
    this.total = 0,
    this.active = 0,
    this.inactive = 0,
  });

  final int total;
  final int active;
  final int inactive;

  factory OpCustomerContactStats.fromJson(Map<String, dynamic>? json) {
    int number(dynamic value) => value is num ? value.toInt() : 0;
    return OpCustomerContactStats(
      total: number(json?['total']),
      active: number(json?['active']),
      inactive: number(json?['inactive']),
    );
  }
}

class OpCustomerContactsResponse {
  const OpCustomerContactsResponse({
    required this.contacts,
    required this.stats,
    required this.total,
  });

  final List<OpCustomerContact> contacts;
  final OpCustomerContactStats stats;
  final int total;

  factory OpCustomerContactsResponse.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final contacts = rawData is List
        ? rawData
              .whereType<Map>()
              .map((item) => OpCustomerContact(Map<String, dynamic>.from(item)))
              .toList()
        : const <OpCustomerContact>[];
    final pagination = json['pagination'];
    final paginationMap = pagination is Map<String, dynamic>
        ? pagination
        : null;
    final total = paginationMap?['total'];

    return OpCustomerContactsResponse(
      contacts: contacts,
      stats: OpCustomerContactStats.fromJson(
        json['stats'] is Map<String, dynamic>
            ? json['stats'] as Map<String, dynamic>
            : null,
      ),
      total: total is num ? total.toInt() : contacts.length,
    );
  }
}
