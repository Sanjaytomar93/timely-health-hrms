import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/walkin/data/datasources/op_walkin_remote_datasource.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_walkin_ui.dart';

Future<OpWalkinPatientUi?> showOpVitalsSheet({
  required BuildContext context,
  required OpWalkinPatientUi patient,
  OpWalkinRemoteDataSource? dataSource,
}) {
  return showModalBottomSheet<OpWalkinPatientUi>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (_) => OpVitalsSheet(
      patient: patient,
      dataSource: dataSource ?? OpWalkinRemoteDataSource(),
    ),
  );
}

class OpVitalsSheet extends StatefulWidget {
  const OpVitalsSheet({
    super.key,
    required this.patient,
    required this.dataSource,
  });

  final OpWalkinPatientUi patient;
  final OpWalkinRemoteDataSource dataSource;

  @override
  State<OpVitalsSheet> createState() => _OpVitalsSheetState();
}

class _OpVitalsSheetState extends State<OpVitalsSheet> {
  late final TextEditingController _temp;
  late final TextEditingController _bp;
  late final TextEditingController _pulse;
  late final TextEditingController _weight;
  late final TextEditingController _glucose;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final b = widget.patient.bookingData;
    _temp = TextEditingController(text: '${b['vitalsTemp'] ?? ''}');
    _bp = TextEditingController(text: '${b['vitalsBp'] ?? ''}');
    _pulse = TextEditingController(text: '${b['vitalsPr'] ?? ''}');
    _weight = TextEditingController(text: '${b['vitalsWeight'] ?? ''}');
    _glucose = TextEditingController(text: '${b['vitalsGlucose'] ?? ''}');
  }

  @override
  void dispose() {
    _temp.dispose();
    _bp.dispose();
    _pulse.dispose();
    _weight.dispose();
    _glucose.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final bookingId = widget.patient.bookingId.trim();
    if (bookingId.isEmpty) {
      setState(() => _error = 'Booking id missing');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final temp = _temp.text.trim();
      final bp = _bp.text.trim();
      final pr = _pulse.text.trim();
      final weight = _weight.text.trim();
      final glucose = _glucose.text.trim();

      await widget.dataSource.saveVitals(
        bookingId: bookingId,
        vitalsTemp: temp,
        vitalsBp: bp,
        vitalsPr: pr,
        vitalsWeight: weight,
        vitalsGlucose: glucose,
      );

      if (!mounted) return;
      final updatedData = Map<String, dynamic>.from(widget.patient.bookingData)
        ..['vitalsTemp'] = temp
        ..['vitalsBp'] = bp
        ..['vitalsPr'] = pr
        ..['vitalsWeight'] = weight
        ..['vitalsGlucose'] = glucose;

      final updated = widget.patient.copyWithBooking(bookingData: updatedData);
      Navigator.pop(context, updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Vitals saved successfully!',
            style: portalText(
              fontSize: 13,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final maxHeight =
        media.size.height - keyboard - media.padding.top - 24;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        constraints: BoxConstraints(
          maxHeight: maxHeight.clamp(280.0, media.size.height * 0.9),
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0DEE8),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: OpColors.primaryTint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.monitor_heart_rounded,
                        color: OpColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vitals',
                            style: portalText(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: OpColors.heading,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            p.name,
                            style: portalText(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: OpColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF94A3B8),
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _VitalField(
                        label: 'TEMP',
                        unit: '°F',
                        hint: 'e.g. 98.6',
                        controller: _temp,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _VitalField(
                        label: 'BP',
                        unit: 'mmHg',
                        hint: 'e.g. 120/80',
                        controller: _bp,
                        keyboardType: TextInputType.number,
                        maxLength: 7,
                        inputFormatters: const [_BpInputFormatter()],
                      ),
                      const SizedBox(height: 14),
                      _VitalField(
                        label: 'PULSE',
                        unit: 'beats/min',
                        controller: _pulse,
                        hint: 'e.g. 72',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 14),
                      _VitalField(
                        label: 'WEIGHT',
                        unit: 'Kg',
                        hint: 'e.g. 65',
                        controller: _weight,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _VitalField(
                        label: 'GLUCOSE',
                        unit: 'mg/dl',
                        hint: 'e.g. 100',
                        controller: _glucose,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: portalText(
                            fontSize: 12,
                            color: OpColors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Material(
                  color: OpColors.primary,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: _saving ? null : _save,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      height: 48,
                      width: double.infinity,
                      alignment: Alignment.center,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Save Vitals',
                              style: portalText(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BpInputFormatter extends TextInputFormatter {
  const _BpInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final clipped = digits.length > 6 ? digits.substring(0, 6) : digits;

    var formatted = clipped;
    if (clipped.length >= 3) {
      formatted = '${clipped.substring(0, 3)}/${clipped.substring(3)}';
    }
    // Backspace on trailing "/" — don't stick on slash
    if (raw.length < oldValue.text.length && raw.endsWith('/')) {
      formatted = clipped.length >= 3 ? clipped.substring(0, 3) : clipped;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _VitalField extends StatelessWidget {
  const _VitalField({
    required this.label,
    required this.unit,
    required this.hint,
    required this.controller,
    required this.keyboardType,
    this.maxLength,
    this.inputFormatters,
  });

  final String label;
  final String unit;
  final String hint;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: OpColors.primary,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              '($unit)',
              style: portalText(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.centerLeft,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLength: maxLength,
            inputFormatters: inputFormatters,
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: OpColors.heading,
            ),
            textAlignVertical: TextAlignVertical.center,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: portalText(
                fontSize: 13,
                color: const Color(0xFFCBD5E1),
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              counterText: '',
            ),
          ),
        ),
      ],
    );
  }
}
