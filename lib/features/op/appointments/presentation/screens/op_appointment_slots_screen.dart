import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';
import 'package:timelay_health/features/op/appointments/data/datasources/op_slots_remote_datasource.dart';
import 'package:timelay_health/features/op/appointments/presentation/models/op_slots_ui.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/doctors/data/datasources/op_doctors_remote_datasource.dart';
import 'package:timelay_health/features/op/doctors/presentation/models/op_doctors_ui.dart';
import 'package:timelay_health/features/op/shared/widgets/op_shimmer.dart';

/// Fully Redesigned Mobile Appointment Slots Screen
/// Clean, modern light aesthetic with fluid calendar strip, slot cards, and instant filters.
class OpAppointmentSlotsScreen extends StatefulWidget {
  const OpAppointmentSlotsScreen({super.key, this.onMenuTap});

  final VoidCallback? onMenuTap;

  @override
  State<OpAppointmentSlotsScreen> createState() =>
      _OpAppointmentSlotsScreenState();
}

class _OpAppointmentSlotsScreenState extends State<OpAppointmentSlotsScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final OpSlotsRemoteDataSource _remote = OpSlotsRemoteDataSource();
  Timer? _searchDebounce;
  List<OpSlotUi> _slots = const [];
  List<OpSlotDoctorChip> _allHospitalDoctors = const [];
  List<OpSlotDoctorChip> _doctors = const [
    OpSlotDoctorChip(
      id: 'all',
      name: 'All doctors',
      slotCount: 0,
      color: Color(0xFF241E47),
    ),
  ];

  late String _day;
  String _doctorId = 'all';
  String? _shift; // null: All, 'Morning', 'Evening', 'Break'
  String? _status; // null: All, 'Available', 'Booked', 'Blocked'
  DateTime _date = DateTime.now();
  String _query = '';
  bool _isByDate = true;
  String? _selectedWeekday; // null = All days (weekly template)
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isLoadingDoctors = false;
  int _requestId = 0;
  static const int _pageSize = 10;
  int _visibleCount = _pageSize;

  static const _daysFull = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const _doctorColors = [
    Color(0xFF0284C7),
    Color(0xFF0D9488),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFFEA580C),
    Color(0xFF059669),
    Color(0xFF4F46E5),
  ];

  @override
  void initState() {
    super.initState();
    _day = _daysFull[_date.weekday - 1];
    _search.addListener(_onSearchChanged);
    _scroll.addListener(_onScroll);
    _loadSlots();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _search.removeListener(_onSearchChanged);
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() {
        _query = _search.text.trim();
        _resetPagination();
      });
    });
  }

  void _resetPagination() {
    _visibleCount = _pageSize;
    _isLoadingMore = false;
  }

  void _onScroll() {
    if (!_scroll.hasClients || _isLoadingMore || _isLoading) return;
    final pos = _scroll.position;
    if (pos.maxScrollExtent <= 0) return;
    if (pos.pixels < pos.maxScrollExtent - 320) return;
    _loadMore();
  }

  Future<void> _loadMore() async {
    final total = _filtered.length;
    if (_visibleCount >= total || _isLoadingMore || _isLoading) return;
    _isLoadingMore = true;
    if (mounted) setState(() {});
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted) return;
    final nextTotal = _filtered.length;
    setState(() {
      _visibleCount = (_visibleCount + _pageSize).clamp(0, nextTotal);
      _isLoadingMore = false;
    });
  }

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  List<OpSlotDoctorChip> _buildDoctorChips(List<OpSlotUi> slots) {
    final counts = <String, int>{};
    final names = <String, String>{};
    for (final s in slots) {
      if (s.doctorId.isEmpty) continue;
      counts[s.doctorId] = (counts[s.doctorId] ?? 0) + 1;
      names[s.doctorId] = s.doctorName;
    }
    final chips = <OpSlotDoctorChip>[
      OpSlotDoctorChip(
        id: 'all',
        name: 'All doctors',
        slotCount: slots.length,
        color: const Color(0xFF241E47),
      ),
    ];
    var i = 0;
    for (final entry in counts.entries) {
      chips.add(
        OpSlotDoctorChip(
          id: entry.key,
          name: names[entry.key] ?? '',
          slotCount: entry.value,
          color: _doctorColors[i % _doctorColors.length],
        ),
      );
      i++;
    }
    return chips;
  }

  Future<void> _loadSlots({bool showLoading = true}) async {
    final requestId = ++_requestId;
    if (showLoading && mounted) setState(() => _isLoading = true);
    try {
      final dateStr = _formatDate(_date);
      final isToday = dateStr == _formatDate(DateTime.now());
      final response = _isByDate
          ? await _remote.getAppointmentSlots(
              date: isToday ? null : dateStr,
              today: isToday,
            )
          : await _remote.getAppointmentSlots(
              dayOfWeek: _selectedWeekday,
            );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _slots = response.slots;
        _doctors = _buildDoctorChips(response.slots);
        if (_doctorId != 'all' &&
            !_doctors.any((d) => d.id == _doctorId)) {
          _doctorId = 'all';
        }
        _resetPagination();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _isLoading = false);
      _snack('Unable to load slots');
    }
  }

  Map<String, int> get _weekdaySlotCounts {
    final counts = <String, int>{for (final d in _daysFull) d: 0};
    for (final s in _slots) {
      final key = s.day.trim();
      if (counts.containsKey(key)) counts[key] = counts[key]! + 1;
    }
    return counts;
  }

  List<OpSlotUi> get _filtered {
    final dateStr = _formatDate(_date);
    return _slots.where((s) {
      if (_isByDate) {
        final slotDate = s.date.trim();
        if (slotDate.isNotEmpty && !slotDate.startsWith(dateStr)) {
          return false;
        }
      } else if (_selectedWeekday != null &&
          s.day.trim() != _selectedWeekday) {
        return false;
      }
      if (_doctorId != 'all' && s.doctorId != _doctorId) return false;
      if (_shift != null) {
        if (_shift == 'Break') return false;
        if (s.shift != _shift) return false;
      }
      if (_status != null) {
        final ok = switch (_status) {
          'Available' => s.status == OpSlotStatus.available,
          'Booked' => s.status == OpSlotStatus.booked,
          'Blocked' => s.status == OpSlotStatus.blocked,
          _ => true,
        };
        if (!ok) return false;
      }
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final hit = s.doctorName.toLowerCase().contains(q) ||
            s.specialization.toLowerCase().contains(q) ||
            s.timeRange.toLowerCase().contains(q) ||
            'slot #${s.number}'.contains(q);
        if (!hit) return false;
      }
      return true;
    }).toList();
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: const Color(0xFF241E47),
              ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    _selectDate(picked);
  }

  void _selectDate(DateTime dt) {
    setState(() {
      _date = dt;
      _day = _daysFull[dt.weekday - 1];
    });
    _loadSlots();
  }

  void _block(OpSlotUi slot) {
    setState(() {
      final i = _slots.indexWhere((e) => e.id == slot.id);
      if (i < 0) return;
      final next = slot.status == OpSlotStatus.blocked
          ? OpSlotStatus.available
          : OpSlotStatus.blocked;
      _slots[i] = slot.copyWith(status: next);
    });
    _snack(
      slot.status == OpSlotStatus.blocked
          ? 'Slot #${slot.number} unblocked'
          : 'Slot #${slot.number} blocked',
    );
  }

  Future<void> _delete(OpSlotUi slot) async {
    try {
      await _remote.deleteAppointmentSlot(slot.id);
      if (!mounted) return;
      setState(() {
        _slots = _slots.where((e) => e.id != slot.id).toList();
        _doctors = _buildDoctorChips(_slots);
      });
      _snack('Slot #${slot.number} deleted');
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      _snack(msg.isEmpty ? 'Unable to delete slot' : msg);
    }
  }

  void _viewSlot(OpSlotUi slot) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _SlotDetailsSheet(
        slot: slot,
        onBlock: () {
          Navigator.pop(context);
          _block(slot);
        },
        onDelete: () {
          Navigator.pop(context);
          _delete(slot);
        },
      ),
    );
  }

  Future<void> _loadAllDoctors() async {
    if (_isLoadingDoctors || _allHospitalDoctors.isNotEmpty) return;
    _isLoadingDoctors = true;
    try {
      final res = await OpDoctorsRemoteDataSource().getAllDoctors();
      final docs = res.doctors.map(OpDoctorUi.fromJson).toList(growable: false);
      if (!mounted) return;
      setState(() {
        _allHospitalDoctors = [
          for (var i = 0; i < docs.length; i++)
            OpSlotDoctorChip(
              id: docs[i].id,
              name: docs[i].name,
              slotCount: 0,
              color: _doctorColors[i % _doctorColors.length],
              specialization: docs[i].specialization,
              fee: docs[i].fee > 0 ? docs[i].fee : 500,
            ),
        ];
      });
    } catch (_) {
      // Ignore background doctor loading errors
    } finally {
      _isLoadingDoctors = false;
    }
  }

  Future<void> _addSlots() async {
    await _loadAllDoctors();
    if (!mounted) return;

    final allDocs = <OpSlotDoctorChip>[
      ..._allHospitalDoctors,
      ..._doctors.where((d) =>
          d.id != 'all' && !_allHospitalDoctors.any((h) => h.id == d.id)),
    ];
    final doctorsList = allDocs.isNotEmpty
        ? allDocs
        : [
            const OpSlotDoctorChip(
              id: 'DOC001',
              name: 'Dr. John',
              slotCount: 0,
              color: Color(0xFF241E47),
              specialization: 'Cardiology',
              fee: 500,
            ),
          ];

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GenerateSlotsSheet(
        doctors: doctorsList,
        timeSlots: OpDoctorsUi.timeSlots,
        initialDate: _date,
        nextSlotNumber: _slots.length + 1,
        remote: _remote,
      ),
    );
    if (created == true) {
      _snack('Slot created successfully');
      await _loadSlots(showLoading: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final visible = filtered.take(_visibleCount).toList(growable: false);
    final hasMore = _visibleCount < filtered.length;
    final totalSlotsCount = _slots.length;
    final available =
        _slots.where((s) => s.status == OpSlotStatus.available).length;
    final booked =
        _slots.where((s) => s.status == OpSlotStatus.booked).length;
    final blocked =
        _slots.where((s) => s.status == OpSlotStatus.blocked).length;

    final morningAll =
        filtered.where((s) => s.shift == 'Morning').length;
    final eveningAll =
        filtered.where((s) => s.shift == 'Evening').length;
    final morningSlots =
        visible.where((s) => s.shift == 'Morning').toList(growable: false);
    final eveningSlots =
        visible.where((s) => s.shift == 'Evening').toList(growable: false);

    return ColoredBox(
      color: const Color(0xFFF8FAFC),
      child: Column(
        children: [
          // 1. Top Bar matching OP Dashboard with Screen-Specific Title
          _AppointmentSlotsTopBar(onMenuTap: widget.onMenuTap),

          // 2. Main Scrollable View
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFF241E47),
              onRefresh: () => _loadSlots(showLoading: true),
              child: CustomScrollView(
                controller: _scroll,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  // --- NEW MODERN CALENDAR & HEADER CARD ---
                  SliverToBoxAdapter(
                    child: _ModernCalendarHeader(
                      date: _date,
                      isByDate: _isByDate,
                      selectedWeekday: _selectedWeekday,
                      weekdaySlotCounts: _weekdaySlotCounts,
                      totalSlots: totalSlotsCount,
                      onAddSlots: _addSlots,
                      onPickDate: _pickDate,
                      onDateSelected: _selectDate,
                      onToggleByDate: (v) {
                        setState(() {
                          _isByDate = v;
                          if (!v) {
                            _selectedWeekday =
                                _daysFull[_date.weekday - 1];
                          }
                          _resetPagination();
                        });
                        _loadSlots();
                      },
                      onWeekdaySelected: (day) {
                        setState(() {
                          _selectedWeekday = day;
                          _resetPagination();
                        });
                        if (!_isByDate) _loadSlots();
                      },
                    ),
                  ),

                  // --- METRIC STATS & QUICK FILTER BAR ---
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Filter Pill Chips
                          _ModernInsightFilters(
                            totalCount: totalSlotsCount,
                            availableCount: available,
                            bookedCount: booked,
                            blockedCount: blocked,
                            selectedStatus: _status,
                            onSelect: (st) => setState(() {
                              _status = st;
                              _resetPagination();
                            }),
                          ),
                          const SizedBox(height: 12),

                          _ModernSearchField(
                            controller: _search,
                            onClear: () {
                              _search.clear();
                              setState(() {
                                _query = '';
                                _resetPagination();
                              });
                            },
                          ),
                          const SizedBox(height: 12),

                          // Shift Segmented Control
                          _ModernShiftTabs(
                            selectedShift: _shift,
                            onShiftSelected: (s) => setState(() {
                              _shift = s;
                              _resetPagination();
                            }),
                          ),
                          const SizedBox(height: 12),

                          // Doctor Filter Row
                          _ModernDoctorChips(
                            doctors: _doctors,
                            selectedId: _doctorId,
                            totalSlots: totalSlotsCount,
                            onSelect: (id) => setState(() {
                              _doctorId = id;
                              _resetPagination();
                            }),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),

                  // --- SLOTS LIST / GRID CONTENT ---
                  if (_isLoading)
                    const SliverToBoxAdapter(child: OpSlotsShimmer())
                  else if (filtered.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 68,
                                height: 68,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF1F5F9),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.event_note_rounded,
                                  size: 32,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'No matching slots',
                                style: portalText(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'No appointment slots match your current filter criteria.',
                                textAlign: TextAlign.center,
                                style: portalText(
                                  fontSize: 12.5,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _doctorId = 'all';
                                    _shift = null;
                                    _status = null;
                                    _search.clear();
                                    _resetPagination();
                                  });
                                },
                                child: Text(
                                  'Clear Filters',
                                  style: portalText(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF0D9488),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else ...[
                    // Morning Shift Group
                    if (morningSlots.isNotEmpty &&
                        (_shift == null || _shift == 'Morning')) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                          child: _ShiftSectionTitle(
                            title: 'Morning Shift',
                            timeSpan: '09:00 AM – 02:00 PM',
                            count: morningAll,
                            icon: Icons.wb_sunny_rounded,
                            iconColor: const Color(0xFFF59E0B),
                          ),
                        ),
                      ),
                      _buildGridSliver(morningSlots),
                    ],

                    // Break Banner
                    if (_shift == 'Break' || _shift == null) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          child: _ModernBreakCard(
                            title: 'Afternoon OP Break Period',
                            subtitle:
                                'Scheduled Doctor Break & Clinic Sanitization',
                            time: '02:00 PM - 03:00 PM',
                          ),
                        ),
                      ),
                    ],

                    // Evening Shift Group
                    if (eveningSlots.isNotEmpty &&
                        (_shift == null || _shift == 'Evening')) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                          child: _ShiftSectionTitle(
                            title: 'Evening Shift',
                            timeSpan: '05:00 PM – 10:00 PM',
                            count: eveningAll,
                            icon: Icons.nightlight_round_rounded,
                            iconColor: const Color(0xFF6366F1),
                          ),
                        ),
                      ),
                      _buildGridSliver(eveningSlots),
                    ],
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                        child: Center(
                          child: _isLoadingMore
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Color(0xFF241E47),
                                  ),
                                )
                              : hasMore
                                  ? Text(
                                      'Scroll for more',
                                      style: portalText(
                                        fontSize: 12,
                                        color: const Color(0xFF94A3B8),
                                      ),
                                    )
                                  : Text(
                                      'All slots loaded',
                                      style: portalText(
                                        fontSize: 12,
                                        color: const Color(0xFF94A3B8),
                                      ),
                                    ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridSliver(List<OpSlotUi> slots) {
    final rowCount = (slots.length + 1) ~/ 2;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final i = index * 2;
            final left = slots[i];
            final right = i + 1 < slots.length ? slots[i + 1] : null;
            return Padding(
              padding: EdgeInsets.only(bottom: index == rowCount - 1 ? 0 : 8),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _ModernSlotGridCard(
                        slot: left,
                        onBlock: () => _block(left),
                        onDelete: () => _delete(left),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: right == null
                          ? const SizedBox.shrink()
                          : _ModernSlotGridCard(
                              slot: right,
                              onBlock: () => _block(right),
                              onDelete: () => _delete(right),
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
          childCount: rowCount,
        ),
      ),
    );
  }
}

