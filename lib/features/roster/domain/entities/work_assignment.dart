class WorkAssignment {
  const WorkAssignment({
    required this.workCode,
    required this.workName,
    required this.startMonth,
    required this.endMonth,
    required this.weeksOfMonth,
    required this.daysOfWeek,
  });

  final String workCode;
  final String workName;
  final String startMonth;
  final String endMonth;
  final List<int> weeksOfMonth;
  final List<int> daysOfWeek;

  bool coversMonth(DateTime month) {
    if (startMonth.isEmpty || endMonth.isEmpty) return false;
    final key =
        '${month.year.toString().padLeft(4, '0')}-'
        '${month.month.toString().padLeft(2, '0')}';
    return startMonth.compareTo(key) <= 0 && endMonth.compareTo(key) >= 0;
  }
}
