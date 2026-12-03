import 'package:flutter/material.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';

class OpServiceUi {
  const OpServiceUi({
    required this.id,
    required this.name,
    required this.price,
    required this.createdAt,
    this.description = '',
    this.category = 'Clinical Item',
    this.isActive = true,
    this.avatarColor = OpColors.blue,
  });

  final String id;
  final String name;
  final int price;
  final String createdAt;
  final String description;
  final String category;
  final bool isActive;
  final Color avatarColor;

  String get priceLabel => '₹ $price';
  String get initial =>
      name.trim().isEmpty ? 'S' : name.trim()[0].toUpperCase();
  String get descriptionLabel =>
      description.trim().isEmpty ? 'No description provided' : description;

  factory OpServiceUi.fromJson(Map<String, dynamic> json) {
    final map = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : (json['data'] is Map
            ? Map<String, dynamic>.from(json['data'] as Map)
            : json);
    final id = _str(map, '_id').isNotEmpty ? _str(map, '_id') : _str(map, 'id');
    return OpServiceUi(
      id: id,
      name: _str(map, 'name', fallback: 'Unnamed Service'),
      price: _num(map['price']),
      createdAt: _formatDate(_str(map, 'createdAt')),
      description: _str(map, 'description'),
      category: _str(map, 'category', fallback: 'Clinical Item'),
      isActive: map['isActive'] != false,
      avatarColor: _avatarColor(id),
    );
  }

  OpServiceUi copyWith({
    String? name,
    int? price,
    String? description,
    String? createdAt,
    String? category,
    bool? isActive,
  }) {
    return OpServiceUi(
      id: id,
      name: name ?? this.name,
      price: price ?? this.price,
      createdAt: createdAt ?? this.createdAt,
      description: description ?? this.description,
      category: category ?? this.category,
      isActive: isActive ?? this.isActive,
      avatarColor: avatarColor,
    );
  }
}

class OpServicesUi {
  const OpServicesUi({required this.services});

  final List<OpServiceUi> services;

  static OpServicesUi get demo => const OpServicesUi(services: []);
}

String _str(Map<String, dynamic> json, String key, {String fallback = ''}) {
  final value = json[key]?.toString().trim();
  return value == null || value.isEmpty ? fallback : value;
}

int _num(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

String _formatDate(String raw) {
  final parsed = DateTime.tryParse(raw)?.toLocal();
  if (parsed == null) {
    if (raw.isNotEmpty) return raw;
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${now.day.toString().padLeft(2, '0')} '
        '${months[now.month - 1]} ${now.year}';
  }
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${parsed.day.toString().padLeft(2, '0')} '
      '${months[parsed.month - 1]} ${parsed.year}';
}

Color _avatarColor(String id) {
  const colors = [
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFF10B981),
    Color(0xFF06B6D4),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF6366F1),
    Color(0xFF14B8A6),
    Color(0xFFF97316),
    Color(0xFF0EA5E9),
  ];
  return colors[id.hashCode.abs() % colors.length];
}