// ===========================================================================
// Top Bar matching OP Dashboard Header with Screen-Specific Title
// ===========================================================================
class _AppointmentSlotsTopBar extends StatelessWidget {
  const _AppointmentSlotsTopBar({this.onMenuTap});

  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF26204A),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onMenuTap ?? () => Navigator.of(context).maybePop(),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: OpColors.primaryTint,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: SvgPicture.asset(
                'assets/icons/top_bar/ic_top_menu.svg',
                width: 18,
                height: 18,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appointment Slots',
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                Text(
                  'Manage doctor appointment slots',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          const TopNotificationButton(),
        ],
      ),
    );
  }
}

// ===========================================================================
// 1. Modern Calendar Header
// ===========================================================================
class _ModernCalendarHeader extends StatelessWidget {
  const _ModernCalendarHeader({
    required this.date,
    required this.isByDate,
    required this.selectedWeekday,
    required this.weekdaySlotCounts,
    required this.totalSlots,
    required this.onAddSlots,
    required this.onPickDate,
    required this.onDateSelected,
    required this.onToggleByDate,
    required this.onWeekdaySelected,
  });

  final DateTime date;
  final bool isByDate;
  final String? selectedWeekday;
  final Map<String, int> weekdaySlotCounts;
  final int totalSlots;
  final VoidCallback onAddSlots;
  final VoidCallback onPickDate;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<bool> onToggleByDate;
  final ValueChanged<String?> onWeekdaySelected;

