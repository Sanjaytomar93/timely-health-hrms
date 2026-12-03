import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:timelay_health/features/op/revenue/data/models/op_revenue_targets_api_response.dart';
import 'package:timelay_health/features/op/revenue/data/repositories/op_revenue_targets_repository.dart';

void main() {
  const jsonString = '''
{
    "success": true,
    "targets": [
        {
            "_id": "6aedae3c36e9ab64699a6ba8",
            "category": "clinic",
            "month": 11,
            "year": 2026,
            "amount": 200000,
            "footFall": 700
        },
        {
            "_id": "6aedae3c36e9ab64699a6ba9",
            "category": "lab",
            "month": 11,
            "year": 2026,
            "amount": 400000,
            "footFall": 1000
        },
        {
            "_id": "6aedae3c36e9ab64699a6baa",
            "category": "clinicPharmacy",
            "year": 2026,
            "month": 11,
            "amount": 100000,
            "footFall": 200
        },
        {
            "_id": "6aedae3c36e9ab64699a6bab",
            "category": "wPharmacy",
            "year": 2026,
            "month": 11,
            "amount": 100000,
            "footFall": 100
        },
        {
            "_id": "6aedae3c36e9ab64699a6bac",
            "month": 11,
            "category": "retailPharmacy",
            "year": 2026,
            "amount": 200000,
            "footFall": 300
        },
        {
            "_id": "6aedae7136e9ab64699a6bb4",
            "category": "clinic",
            "month": 10,
            "year": 2026,
            "amount": 100000,
            "footFall": 200
        },
        {
            "_id": "6aedae7136e9ab64699a6bb5",
            "month": 10,
            "category": "lab",
            "year": 2026,
            "amount": 300000,
            "footFall": 200
        },
        {
            "_id": "6aedae7136e9ab64699a6bb6",
            "category": "clinicPharmacy",
            "month": 10,
            "year": 2026,
            "amount": 100000,
            "footFall": 200
        },
        {
            "_id": "6aedae7136e9ab64699a6bb7",
            "month": 10,
            "year": 2026,
            "category": "retailPharmacy",
            "amount": 100000,
            "footFall": 200
        }
    ],
    "count": 9
}
''';

  test('Parses revenue targets API response and calculates range targets correctly', () {
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    final response = OpRevenueTargetsApiResponse.fromJson(decoded);

    expect(response.success, isTrue);
    expect(response.targets.length, equals(9));

    final repo = OpRevenueTargetsRepository.instance;
    repo.updateFromApi(response.targets);

    // Test October 2026 (full month: 2026-10-01 to 2026-10-31)
    final octTargets = repo.getTargetsForRange(
      DateTime(2026, 10, 1),
      DateTime(2026, 10, 31),
    );

    expect(octTargets.clinicTarget.round(), equals(100000));
    expect(octTargets.clinicFootfall, equals(200));
    expect(octTargets.labTarget.round(), equals(300000));
    expect(octTargets.labFootfall, equals(200));
    expect(octTargets.cpTarget.round(), equals(100000));
    expect(octTargets.tpTarget.round(), equals(100000));
    expect(octTargets.grandTarget.round(), equals(500000)); // 1L + 3L + 1L = 5L
    expect(octTargets.grandFootfall, equals(600)); // 200 + 200 + 200 = 600

    // Test November 2026 (full month: 2026-11-01 to 2026-11-30)
    final novTargets = repo.getTargetsForRange(
      DateTime(2026, 11, 1),
      DateTime(2026, 11, 30),
    );

    expect(novTargets.clinicTarget.round(), equals(200000));
    expect(novTargets.clinicFootfall, equals(700));
    expect(novTargets.labTarget.round(), equals(400000));
    expect(novTargets.labFootfall, equals(1000));
    expect(novTargets.cpTarget.round(), equals(100000));
    expect(novTargets.tpTarget.round(), equals(200000));
    expect(novTargets.grandTarget.round(), equals(800000)); // 2L + 4L + 2L = 8L
    expect(novTargets.grandFootfall, equals(2000)); // 700 + 1000 + 300 = 2000
  });
}
