import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/op/services/data/datasources/op_services_remote_datasource.dart';
import 'package:timelay_health/features/op/services/presentation/models/op_services_ui.dart';
import 'package:timelay_health/features/op/services/presentation/utils/op_services_export.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/shared/widgets/op_top_bar.dart';

class OpServicesScreen extends StatefulWidget {
  const OpServicesScreen({super.key, this.onMenuTap});

  final VoidCallback? onMenuTap;

  @override
  State<OpServicesScreen> createState() => _OpServicesScreenState();
}

class _OpServicesScreenState extends State<OpServicesScreen> {
  final _search = TextEditingController();
  final OpServicesRemoteDataSource _remote = OpServicesRemoteDataSource();
  List<OpServiceUi> _services = const [];
  bool _isLoading = false;
  int _requestId = 0;
  String _query = '';
  String _sort = 'Default';

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() => _query = _search.text.trim()));
    _loadServices();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<OpServiceUi> get _filtered {
    var list = _services.where((s) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return s.name.toLowerCase().contains(q) ||
          s.price.toString().contains(q) ||
          s.description.toLowerCase().contains(q) ||
          s.category.toLowerCase().contains(q);
    }).toList();

    switch (_sort) {
      case 'Name A-Z':
        list.sort((a, b) => a.name.compareTo(b.name));
      case 'Name Z-A':
        list.sort((a, b) => b.name.compareTo(a.name));
      case 'Price Low-High':
        list.sort((a, b) => a.price.compareTo(b.price));
      case 'Price High-Low':
        list.sort((a, b) => b.price.compareTo(a.price));
      default:
        break;
    }
    return list;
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

  Future<void> _loadServices({bool showLoading = true}) async {
    final requestId = ++_requestId;
    if (showLoading && mounted) setState(() => _isLoading = true);
    try {
      final response = await _remote.getAllServices();
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _services =
            response.services.map(OpServiceUi.fromJson).toList(growable: false);
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _isLoading = false);
      _snack('Unable to load services');
    }
  }

  Future<void> _refresh() => _loadServices(showLoading: false);

  Future<void> _exportServices() async {
    final rows = _filtered;
    if (rows.isEmpty) {
      _snack('No records to export');
      return;
    }
    final action = await OpServicesExport.showActionSheet(context);
    if (action == null || !mounted) return;
    try {
      final path = await OpServicesExport.export(
        services: rows,
        action: action,
      );
      if (!mounted) return;
      if (action == OpCsvAction.share) {
        _snack('Service CSV shared');
      } else {
        _snack(
          path == null || path.isEmpty
              ? 'Service CSV downloaded'
              : 'Saved: ${path.split('/').last}',
        );
      }
    } catch (e) {
      if (!mounted) return;
      _snack('Failed to export: $e');
    }
  }

  Future<void> _openForm([OpServiceUi? existing]) async {
    final result = await showModalBottomSheet<OpServiceUi>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ServiceFormSheet(
        existing: existing,
        remote: _remote,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      final i = _services.indexWhere((e) => e.id == result.id);
      if (i >= 0) {
        final next = List<OpServiceUi>.of(_services);
        next[i] = result;
        _services = next;
      } else {
        _services = [result, ..._services];
      }
    });
    _snack(
      existing == null
          ? 'Service added successfully'
          : 'Service updated successfully',
    );
    _loadServices(showLoading: false);
  }

  Future<void> _view(OpServiceUi service) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ServiceDetailSheet(
        service: service,
        onEdit: () {
          Navigator.pop(context);
          _openForm(service);
        },
        onDelete: () {
          Navigator.pop(context);
          _delete(service);
        },
      ),
    );
  }

  Future<void> _delete(OpServiceUi service) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete Service',
          style: portalText(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Remove ${service.name}?',
          style: portalText(fontSize: 14, color: OpColors.secondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: portalText(
                fontWeight: FontWeight.w700,
                color: OpColors.muted,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: portalText(
                fontWeight: FontWeight.w800,
                color: OpColors.red,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await _remote.deleteService(service.id);
      if (!mounted) return;
      setState(
        () => _services = _services.where((e) => e.id != service.id).toList(),
      );
      _snack('Service deleted successfully');
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final prices = _services.map((e) => e.price).toList();
    final avg = prices.isEmpty
        ? 0
        : (prices.reduce((a, b) => a + b) / prices.length).round();
    final min = prices.isEmpty ? 0 : prices.reduce((a, b) => a < b ? a : b);
    final max = prices.isEmpty ? 0 : prices.reduce((a, b) => a > b ? a : b);

    return ColoredBox(
      color: OpColors.background,
      child: Column(
        children: [
          OpTopBar(title: 'Service Management', onMenuTap: widget.onMenuTap),
          Expanded(
            child: RefreshIndicator(
              color: OpColors.primary,
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HeroBanner(onAdd: () => _openForm()),
                          const SizedBox(height: 14),
                          _SearchField(controller: _search),
                          const SizedBox(height: 12),
                          _ActionRow(
                            sort: _sort,
                            onSort: (v) => setState(() => _sort = v),
                            onExport: _exportServices,
                          ),
                          const SizedBox(height: 14),
                          _StatsGrid(
                            total: _services.length,
                            avg: avg,
                            min: min,
                            max: max,
                            filtered: filtered.length,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Container(
                                width: 4,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF26204A),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Clinical Services',
                                style: portalText(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEEDF0),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${filtered.length}',
                                  style: portalText(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF26204A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                  if (_isLoading && _services.isEmpty)
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 32),
                      sliver: SliverToBoxAdapter(child: _ServicesShimmerList()),
                    )
                  else if (filtered.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(
                          'No services found',
                          style: portalText(
                            fontSize: 14,
                            color: OpColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                      sliver: SliverList.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          final service = filtered[i];
                          return _ServiceCard(
                            service: service,
                            onView: () => _view(service),
                            onEdit: () => _openForm(service),
                            onDelete: () => _delete(service),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment(-0.8, -1),
          end: Alignment(1, 1),
          colors: OpColors.heroGradient,
        ),
        boxShadow: [
          BoxShadow(
            color: OpColors.primary.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SERVICE CATALOG',
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.85),
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Clinical Services',
                  style: portalText(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage pricing & service items',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onAdd,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.add_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Add Service',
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
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 18,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              style: portalText(
                fontSize: 12.5,
                color: const Color(0xFF0F172A),
              ),
              decoration: InputDecoration(
                hintText: 'Search service name, price, description...',
                hintStyle: portalText(
                  fontSize: 12.5,
                  color: const Color(0xFF94A3B8),
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: controller.clear,
              child: const Icon(
                Icons.close_rounded,
                size: 18,
                color: Color(0xFF94A3B8),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.sort,
    required this.onSort,
    required this.onExport,
  });

  final String sort;
  final ValueChanged<String> onSort;
  final VoidCallback onExport;

  static const _options = [
    'Default',
    'Name A-Z',
    'Name Z-A',
    'Price Low-High',
    'Price High-Low',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < _options.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: GestureDetector(
                  onTap: () => onSort(_options[i]),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: sort == _options[i]
                          ? const LinearGradient(
                              colors: [Color(0xFF26204A), Color(0xFF3B335C)],
                            )
                          : null,
                      color: sort == _options[i] ? null : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: sort == _options[i]
                            ? const Color(0xFF26204A)
                            : const Color(0xFFE2E8F0),
                      ),
                      boxShadow: sort == _options[i]
                          ? const [
                              BoxShadow(
                                color: Color(0x3326204A),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      _options[i] == 'Default'
                          ? 'Default'
                          : _options[i] == 'Name A-Z'
                              ? 'A-Z'
                              : _options[i] == 'Name Z-A'
                                  ? 'Z-A'
                                  : _options[i] == 'Price Low-High'
                                      ? 'Low'
                                      : 'High',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: sort == _options[i]
                            ? Colors.white
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onExport,
            borderRadius: BorderRadius.circular(12),
            child: Ink(
              width: double.infinity,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFF059669), Color(0xFF10B981)],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33059669),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.file_download_outlined,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Export CSV',
                    style: portalText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ServicesShimmerList extends StatelessWidget {
  const _ServicesShimmerList();

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      baseColor: Color(0xFFE8EAF0),
      highlightColor: Color(0xFFF8F9FC),
      child: Column(
        children: [
          _ServiceShimmerCard(),
          SizedBox(height: 12),
          _ServiceShimmerCard(),
          SizedBox(height: 12),
          _ServiceShimmerCard(),
          SizedBox(height: 12),
          _ServiceShimmerCard(),
        ],
      ),
    );
  }
}

class _ServiceShimmerCard extends StatelessWidget {
  const _ServiceShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShimmerBox(width: 42, height: 42, radius: 12),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 160, height: 14),
                    SizedBox(height: 8),
                    ShimmerBox(width: 90, height: 10),
                  ],
                ),
              ),
              ShimmerBox(width: 56, height: 24, radius: 20),
            ],
          ),
          SizedBox(height: 10),
          ShimmerBox(width: double.infinity, height: 40, radius: 10),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: ShimmerBox(width: double.infinity, height: 12)),
              SizedBox(width: 8),
              ShimmerBox(width: 32, height: 28, radius: 8),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({
    required this.total,
    required this.avg,
    required this.min,
    required this.max,
    required this.filtered,
  });

  final int total;
  final int avg;
  final int min;
  final int max;
  final int filtered;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cardWidth = ((width - 36 - 16) / 3).clamp(100.0, 140.0);

    final items = [
      _StatCard(
        width: cardWidth,
        title: 'Total',
        value: '$total',
        subtitle: 'services',
        valueColor: OpColors.heading,
        icon: Icons.layers_rounded,
        iconColor: OpColors.blue,
        iconBg: OpColors.blueTint,
      ),
      _StatCard(
        width: cardWidth,
        title: 'Avg Fee',
        value: '₹$avg',
        subtitle: 'average',
        valueColor: OpColors.green,
        icon: Icons.currency_rupee_rounded,
        iconColor: OpColors.green,
        iconBg: OpColors.greenTint,
      ),
      _StatCard(
        width: cardWidth,
        title: 'Min Fee',
        value: '₹$min',
        subtitle: 'lowest',
        valueColor: OpColors.cyan,
        icon: Icons.trending_down_rounded,
        iconColor: OpColors.cyan,
        iconBg: const Color(0xFFE0F7FA),
      ),
      _StatCard(
        width: cardWidth,
        title: 'Max Fee',
        value: '₹$max',
        subtitle: 'highest',
        valueColor: OpColors.orange,
        icon: Icons.trending_up_rounded,
        iconColor: OpColors.orange,
        iconBg: OpColors.orangeTint,
      ),
      _StatCard(
        width: cardWidth,
        title: 'Filtered',
        value: '$filtered',
        subtitle: 'matching',
        valueColor: OpColors.heading,
        icon: Icons.filter_alt_rounded,
        iconColor: OpColors.green,
        iconBg: OpColors.greenTint,
      ),
    ];

    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => items[i],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.width,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.valueColor,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  final double width;
  final String title;
  final String value;
  final String subtitle;
  final Color valueColor;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8ECF2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: OpColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: portalText(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: valueColor,
                    height: 1.05,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: OpColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: iconColor),
          ),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final OpServiceUi service;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF26204A),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  service.initial,
                  style: portalText(
                    fontSize: 17,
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
                      service.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.category_outlined,
                          size: 12,
                          color: Color(0xFFB45309),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            service.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4.5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFD1FAE5),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  service.priceLabel,
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF059669),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.description_outlined,
                  size: 14,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    service.descriptionLabel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF64748B),
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Divider(
            height: 1,
            thickness: 1,
            color: Color(0xFFF1F5F9),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Created: ',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      TextSpan(
                        text: service.createdAt,
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onView,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Icon(
                    Icons.visibility_outlined,
                    size: 18,
                    color: Color(0xFF3B82F6),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onEdit,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: Color(0xFFF59E0B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onDelete,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: Color(0xFFEF4444),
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

class _ServiceFormSheet extends StatefulWidget {
  const _ServiceFormSheet({this.existing, this.remote});

  final OpServiceUi? existing;
  final OpServicesRemoteDataSource? remote;

  @override
  State<_ServiceFormSheet> createState() => _ServiceFormSheetState();
}

class _ServiceFormSheetState extends State<_ServiceFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _description;
  late final OpServicesRemoteDataSource _remote;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _remote = widget.remote ?? OpServicesRemoteDataSource();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _price = TextEditingController(text: e == null ? '' : '${e.price}');
    _description = TextEditingController(text: e?.description ?? '');
    void refresh() => setState(() {});
    _name.addListener(refresh);
    _price.addListener(refresh);
    _description.addListener(refresh);
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final name = _name.text.trim();
    final price = int.tryParse(_price.text.trim());
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter service name'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (price == null || price < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid price'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final description = _description.text.trim();

    try {
      final Map<String, dynamic> data;
      if (widget.existing != null) {
        data = await _remote.updateService(
          id: widget.existing!.id,
          name: name,
          price: price,
          description: description,
        );
      } else {
        data = await _remote.addService(
          name: name,
          price: price,
          description: description,
        );
      }
      if (!mounted) return;

      final saved = OpServiceUi.fromJson({
        ...data,
        if (data['_id'] == null &&
            data['id'] == null &&
            widget.existing != null)
          '_id': widget.existing!.id,
        'name': name,
        'price': price,
        'description': description,
        if (widget.existing != null && data['createdAt'] == null)
          'createdAt': widget.existing!.createdAt,
        if (widget.existing != null && data['category'] == null)
          'category': widget.existing!.category,
      });

      Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
          backgroundColor: OpColors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        margin: const EdgeInsets.only(top: 80),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const SizedBox(width: 36),
                Expanded(
                  child: Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 22,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _field(
              label: 'SERVICE NAME',
              required: true,
              controller: _name,
              hint: 'e.g., General Consultation, ECG, Dressing...',
            ),
            const SizedBox(height: 14),
            _field(
              label: 'PRICE (₹)',
              required: true,
              controller: _price,
              hint: 'e.g., 300',
              keyboard: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              prefixText: '₹ ',
            ),
            const SizedBox(height: 14),
            _field(
              label: 'DESCRIPTION',
              controller: _description,
              hint: 'Brief description or clinical notes regarding the service...',
              maxLines: 4,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF26204A),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      const Color(0xFF26204A).withValues(alpha: 0.6),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        widget.existing == null
                            ? 'Add Service'
                            : 'Save Changes',
                        style: portalText(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required String hint,
    bool required = false,
    TextInputType? keyboard,
    List<TextInputFormatter>? inputFormatters,
    String? prefixText,
    int maxLines = 1,
  }) {
    final hasText = controller.text.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: label,
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1E293B),
                  letterSpacing: 0.4,
                ),
              ),
              if (required)
                TextSpan(
                  text: ' *',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF2563EB),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboard,
          inputFormatters: inputFormatters,
          maxLines: maxLines,
          style: portalText(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0F172A),
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: portalText(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF94A3B8),
            ),
            prefixText: prefixText,
            prefixStyle: portalText(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF0F172A),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.fromLTRB(
              14,
              maxLines > 1 ? 14 : 13,
              12,
              maxLines > 1 ? 14 : 13,
            ),
            suffixIcon: hasText
                ? IconButton(
                    onPressed: controller.clear,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Color(0xFF94A3B8),
                    ),
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

class _ServiceDetailSheet extends StatelessWidget {
  const _ServiceDetailSheet({
    required this.service,
    required this.onEdit,
    required this.onDelete,
  });

  final OpServiceUi service;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.90;

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Hero Gradient Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: OpColors.heroGradient,
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Spacer(),
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.close_rounded,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 2,
                            ),
                          ),
                          child: Text(
                            service.initial,
                            style: portalText(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: portalText(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.category_outlined,
                                          size: 11,
                                          color: Colors.white.withValues(alpha: 0.9),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          service.category,
                                          style: portalText(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: service.isActive
                                          ? OpColors.green.withValues(alpha: 0.22)
                                          : OpColors.orange.withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: service.isActive
                                            ? OpColors.green.withValues(alpha: 0.5)
                                            : OpColors.orange.withValues(alpha: 0.5),
                                      ),
                                    ),
                                    child: Text(
                                      service.isActive ? 'Active' : 'Inactive',
                                      style: portalText(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: service.isActive
                                            ? const Color(0xFFBBF7D0)
                                            : const Color(0xFFFED7AA),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Scrollable Details
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16, 14, 16, bottom + 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero Pricing Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x06000000),
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFD1FAE5)),
                              ),
                              child: const Icon(
                                Icons.currency_rupee_rounded,
                                size: 22,
                                color: Color(0xFF059669),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SERVICE FEE / CHARGE',
                                    style: portalText(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: OpColors.muted,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    service.priceLabel,
                                    style: portalText(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFF059669),
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Fixed Fee',
                                style: portalText(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF475569),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Grid of detail tiles
                      Row(
                        children: [
                          Expanded(
                            child: _ServiceDetailTile(
                              icon: Icons.tag_rounded,
                              label: 'Service ID',
                              value: service.id.length > 8
                                  ? service.id.substring(service.id.length - 8)
                                  : (service.id.isEmpty ? '—' : service.id),
                              accent: OpColors.purple,
                              tint: OpColors.purpleTint,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ServiceDetailTile(
                              icon: Icons.calendar_today_outlined,
                              label: 'Created Date',
                              value: service.createdAt.isEmpty ? '—' : service.createdAt,
                              accent: OpColors.blue,
                              tint: OpColors.blueTint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: _ServiceDetailTile(
                              icon: Icons.category_outlined,
                              label: 'Item Type',
                              value: service.category,
                              accent: OpColors.orange,
                              tint: OpColors.orangeTint,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ServiceDetailTile(
                              icon: Icons.verified_outlined,
                              label: 'Status',
                              value: service.isActive ? 'Active' : 'Inactive',
                              accent: service.isActive ? OpColors.green : OpColors.orange,
                              tint: service.isActive ? OpColors.greenTint : OpColors.orangeTint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Clinical Description Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE8ECF2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF26204A).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.notes_rounded,
                                    size: 15,
                                    color: Color(0xFF26204A),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'CLINICAL DESCRIPTION & DETAILS',
                                  style: portalText(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF1E293B),
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
                            const SizedBox(height: 10),
                            Text(
                              service.descriptionLabel,
                              style: portalText(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF334155),
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Actions Row
                      Row(
                        children: [
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: onDelete,
                              borderRadius: BorderRadius.circular(14),
                              child: Ink(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: const Color(0xFFFECACA)),
                                ),
                                child: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 22,
                                  color: Color(0xFFEF4444),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: onEdit,
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: Text(
                                  'Edit Service',
                                  style: portalText(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF26204A),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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

class _ServiceDetailTile extends StatelessWidget {
  const _ServiceDetailTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.tint,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8ECF2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: accent),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: OpColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: OpColors.heading,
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
