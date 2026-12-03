class OpTargetMatrixRowUi {
  const OpTargetMatrixRowUi({
    required this.month,
    this.clinicAmountLakhs = 0,
    this.clinicFootfall = 0,
    this.labAmountLakhs = 0,
    this.labFootfall = 0,
    this.clinicPharmAmountLakhs = 0,
    this.clinicPharmFootfall = 0,
    this.ivPharmAmountLakhs = 0,
    this.ivPharmFootfall = 0,
    this.isHighlighted = false,
  });

  final String month;
  final double clinicAmountLakhs;
  final int clinicFootfall;
  final double labAmountLakhs;
  final int labFootfall;
  final double clinicPharmAmountLakhs;
  final int clinicPharmFootfall;
  final double ivPharmAmountLakhs;
  final int ivPharmFootfall;
  final bool isHighlighted;

  // Total Pharmacy = Clinic Pharmacy + IV Pharmacy
  double get totalPharmAmountLakhs => clinicPharmAmountLakhs + ivPharmAmountLakhs;
  int get totalPharmFootfall => clinicPharmFootfall + ivPharmFootfall;

  // Total = Clinic + Lab + Total Pharmacy
  double get totalAmountLakhs =>
      clinicAmountLakhs + labAmountLakhs + totalPharmAmountLakhs;
  int get totalFootfall =>
      clinicFootfall + labFootfall + totalPharmFootfall;

  OpTargetMatrixRowUi copyWith({
    String? month,
    double? clinicAmountLakhs,
    int? clinicFootfall,
    double? labAmountLakhs,
    int? labFootfall,
    double? clinicPharmAmountLakhs,
    int? clinicPharmFootfall,
    double? ivPharmAmountLakhs,
    int? ivPharmFootfall,
    bool? isHighlighted,
  }) {
    return OpTargetMatrixRowUi(
      month: month ?? this.month,
      clinicAmountLakhs: clinicAmountLakhs ?? this.clinicAmountLakhs,
      clinicFootfall: clinicFootfall ?? this.clinicFootfall,
      labAmountLakhs: labAmountLakhs ?? this.labAmountLakhs,
      labFootfall: labFootfall ?? this.labFootfall,
      clinicPharmAmountLakhs:
          clinicPharmAmountLakhs ?? this.clinicPharmAmountLakhs,
      clinicPharmFootfall: clinicPharmFootfall ?? this.clinicPharmFootfall,
      ivPharmAmountLakhs: ivPharmAmountLakhs ?? this.ivPharmAmountLakhs,
      ivPharmFootfall: ivPharmFootfall ?? this.ivPharmFootfall,
      isHighlighted: isHighlighted ?? this.isHighlighted,
    );
  }
}