  static const _daysShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _monthsShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _daysFull = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];

  @override
  Widget build(BuildContext context) {
    final dayName = _daysFull[date.weekday - 1];
    final monthName = _monthsShort[date.month - 1];
    final year = date.year;

    final weekStart = date.subtract(Duration(days: date.weekday - 1));
    final weekDays = List.generate(7, (i) => weekStart.add(Duration(days: i)));

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF26204A),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2226204A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Date Display + "+ Add Slots" Button
          Row(
            children: [
              GestureDetector(
                onTap: onPickDate,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '$dayName, ${date.day} $monthName $year',
                              style: portalText(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ],
                        ),
                        Text(
                          'Tap to jump date',
                          style: portalText(
                            fontSize: 10.5,
                            color: const Color(0xFFB4B0D4),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // Impressive Add Slots Pill Button
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onAddSlots,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0D9488), Color(0xFF0F766E)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0D9488).withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.25),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Add Slots',
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Toggle: By date / Weekly template
          Container(
            height: 36,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.24),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => onToggleByDate(true),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isByDate ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: isByDate
                            ? const [
                                BoxShadow(
                                  color: Color(0x18000000),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        'By Date Schedule',
                        style: portalText(
                          fontSize: 11.5,
                          fontWeight:
                              isByDate ? FontWeight.w800 : FontWeight.w600,
                          color: isByDate
                              ? const Color(0xFF26204A)
                              : const Color(0xFFB4B0D4),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => onToggleByDate(false),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: !isByDate ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: !isByDate
                            ? const [
                                BoxShadow(
                                  color: Color(0x18000000),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        'Weekly Template',
                        style: portalText(
                          fontSize: 11.5,
                          fontWeight:
                              !isByDate ? FontWeight.w800 : FontWeight.w600,
                          color: !isByDate
                              ? const Color(0xFF26204A)
                              : const Color(0xFFB4B0D4),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          if (isByDate)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: weekDays.map((d) {
                final isSelected = d.year == date.year &&
                    d.month == date.month &&
                    d.day == date.day;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: GestureDetector(
                      onTap: () => onDateSelected(d),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _daysShort[d.weekday - 1],
                              style: portalText(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? const Color(0xFF64748B)
                                    : const Color(0xFFB4B0D4),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${d.day}',
                              style: portalText(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? const Color(0xFF26204A)
                                    : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            )
          else
            _WeeklyTemplateDayStrip(
              selectedWeekday: selectedWeekday,
              weekdaySlotCounts: weekdaySlotCounts,
              totalSlots: totalSlots,
              onWeekdaySelected: onWeekdaySelected,
            ),
        ],
      ),
    );
  }
}

class _WeeklyTemplateDayStrip extends StatelessWidget {
  const _WeeklyTemplateDayStrip({
    required this.selectedWeekday,
    required this.weekdaySlotCounts,
    required this.totalSlots,
    required this.onWeekdaySelected,
  });

  final String? selectedWeekday;
  final Map<String, int> weekdaySlotCounts;
  final int totalSlots;
  final ValueChanged<String?> onWeekdaySelected;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _dayChip(
            label: 'All days',
            count: totalSlots,
            isSelected: selectedWeekday == null,
            onTap: () => onWeekdaySelected(null),
          ),
          for (final day in _days) ...[
            const SizedBox(width: 4),
            _dayChip(
              label: day,
              count: weekdaySlotCounts[day] ?? 0,
              isSelected: selectedWeekday == day,
              onTap: () => onWeekdaySelected(day),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dayChip({
    required String label,
    required int count,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: portalText(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isSelected
                    ? const Color(0xFF26204A)
                    : Colors.white,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              '$count slots',
              style: portalText(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: isSelected
                    ? const Color(0xFF64748B)
                    : Colors.white.withValues(alpha: 0.72),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// 2. Modern Metric Filter Pills with Distinct Semantic Colors
// ===========================================================================
class _ModernInsightFilters extends StatelessWidget {
  const _ModernInsightFilters({
    required this.totalCount,
    required this.availableCount,
    required this.bookedCount,
    required this.blockedCount,
    required this.selectedStatus,
    required this.onSelect,
  });

  final int totalCount;
  final int availableCount;
  final int bookedCount;
  final int blockedCount;
  final String? selectedStatus;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _pill(
          label: 'All',
          count: totalCount,
          activeBg: const Color(0xFF1E293B),
          dotColor: const Color(0xFF64748B),
          isSelected: selectedStatus == null,
          onTap: () => onSelect(null),
        ),
        const SizedBox(width: 6),
        _pill(
          label: 'Available',
          count: availableCount,
          activeBg: const Color(0xFF0F766E),
          dotColor: const Color(0xFF14B8A6),
          isSelected: selectedStatus == 'Available',
          onTap: () => onSelect(
            selectedStatus == 'Available' ? null : 'Available',
          ),
        ),
        const SizedBox(width: 6),
        _pill(
          label: 'Booked',
          count: bookedCount,
          activeBg: const Color(0xFFD97706),
          dotColor: const Color(0xFFF59E0B),
          isSelected: selectedStatus == 'Booked',
          onTap: () => onSelect(
            selectedStatus == 'Booked' ? null : 'Booked',
          ),
        ),
        const SizedBox(width: 6),
        _pill(
          label: 'Blocked',
          count: blockedCount,
          activeBg: const Color(0xFF64748B),
          dotColor: const Color(0xFF94A3B8),
          isSelected: selectedStatus == 'Blocked',
          onTap: () => onSelect(
            selectedStatus == 'Blocked' ? null : 'Blocked',
          ),
        ),
      ],
    );
  }

  Widget _pill({
    required String label,
    required int count,
    required Color activeBg,
    required Color dotColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? activeBg : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? activeBg : const Color(0xFFE2E8F0),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: isSelected ? Colors.white : dotColor,
                  border: isSelected
                      ? Border.all(color: Colors.white, width: 1)
                      : null,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: label,
                        style: portalText(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF334155),
                        ),
                      ),
                      TextSpan(
                        text: ' $count',
                        style: portalText(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.9)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// 3. Modern Search Field
// ===========================================================================
class _ModernSearchField extends StatelessWidget {
  const _ModernSearchField({
    required this.controller,
    required this.onClear,
  });

  final TextEditingController controller;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 18,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              style: portalText(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0F172A),
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Search doctor, time or slot...',
                hintStyle: portalText(
                  fontSize: 12,
                  color: const Color(0xFF94A3B8),
                ),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: onClear,
              child: const Icon(
                Icons.close_rounded,
                size: 16,
                color: Color(0xFF94A3B8),
              ),
            ),
        ],
      ),
    );
  }
}

// ===========================================================================
// 4. Shift Tabs (Impressive Single-Line Segmented Bar)
// ===========================================================================
class _ModernShiftTabs extends StatelessWidget {
  const _ModernShiftTabs({
    required this.selectedShift,
    required this.onShiftSelected,
  });

  final String? selectedShift;
  final ValueChanged<String?> onShiftSelected;

  @override
  Widget build(BuildContext context) {
    const shifts = [
      ('All', null, Icons.apps_rounded),
      ('Morning', 'Morning', Icons.wb_sunny_rounded),
      ('Evening', 'Evening', Icons.nightlight_round_rounded),
      ('Break', 'Break', Icons.coffee_rounded),
    ];

    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: shifts.map((item) {
          final label = item.$1;
          final value = item.$2;
          final icon = item.$3;
          final isSelected = selectedShift == value;

          final activeColor = switch (value) {
            'Morning' => const Color(0xFFD97706),
            'Evening' => const Color(0xFF4F46E5),
            'Break' => const Color(0xFF7C3AED),
            _ => const Color(0xFF1E293B),
          };

          return Expanded(
            child: GestureDetector(
              onTap: () => onShiftSelected(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? activeColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: activeColor.withValues(alpha: 0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 13,
                      color: isSelected ? Colors.white : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 11,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ===========================================================================
// 5. Doctor Chips Row (Exactly 3 visible in one line, rest scroll)
// ===========================================================================
class _ModernDoctorChips extends StatelessWidget {
  const _ModernDoctorChips({
    required this.doctors,
    required this.selectedId,
    required this.totalSlots,
    required this.onSelect,
  });

  final List<OpSlotDoctorChip> doctors;
  final String selectedId;
  final int totalSlots;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final itemWidth = (screenWidth - 48) / 3;

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: doctors.length,
        separatorBuilder: (_, i) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final doc = doctors[i];
          final isSelected = doc.id == selectedId;
          final isAll = doc.id == 'all';

          return SizedBox(
            width: itemWidth,
            child: GestureDetector(
              onTap: () => onSelect(doc.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFF0FDFA) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF0D9488)
                        : const Color(0xFFE2E8F0),
                    width: isSelected ? 1.5 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFF0D9488).withValues(alpha: 0.15),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 11,
                      backgroundColor: isSelected
                          ? const Color(0xFF0D9488)
                          : const Color(0xFFEFF6FF),
                      child: isAll
                          ? Icon(
                              Icons.groups_rounded,
                              size: 12,
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF2563EB),
                            )
                          : Text(
                              doc.name
                                  .replaceFirst(RegExp(r'^Dr\.?\s*'), '')[0],
                              style: portalText(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF2563EB),
                              ),
                            ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAll
                                ? 'All'
                                : doc.name
                                    .replaceFirst(RegExp(r'^Dr\.?\s*'), ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 10.5,
                              fontWeight:
                                  isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected
                                  ? const Color(0xFF0F766E)
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            '${isAll ? totalSlots : doc.slotCount} slots',
                            maxLines: 1,
                            style: portalText(
                              fontSize: 9,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected
                                  ? const Color(0xFF0D9488)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ===========================================================================
// 6. Shift Section Header
// ===========================================================================
class _ShiftSectionTitle extends StatelessWidget {
  const _ShiftSectionTitle({
    required this.title,
    required this.timeSpan,
    required this.count,
    required this.icon,
    required this.iconColor,
  });

  final String title;
  final String timeSpan;
  final int count;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 6),
        Text(
          title,
          style: portalText(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          timeSpan,
          style: portalText(
            fontSize: 11,
            color: const Color(0xFF64748B),
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$count slots',
            style: portalText(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF475569),
            ),
          ),
        ),
      ],
    );
  }
}

class _ModernSlotGridCard extends StatelessWidget {
  const _ModernSlotGridCard({
    required this.slot,
    required this.onBlock,
    required this.onDelete,
  });

  final OpSlotUi slot;
  final VoidCallback onBlock;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isBlocked = slot.status == OpSlotStatus.blocked;
    final isBooked = slot.status == OpSlotStatus.booked;
    final doctorLabel = slot.doctorName.toUpperCase();

    final (cardBg, borderColor, accent, feeBg) = switch (slot.status) {
      OpSlotStatus.booked => (
          const Color(0xFF26204A).withValues(alpha: 0.08),
          const Color(0xFF26204A).withValues(alpha: 0.28),
          const Color(0xFF26204A),
          const Color(0xFF26204A).withValues(alpha: 0.10),
        ),
      OpSlotStatus.blocked => (
          const Color(0xFFFFFBEB),
          const Color(0xFFFCD34D),
          const Color(0xFFD97706),
          const Color(0xFFFEF3C7),
        ),
      OpSlotStatus.available => (
          Colors.white,
          const Color(0xFFA7F3D0),
          const Color(0xFF059669),
          const Color(0xFFECFDF5),
        ),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: isBooked ? 1.4 : 1),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isBooked ? 0.18 : 0.08),
            blurRadius: isBooked ? 8 : 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      slot.statusLabel,
                      style: portalText(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: feeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '₹ ${slot.fee}',
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),

          Text(
            slot.startTime,
            style: portalText(
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF0F172A),
              height: 1.0,
            ),
          ),
          Text(
            'to ${slot.endTime} · ${slot.durationMins}m',
            style: portalText(
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF64748B),
              height: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            doctorLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: accent.withValues(alpha: 0.85),
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 4),
          Divider(
            height: 1,
            thickness: 0.8,
            color: borderColor.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 4),

          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onBlock,
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    height: 26,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: borderColor),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isBlocked
                              ? Icons.lock_open_rounded
                              : Icons.lock_outline_rounded,
                          size: 11,
                          color: accent,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          isBlocked ? 'Unblock' : 'Block',
                          style: portalText(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              InkWell(
                onTap: onDelete,
                borderRadius: BorderRadius.circular(7),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    size: 14,
                    color: Color(0xFFDC2626),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// Slot Details Sheet Modal
// ===========================================================================
class _SlotDetailsSheet extends StatelessWidget {
  const _SlotDetailsSheet({
    required this.slot,
    required this.onBlock,
    required this.onDelete,
  });

  final OpSlotUi slot;
  final VoidCallback onBlock;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Slot #${slot.number} Details',
                style: portalText(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: slot.statusTint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  slot.statusLabel,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: slot.statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _detailRow('Doctor', slot.doctorName),
          _detailRow('Specialization', slot.specialization),
          _detailRow('Time Range', '${slot.startTime} – ${slot.endTime}'),
          _detailRow('Duration',
              '${slot.durationMins} Mins (+${slot.bufferMins}m buffer)'),
          _detailRow('Shift', slot.shift),
          _detailRow('Fee', '₹${slot.fee}'),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onBlock,
                  icon: Icon(
                    slot.status == OpSlotStatus.blocked
                        ? Icons.lock_open_rounded
                        : Icons.block_rounded,
                    size: 15,
                  ),
                  label: Text(slot.status == OpSlotStatus.blocked
                      ? 'Unblock Slot'
                      : 'Block Slot'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF475569),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 15),
                  label: const Text('Delete Slot'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: portalText(
              fontSize: 12,
              color: const Color(0xFF64748B),
            ),
          ),
          Text(
            value,
            style: portalText(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// 9. Modern Break Card
// ===========================================================================
class _ModernBreakCard extends StatelessWidget {
  const _ModernBreakCard({
    required this.title,
    required this.subtitle,
    required this.time,
  });

  final String title;
  final String subtitle;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFDDD6FE),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF7C3AED),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.coffee_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF6D28D9),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$subtitle • $time',
                  style: portalText(
                    fontSize: 10.5,
                    color: const Color(0xFF7C3AED),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GenerateSlotsSheet extends StatefulWidget {
  const _GenerateSlotsSheet({
    required this.doctors,
    required this.timeSlots,
    required this.initialDate,
    required this.nextSlotNumber,
    required this.remote,
  });

  final List<OpSlotDoctorChip> doctors;
  final List<String> timeSlots;
  final DateTime initialDate;
  final int nextSlotNumber;
  final OpSlotsRemoteDataSource remote;

  @override
  State<_GenerateSlotsSheet> createState() => _GenerateSlotsSheetState();
}

class _GenerateSlotsSheetState extends State<_GenerateSlotsSheet> {
  OpSlotDoctorChip? _doctor;
  DateTime? _from;
  DateTime? _to;
  final _days = <String>{};
  String _start = '10:00 AM';
  String _end = '10:20 AM';
  int _duration = 20;
  int _gap = 5;
  final _fee = TextEditingController(text: '500');
  String _shift = 'Morning Shift';
  bool _isSubmitting = false;

  static const _week = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _dayMapFull = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _from = widget.initialDate;
    if (widget.doctors.isNotEmpty) {
      _doctor = widget.doctors.first;
      if (_doctor!.fee > 0) {
        _fee.text = '${_doctor!.fee}';
      }
    }
  }

  @override
  void dispose() {
    _fee.dispose();
    super.dispose();
  }

  String _to24Hour(String time12) {
    final parts = time12.trim().split(' ');
    if (parts.isEmpty) return '00:00';
    final timeParts = parts[0].split(':');
    var hour = int.tryParse(timeParts[0]) ?? 0;
    final minute = timeParts.length > 1 ? (int.tryParse(timeParts[1]) ?? 0) : 0;
    final amPm = parts.length > 1 ? parts[1].toUpperCase() : '';
    if (amPm == 'PM' && hour < 12) hour += 12;
    if (amPm == 'AM' && hour == 12) hour = 0;
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  String _addMinutesToTime(String time12, int minutes) {
    final parts = time12.trim().split(' ');
    if (parts.isEmpty) return time12;
    final timeParts = parts[0].split(':');
    var hour = int.tryParse(timeParts[0]) ?? 0;
    var minute = timeParts.length > 1 ? (int.tryParse(timeParts[1]) ?? 0) : 0;
    final amPm = parts.length > 1 ? parts[1].toUpperCase() : '';
    if (amPm == 'PM' && hour < 12) hour += 12;
    if (amPm == 'AM' && hour == 12) hour = 0;

    final total = hour * 60 + minute + minutes;
    var newHour = (total ~/ 60) % 24;
    final newMin = total % 60;
    final newAmPm = newHour >= 12 ? 'PM' : 'AM';
    if (newHour > 12) newHour -= 12;
    if (newHour == 0) newHour = 12;
    return '${newHour.toString().padLeft(2, '0')}:${newMin.toString().padLeft(2, '0')} $newAmPm';
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _from : _to) ?? now,
      firstDate: DateTime(2024),
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: const Color(0xFF241E47),
              ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() => isFrom ? _from = picked : _to = picked);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _SimplePick(
        title: isStart ? 'Start Time' : 'End Time',
        items: widget.timeSlots,
        selected: isStart ? _start : _end,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
        _end = _addMinutesToTime(picked, _duration);
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _pickDoctor() async {
    final name = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _SimplePick(
        title: 'Select Doctor',
        items: widget.doctors.map((d) => d.name).toList(),
        selected: _doctor?.name,
      ),
    );
    if (name == null) return;
    for (final d in widget.doctors) {
      if (d.name == name) {
        setState(() {
          _doctor = d;
          if (d.fee > 0) {
            _fee.text = '${d.fee}';
          }
        });
        break;
      }
    }
  }

  String _fmt(DateTime? d) => d == null
      ? 'Select'
      : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _createSlotApi() async {
    if (_doctor == null) return;

    final fee = int.tryParse(_fee.text.trim()) ??
        (_doctor!.fee > 0 ? _doctor!.fee : 500);
    final shift =
        _shift.toLowerCase().contains('evening') ? 'Evening' : 'Morning';

    final targetDates = <DateTime>[];
    if (_from != null && _to != null && _to!.isAfter(_from!)) {
      var curr = _from!;
      while (!curr.isAfter(_to!)) {
        final dayShort = _week[curr.weekday - 1];
        if (_days.isEmpty || _days.contains(dayShort)) {
          targetDates.add(curr);
        }
        curr = curr.add(const Duration(days: 1));
      }
    }
    if (targetDates.isEmpty) {
      targetDates.add(_from ?? widget.initialDate);
    }

    setState(() => _isSubmitting = true);

    try {
      var slotNum = widget.nextSlotNumber;
      for (final dt in targetDates) {
        final dayOfWeek = _dayMapFull[dt.weekday - 1];
        final dateStr =
            '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
        final start24 = _to24Hour(_start);
        final end24 = _to24Hour(_end);

        final payload = OpSlotUi.buildCreateSlotPayload(
          dayOfWeek: dayOfWeek,
          date: dateStr,
          startTime: _start,
          endTime: _end,
          startTime24: start24,
          endTime24: end24,
          shift: shift,
          status: 'available',
          type: 'op',
          doctorId: _doctor!.id.isNotEmpty ? _doctor!.id : 'DOC001',
          doctorName: _doctor!.name,
          doctorSpecialization: _doctor!.specialization.isNotEmpty
              ? _doctor!.specialization
              : 'Cardiology',
          duration: _duration,
          gap: _gap,
          consultationFee: fee,
          slotNumber: slotNum++,
          patientName: '',
          patientPhone: '',
          patientAge: '',
          patientGender: 'Male',
          patientAddress: '',
          purpose: '',
          notes: 'Manual custom slot',
          paymentStatus: 'Pending',
        );

        await widget.remote.createAppointmentSlot(payload);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create slot: $e'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final canGenerate = _doctor != null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.9,
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF26204A), Color(0xFF382F6D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.event_available_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Add Slots',
                              style: portalText(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Set doctor, days, time & fee',
                              style: portalText(
                                fontSize: 11.5,
                                color: const Color(0xFFB4B0D4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                children: [
                  _section(
                    title: 'Doctor',
                    child: InkWell(
                      onTap: _pickDoctor,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _doctor == null
                                ? const Color(0xFFE2E8F0)
                                : const Color(0xFF0D9488),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: _doctor == null
                                  ? const Color(0xFFE2E8F0)
                                  : const Color(0xFF0D9488),
                              child: _doctor == null
                                  ? const Icon(
                                      Icons.person_outline_rounded,
                                      size: 16,
                                      color: Color(0xFF64748B),
                                    )
                                  : Text(
                                      _doctor!.name
                                          .replaceFirst(
                                              RegExp(r'^Dr\.?\s*'), '')[0]
                                          .toUpperCase(),
                                      style: portalText(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _doctor?.name ?? 'Select doctor',
                                    style: portalText(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: _doctor == null
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF0F172A),
                                    ),
                                  ),
                                  Text(
                                    _doctor == null
                                        ? 'Required to add slots'
                                        : '${_doctor!.slotCount} existing slots',
                                    style: portalText(
                                      fontSize: 10.5,
                                      color: const Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: Color(0xFF94A3B8),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _section(
                    title: 'Date Range',
                    child: Row(
                      children: [
                        Expanded(
                          child: _dateTile(
                            label: 'From',
                            value: _fmt(_from),
                            filled: _from != null,
                            onTap: () => _pickDate(isFrom: true),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: Colors.grey.shade400,
                          ),
                        ),
                        Expanded(
                          child: _dateTile(
                            label: 'To',
                            value: _fmt(_to),
                            filled: _to != null,
                            onTap: () => _pickDate(isFrom: false),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _section(
                    title: 'Recurring Days',
                    child: Row(
                      children: _week.map((d) {
                        final on = _days.contains(d);
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: GestureDetector(
                              onTap: () => setState(
                                  () => on ? _days.remove(d) : _days.add(d)),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                height: 36,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: on
                                      ? const Color(0xFF241E47)
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: on
                                        ? const Color(0xFF241E47)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Text(
                                  d.substring(0, 1),
                                  style: portalText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: on
                                        ? Colors.white
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _section(
                    title: 'Time Window',
                    child: Row(
                      children: [
                        Expanded(
                          child: _timeTile(
                            label: 'Start',
                            value: _start,
                            onTap: () => _pickTime(isStart: true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _timeTile(
                            label: 'End',
                            value: _end,
                            onTap: () => _pickTime(isStart: false),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _section(
                    title: 'Slot Duration',
                    child: _pillRow(
                      value: _duration,
                      options: const [15, 20, 25, 30],
                      suffix: 'm',
                      onChanged: (v) => setState(() {
                        _duration = v;
                        _end = _addMinutesToTime(_start, v);
                      }),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _section(
                    title: 'Gap Between Slots',
                    child: _pillRow(
                      value: _gap,
                      options: const [0, 5, 10, 15],
                      suffix: 'm',
                      onChanged: (v) => setState(() => _gap = v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _section(
                    title: 'Consultation Fee',
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '₹',
                              style: portalText(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0D9488),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _fee,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                              style: portalText(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                              ),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                hintText: '300',
                                hintStyle: portalText(
                                  fontSize: 15,
                                  color: const Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _section(
                    title: 'Shift',
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          _shiftTab('Morning', Icons.wb_sunny_rounded,
                              const Color(0xFFD97706)),
                          _shiftTab('Evening', Icons.nightlight_round_rounded,
                              const Color(0xFF4F46E5)),
                          _shiftTab('Break', Icons.coffee_rounded,
                              const Color(0xFF7C3AED)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x08000000),
                    blurRadius: 10,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          foregroundColor: const Color(0xFF475569),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: portalText(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: (canGenerate && !_isSubmitting)
                              ? _createSlotApi
                              : null,
                          borderRadius: BorderRadius.circular(14),
                          child: Opacity(
                            opacity: (canGenerate && !_isSubmitting) ? 1 : 0.45,
                            child: Container(
                              height: 46,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF0D9488),
                                    Color(0xFF0F766E),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: (canGenerate && !_isSubmitting)
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFF0D9488)
                                              .withValues(alpha: 0.35),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.25),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.add_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Add Slots',
                                          style: portalText(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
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
          ],
        ),
      ),
    );
  }

  Widget _shiftTab(String label, IconData icon, Color active) {
    final value = '$label ${label == 'Break' ? 'Period' : 'Shift'}';
    final selected = _shift.startsWith(label);
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _shift = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? active : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: active.withValues(alpha: 0.28),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 12,
                color: selected ? Colors.white : const Color(0xFF64748B),
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: portalText(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? Colors.white : const Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: portalText(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF64748B),
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _dateTile({
    required String label,
    required String value,
    required bool filled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 13,
                  color: filled
                      ? const Color(0xFF241E47)
                      : const Color(0xFF94A3B8),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: filled
                          ? const Color(0xFF0F172A)
                          : const Color(0xFF94A3B8),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeTile({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 14,
                  color: Color(0xFF241E47),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pillRow({
    required int value,
    required List<int> options,
    required String suffix,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      children: options.map((o) {
        final on = o == value;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(
              onTap: () => onChanged(o),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? const Color(0xFF241E47) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color:
                        on ? const Color(0xFF241E47) : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: on
                      ? [
                          BoxShadow(
                            color: const Color(0xFF241E47)
                                .withValues(alpha: 0.22),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  '$o$suffix',
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: on ? Colors.white : const Color(0xFF475569),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ===========================================================================
// 11. Simple Pick Modal
// ===========================================================================
class _SimplePick extends StatelessWidget {
  const _SimplePick({
    required this.title,
    required this.items,
    required this.selected,
  });

  final String title;
  final List<String> items;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.5),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Text(title,
                      style: portalText(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final item = items[i];
                  final on = item == selected;
                  return ListTile(
                    dense: true,
                    title: Text(
                      item,
                      style: portalText(
                        fontSize: 13.5,
                        fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                        color: on ? const Color(0xFF241E47) : OpColors.heading,
                      ),
                    ),
                    trailing: on
                        ? const Icon(Icons.check_rounded,
                            size: 18, color: Color(0xFF241E47))
                        : null,
                    onTap: () => Navigator.pop(context, item),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
