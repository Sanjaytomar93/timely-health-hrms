import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/admin/other_expense/data/datasources/admin_other_expense_remote_datasource.dart';
import 'package:timelay_health/features/admin/other_expense/domain/failures/admin_other_expense_failure.dart';
import 'package:timelay_health/features/admin/other_expense/presentation/models/admin_other_expense_model.dart';
import 'package:timelay_health/features/admin/shared/widgets/portal_filter_pickers.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';

Future<bool?> showAddOtherExpenseSheet(
  BuildContext context, {
  required List<ExpenseCategoryItem> categories,
}) {
  return showDialog<bool>(
    context: context,
    barrierColor: const Color(0x70000000),
    builder: (_) => AddOtherExpenseSheet(categories: categories),
  );
}

class AddOtherExpenseSheet extends StatefulWidget {
  const AddOtherExpenseSheet({super.key, required this.categories});

  final List<ExpenseCategoryItem> categories;

  @override
  State<AddOtherExpenseSheet> createState() => _AddOtherExpenseSheetState();
}

class _AddOtherExpenseSheetState extends State<AddOtherExpenseSheet> {
  static const _paymentModes = <String>[
    'Cash',
    'UPI',
    'Bank Transfer',
    'Card',
  ];

  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _remote = AdminOtherExpenseRemoteDataSource();

  String? _category;
  String? _paymentMode;
  DateTime _date = DateTime.now();
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  List<String> get _categoryNames {
    final names = widget.categories
        .map((c) => c.name.trim())
        .where((n) => n.isNotEmpty)
        .toList();
    if (names.isEmpty) return const ['Others'];
    return names;
  }

