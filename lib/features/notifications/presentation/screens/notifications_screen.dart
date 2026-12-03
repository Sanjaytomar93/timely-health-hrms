import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/notifications/domain/failures/notification_failure.dart';
import 'package:timelay_health/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:timelay_health/features/notifications/presentation/bloc/notifications_state.dart';
import 'package:timelay_health/features/notifications/presentation/models/notification_ui_model.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/notification_list_item.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/notification_detail_dialog.dart';
import 'package:timelay_health/core/widgets/portal_back_button.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => NotificationsCubit()..load(),
      child: const _NotificationsView(),
    );
  }
}

class _NotificationsView extends StatefulWidget {
  const _NotificationsView();

  @override
  State<_NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<_NotificationsView> {
  final Set<String> _selected = {};

  bool get _selecting => _selected.isNotEmpty;

  void _toggle(String id) {
    setState(() {
      if (!_selected.add(id)) _selected.remove(id);
    });
  }

  void _toggleAll(List<NotificationUiModel> items) {
    setState(() {
      final ids = items.map((e) => e.id).toSet();
      if (ids.isNotEmpty && ids.every(_selected.contains)) {
        _selected.removeAll(ids);
      } else {
        _selected.addAll(ids);
      }
    });
  }

  Future<void> _delete(List<String> ids) async {
    if (ids.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          ids.length == 1
              ? 'Delete notification?'
              : 'Delete ${ids.length} notifications?',
          style: portalText(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'This cannot be undone.',
          style: portalText(fontSize: 13, color: PortalColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Delete',
              style: portalText(
                color: PortalColors.red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final count = await context
          .read<NotificationsCubit>()
          .deleteNotifications(ids);
      if (!mounted) return;
      setState(() => _selected.removeAll(ids));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$count notification(s) deleted'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on NotificationFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), behavior: SnackBarBehavior.floating),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PortalColors.background,
      body: PortalSafeArea(
        bottom: false,
        child: Column(
          children: [
            const _NotificationsAppBar(),
            Expanded(
              child: BlocConsumer<NotificationsCubit, NotificationsState>(
                listenWhen: (p, c) =>
                    c is NotificationsFailureState && c.allItems.isNotEmpty,
                listener: (context, state) {
                  if (state is NotificationsFailureState) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                builder: (context, state) {
                  final loading =
                      state is NotificationsLoading ||
                      state is NotificationsInitial;
                  final error =
                      state is NotificationsFailureState &&
                          state.allItems.isEmpty
                      ? state.message
                      : null;

                  return Column(
                    children: [
                      if (error == null)
                        _InboxHero(
                          unread: state.counts.unread,
                          total: state.counts.all,
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                        child: _SearchField(
                          value: state.search,
                          onChanged: context
                              .read<NotificationsCubit>()
                              .setSearch,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _FilterRow(
                        filter: state.filter,
                        counts: state.counts,
                        onChanged: context.read<NotificationsCubit>().setFilter,
                      ),
                      if (_selecting)
                        _SelectionActions(
                          count: _selected.length,
                          allSelected:
                              state.items.isNotEmpty &&
                              state.items.every(
                                (e) => _selected.contains(e.id),
                              ),
                          onToggleAll: () => _toggleAll(state.items),
                          onClear: () => setState(_selected.clear),
                          onDelete: () => _delete(_selected.toList()),
                        ),
                      Expanded(
                        child: RefreshIndicator(
                          color: PortalColors.purple,
                          onRefresh: () => context
                              .read<NotificationsCubit>()
                              .load(keepExisting: true),
                          child: loading && state.allItems.isEmpty
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: const [
                                    ShimmerCardList(itemCount: 6),
                                  ],
                                )
                              : error != null
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.all(24),
                                  children: [
                                    const SizedBox(height: 80),
                                    Text(
                                      error,
                                      textAlign: TextAlign.center,
                                      style: portalText(
                                        fontSize: 13,
                                        color: PortalColors.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Center(
                                      child: TextButton(
                                        onPressed: () => context
                                            .read<NotificationsCubit>()
                                            .load(),
                                        child: const Text('Retry'),
                                      ),
                                    ),
                                  ],
                                )
                              : state.items.isEmpty
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    8,
                                    16,
                                    24,
                                  ),
                                  children: const [_EmptyInbox()],
                                )
                              : ListView.separated(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    4,
                                    12,
                                    24,
                                  ),
                                  itemCount: state.items.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final item = state.items[index];
                                    return NotificationListItem(
                                      item: item,
                                      selecting: _selecting,
                                      selected: _selected.contains(item.id),
                                      onToggleSelect: () => _toggle(item.id),
                                      onDelete: () => _delete([item.id]),
                                      onTap: () async {
                                        final cubit = context
                                            .read<NotificationsCubit>();
                                        await cubit.markAsRead(item.id);
                                        if (!context.mounted) return;
                                        final action =
                                            await showNotificationDetailDialog(
                                              context,
                                              item: item,
                                            );
                                        if (!context.mounted) return;
                                        if (action ==
                                            NotificationDetailAction
                                                .goToDashboard) {
                                          EmployeeHomeShell.goToDashboard(
                                            context,
                                          );
                                        }
                                      },
                                    );
                                  },
                                ),
                        ),
                      ),
                    ],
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

class _SelectionActions extends StatelessWidget {
  const _SelectionActions({
    required this.count,
    required this.allSelected,
    required this.onToggleAll,
    required this.onClear,
    required this.onDelete,
  });

  final int count;
  final bool allSelected;
  final VoidCallback onToggleAll;
  final VoidCallback onClear;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 4, 4),
      child: Row(
        children: [
          TextButton(
            onPressed: onToggleAll,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              allSelected ? 'Deselect all' : 'Select all',
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: PortalColors.purple,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$count selected',
            style: portalText(fontSize: 12, color: PortalColors.muted),
          ),
          const Spacer(),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Delete',
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: PortalColors.red,
              size: 20,
            ),
          ),
          IconButton(
            onPressed: onClear,
            tooltip: 'Cancel',
            icon: const Icon(
              Icons.close_rounded,
              color: PortalColors.muted,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationsAppBar extends StatelessWidget {
  const _NotificationsAppBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: PortalColors.surface,
        border: Border(bottom: BorderSide(color: PortalColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      child: Row(
        children: [
          const PortalBackButton(),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Notifications',
                  style: portalText(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: PortalColors.heading,
                    letterSpacing: 0.1,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Your latest updates',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 11,
                    color: PortalColors.muted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          const _NotificationsMoreMenu(),
        ],
      ),
    );
  }
}

class _NotificationsMoreMenu extends StatelessWidget {
  const _NotificationsMoreMenu();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationsCubit, NotificationsState>(
      buildWhen: (previous, current) =>
          previous.counts.unread != current.counts.unread ||
          previous.markingAll != current.markingAll,
      builder: (context, state) {
        final hasUnread = state.counts.unread > 0;
        final enabled = hasUnread && !state.markingAll;
        if (state.markingAll) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: PortalColors.purple,
              ),
            ),
          );
        }
        return PopupMenuButton<String>(
          tooltip: 'More',
          padding: EdgeInsets.zero,
          offset: const Offset(0, 40),
          color: PortalColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onSelected: (value) {
            if (value == 'mark_all_read') _markAll(context);
          },
          itemBuilder: (_) => [
            PopupMenuItem<String>(
              value: 'mark_all_read',
              enabled: enabled,
              child: Row(
                children: [
                  Icon(
                    Icons.done_all_rounded,
                    size: 18,
                    color: enabled ? PortalColors.purple : PortalColors.muted,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Mark all read',
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: enabled
                          ? PortalColors.heading
                          : PortalColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
          child: const Padding(
            padding: EdgeInsets.all(6),
            child: Icon(
              Icons.more_vert_rounded,
              size: 24,
              color: PortalColors.heading,
            ),
          ),
        );
      },
    );
  }

  Future<void> _markAll(BuildContext context) async {
    try {
      await context.read<NotificationsCubit>().markAllAsRead();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications marked as read'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is NotificationFailure
                ? e.message
                : 'Failed to mark all as read.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      style: portalText(fontSize: 13.5, color: PortalColors.heading),
      decoration: InputDecoration(
        hintText: 'Search notifications...',
        hintStyle: portalText(fontSize: 13.5, color: PortalColors.muted),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: PortalColors.muted,
          size: 20,
        ),
        filled: true,
        fillColor: PortalColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: _searchBorder(),
        enabledBorder: _searchBorder(),
        focusedBorder: _searchBorder(PortalColors.purple),
      ),
    );
  }

  OutlineInputBorder _searchBorder([Color? color]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color ?? PortalColors.border),
    );
  }
}

class _InboxHero extends StatelessWidget {
  const _InboxHero({required this.unread, required this.total});

  final int unread;
  final int total;

  @override
  Widget build(BuildContext context) {
    final caughtUp = unread == 0;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [PortalColors.purpleDeep, PortalColors.purpleLight],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: PortalColors.purple.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              caughtUp
                  ? Icons.mark_email_read_rounded
                  : Icons.notifications_active_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  caughtUp ? 'All caught up' : '$unread unread',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  caughtUp
                      ? 'No new updates right now'
                      : 'You have updates waiting',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.82),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  '$total',
                  style: portalText(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
                Text(
                  'total',
                  style: portalText(
                    fontSize: 10,
                    color: Colors.white.withValues(alpha: 0.8),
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

class _EmptyInbox extends StatelessWidget {
  const _EmptyInbox();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: PortalColors.purpleTint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: PortalColors.purple,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No notifications found',
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: PortalColors.heading,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'New leave, attendance, and shift updates will show up here.',
            textAlign: TextAlign.center,
            style: portalText(
              fontSize: 12,
              color: PortalColors.muted,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.filter,
    required this.counts,
    required this.onChanged,
  });

  final NotificationFilter filter;
  final NotificationFilterCounts counts;
  final ValueChanged<NotificationFilter> onChanged;

  static const _tabs = <(NotificationFilter, String)>[
    (NotificationFilter.all, 'All'),
    (NotificationFilter.unread, 'Unread'),
    (NotificationFilter.leaves, 'Leaves'),
    (NotificationFilter.shifts, 'Shifts'),
    (NotificationFilter.attendance, 'Attendance'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: _FilterChip(
                label: _tabs[i].$2,
                count: counts.forFilter(_tabs[i].$1),
                selected: _tabs[i].$1 == filter,
                onTap: () => onChanged(_tabs[i].$1),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? PortalColors.purple : PortalColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? PortalColors.purple : PortalColors.border,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? Colors.white
                        : PortalColors.secondaryText,
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Container(
                constraints: const BoxConstraints(minWidth: 16),
                height: 16,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : PortalColors.background,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? PortalColors.purple : PortalColors.muted,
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