  String get _dateLabel {
    final d = _date;
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: PortalColors.brand,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<String> items,
    required String? selected,
    required ValueChanged<String> onPick,
    Color? Function(String item)? dotColorBuilder,
  }) async {
    final picked = await PortalFilterPickers.showOptions(
      context: context,
      title: title,
      subtitle: subtitle,
      icon: icon,
      items: items,
      selected: selected ?? '',
      dotColorBuilder: dotColorBuilder,
    );
    if (picked != null && mounted) onPick(picked);
  }

  Future<void> _submit() async {
    final category = (_category ?? '').trim();
    final name = _nameCtrl.text.trim();
    final amountRaw = _amountCtrl.text.trim();
    final paymentMode = (_paymentMode ?? '').trim();
    final reason = _reasonCtrl.text.trim();
    final amount = double.tryParse(amountRaw);

    if (category.isEmpty) {
      _toast('Please select a category');
      return;
    }
    if (name.isEmpty) {
      _toast('Please enter expense name');
      return;
    }
    if (amount == null || amount <= 0) {
      _toast('Please enter a valid amount');
      return;
    }
    if (paymentMode.isEmpty) {
      _toast('Please select payment mode');
      return;
    }
    if (reason.isEmpty) {
      _toast('Please enter reason');
      return;
    }

    final employee = AuthSession.currentEmployee;
    final employeeId =
        employee?.performanceCode.trim().isNotEmpty == true
            ? employee!.performanceCode.trim()
            : (employee?.employeeId.trim() ?? '');
    if (employeeId.isEmpty) {
      _toast('Employee ID missing. Please login again.');
      return;
    }

    setState(() => _submitting = true);
    try {
      await _remote.addOtherExpense(
        employeeId: employeeId,
        employeeName: employee?.displayName ?? '',
        expenseName: name,
        reason: reason,
        category: category,
        amount: amount,
        paymentMode: paymentMode,
        dateTime: _date,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      _toast(
        e is AdminOtherExpenseFailure
            ? e.message
            : 'Failed to submit expense.',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final dialogWidth = (size.width - 28).clamp(300.0, 420.0);
    final maxHeight = size.height * 0.9;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: dialogWidth,
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: PortalColors.brand.withValues(alpha: 0.12),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 0),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: PortalColors.brandGradient,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      size: 19,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add New Expense',
                          style: portalText(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: PortalColors.heading,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Fill details to submit your claim',
                          style: portalText(
                            fontSize: 11.5,
                            color: PortalColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: const Color(0xFFF1F5F9),
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: _submitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FieldBlock(
                      label: 'Category *',
                      child: _SelectBox(
                        value: _category,
                        hint: 'Select Category',
                        enabled: !_submitting,
                        onTap: () => _pickOption(
                          title: 'Select Category',
                          subtitle: 'Choose expense category',
                          icon: Icons.category_outlined,
                          items: _categoryNames,
                          selected: _category,
                          dotColorBuilder: (_) => PortalColors.brand,
                          onPick: (v) => setState(() => _category = v),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FieldBlock(
                      label: 'Expense Name *',
                      child: _TextBox(
                        controller: _nameCtrl,
                        hint: 'e.g. Team Lunch',
                        enabled: !_submitting,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _FieldBlock(
                            label: 'Amount (₹) *',
                            child: _TextBox(
                              controller: _amountCtrl,
                              hint: '0.00',
                              enabled: !_submitting,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _FieldBlock(
                            label: 'Date *',
                            child: _SelectBox(
                              value: _dateLabel,
                              hint: 'Select Date',
                              enabled: !_submitting,
                              trailing: Icons.calendar_today_outlined,
                              onTap: _submitting ? null : _pickDate,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _FieldBlock(
                      label: 'Payment Mode *',
                      child: _SelectBox(
                        value: _paymentMode,
                        hint: 'Select Mode',
                        enabled: !_submitting,
                        onTap: () => _pickOption(
                          title: 'Select Payment Mode',
                          subtitle: 'How was this paid?',
                          icon: Icons.payments_outlined,
                          items: _paymentModes,
                          selected: _paymentMode,
                          onPick: (v) => setState(() => _paymentMode = v),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FieldBlock(
                      label: 'Reason *',
                      child: _TextBox(
                        controller: _reasonCtrl,
                        hint: 'Why this expense?',
                        enabled: !_submitting,
                        height: 110,
                        maxLines: 5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: Material(
                  borderRadius: BorderRadius.circular(14),
                  color: PortalColors.brand,
                  child: InkWell(
                    onTap: _submitting ? null : _submit,
                    borderRadius: BorderRadius.circular(14),
                    child: Center(
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Submit Expense',
                              style: portalText(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldBlock extends StatelessWidget {
  const _FieldBlock({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: portalText(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: PortalColors.heading,
          ),
        ),
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}

class _TextBox extends StatelessWidget {
  const _TextBox({
    required this.controller,
    required this.hint,
    this.enabled = true,
    this.height = 44,
    this.maxLines = 1,
    this.keyboardType,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String hint;
  final bool enabled;
  final double height;
  final int maxLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: maxLines > 1 ? 10 : 0,
      ),
      alignment: maxLines > 1 ? Alignment.topLeft : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PortalColors.border),
      ),
      child: TextField(
        controller: controller,
        enabled: enabled,
        maxLines: maxLines,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        style: portalText(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: PortalColors.heading,
        ),
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          hintText: hint,
          hintStyle: portalText(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }
}

class _SelectBox extends StatelessWidget {
  const _SelectBox({
    required this.value,
    required this.hint,
    required this.onTap,
    this.enabled = true,
    this.trailing = Icons.keyboard_arrow_down_rounded,
  });

  final String? value;
  final String hint;
  final VoidCallback? onTap;
  final bool enabled;
  final IconData trailing;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null && value!.trim().isNotEmpty;
    return Material(
      color: PortalColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: hasValue
                ? PortalColors.brandTint.withValues(alpha: 0.55)
                : PortalColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasValue
                  ? PortalColors.brand.withValues(alpha: 0.28)
                  : PortalColors.border,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  hasValue ? value! : hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: hasValue
                        ? PortalColors.brand
                        : const Color(0xFF94A3B8),
                  ),
                ),
              ),
              Icon(
                trailing,
                size: trailing == Icons.calendar_today_outlined ? 15 : 18,
                color: hasValue ? PortalColors.brand : const Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
