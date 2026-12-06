import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'models/log_entry.dart';
import 'services/logs_service.dart';
import 'services/rfid_logs_listener.dart';
import 'log_entry_detail_screen.dart';
import 'services/ir_logs_listener.dart';
import 'services/rf_logs_listener.dart';

class LogsScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const LogsScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {

  final LogsService _logsService = LogsService();
  final RfidLogsListener _rfidLogsListener =
      RfidLogsListener();
      final IrLogsListener _irLogsListener =
    IrLogsListener();
    final RfLogsListener _rfLogsListener = RfLogsListener();

  final TextEditingController _searchController =
      TextEditingController();

  LogModule? _selectedModule;
  String _dateFilter = 'Today';

  // ============================================================
  // THEME HELPERS
  // ============================================================

  Color get _cardColor {
    final theme = Theme.of(context);

    if (theme.brightness == Brightness.dark) {
      return const Color(0xFF101827);
    }

    return theme.colorScheme.surface;
  }

  Color get _fieldColor {
    final theme = Theme.of(context);

    if (theme.brightness == Brightness.dark) {
      return const Color(0xFF101827);
    }

    return theme.colorScheme.surfaceContainerHighest;
  }

  Color get _textColor {
    return Theme.of(context).colorScheme.onSurface;
  }

  Color get _mutedColor {
    return Theme.of(context)
        .colorScheme
        .onSurfaceVariant;
  }

  Color get _borderColor {
    final theme = Theme.of(context);

    if (theme.brightness == Brightness.dark) {
      return Colors.white.withOpacity(.08);
    }

    return Colors.black.withOpacity(.08);
  }

  Color get _accentColor {
    return const Color(0xFF00FFD1);
  }

 
 @override
void initState() {
  super.initState();

  _rfidLogsListener.start();
  _irLogsListener.start();
  _rfLogsListener.start();
}

@override
void dispose() {
  _rfidLogsListener.dispose();
  _irLogsListener.dispose();
  _rfLogsListener.dispose();

  _searchController.dispose();

  super.dispose();
}

  // ============================================================
  // FILTER LOGS
  // ============================================================

  List<LogEntry> _filterLogs(
    List<LogEntry> logs,
  ) {
    final query =
        _searchController.text.trim().toLowerCase();

    final now = DateTime.now();

    return logs.where((log) {
      bool containsText(String? value) =>
          value?.toLowerCase().contains(query) ?? false;

      bool containsValue(Object? value) =>
          value?.toString().toLowerCase().contains(query) ?? false;

      final matchesSearch =
          query.isEmpty ||
          containsText(log.title) ||
          containsText(log.description) ||
          containsText(log.module.label) ||
          containsText(log.nickname) ||
          containsText(log.deviceName) ||
          containsText(log.cardType) ||
          containsText(log.protocol) ||
          containsText(log.modulation) ||
          containsText(log.buttonName) ||
          containsText(log.action) ||
          containsText(log.captureType) ||
          containsText(log.requestId) ||
          containsText(log.referenceId) ||
          containsText(log.applianceId) ||
          containsText(log.buttonId) ||
          containsText(log.captureId) ||
          containsText(log.protocolId) ||
          containsText(log.address) ||
          containsText(log.command) ||
          containsText(log.value) ||
          containsText(log.brand) ||
          containsText(log.model) ||
          containsText(log.category) ||
          containsText(log.globalProfileId) ||
          containsText(log.sourceFile) ||
          containsText(log.source) ||
          containsText(log.matchType) ||
          containsText(log.triggeredBy) ||
          containsValue(log.frequencyHz) ||
          containsValue(log.bits) ||
          containsValue(log.timingLength) ||
          containsValue(log.buttonCount);

      final matchesModule =
          _selectedModule == null ||
          log.module == _selectedModule;

      final matchesDate = _matchesDate(
        log.timestamp,
        now,
      );
      

      return matchesSearch &&
          matchesModule &&
          matchesDate;
    }).toList();
  }

  // ============================================================
  // DELETE LOG
  // ============================================================

  Future<bool> _deleteLog(
    LogEntry log,
  ) async {
    try {
      await _logsService.deleteLog(log.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Log deleted'),
            duration: Duration(seconds: 2),
          ),
        );
      }

      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete log'),
          ),
        );
      }

      return false;
    }
  }

  // ============================================================
  // DELETE ALL LOGS
  // ============================================================

  Future<void> _confirmClearAll() async {
    if (!widget.isStudentResearcher) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete all logs?'),
          content: const Text(
            'This will permanently delete ALL CyberPulse logs for this device, '
            'including logs outside the current filters. This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete All'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await _logsService.clearLogs();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All logs deleted successfully'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete all logs'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  // ============================================================
  // DELETE CONFIRMATION
  // ============================================================

  Future<void> _confirmDelete(
    LogEntry log,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Delete log?',
          ),
          content: const Text(
            'This log will be permanently removed.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text(
                'Cancel',
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor:
                    Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: const Text(
                'Delete',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _deleteLog(log);
    }
  }

  // ============================================================
  // DATE FILTER
  // ============================================================

  bool _matchesDate(
    DateTime date,
    DateTime now,
  ) {
    switch (_dateFilter) {
      case 'Today':
        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;

      case 'This Week':
        final start = now.subtract(
          Duration(
            days: now.weekday - 1,
          ),
        );

        final startOfWeek = DateTime(
          start.year,
          start.month,
          start.day,
        );

        return !date.isBefore(
          startOfWeek,
        );

      case 'This Month':
        return date.year == now.year &&
            date.month == now.month;

      case 'All':
        return true;

      default:
        return true;
    }
  }

  // ============================================================
  // RELATIVE TIME
  // ============================================================

  String _relativeTime(
    DateTime time,
  ) {
    final difference =
        DateTime.now().difference(time);

    if (difference.isNegative) {
      return 'Just now';
    }

    if (difference.inSeconds < 60) {
      return 'Just now';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours} hr ago';
    }

    if (difference.inDays == 1) {
      return 'Yesterday';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    }

    return DateFormat(
      'MMM d',
    ).format(time);
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  String _sectionTitle(
    DateTime date,
  ) {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final logDay = DateTime(
      date.year,
      date.month,
      date.day,
    );

    final difference =
        today.difference(logDay).inDays;

    if (difference == 0) {
      return 'Today';
    }

    if (difference == 1) {
      return 'Yesterday';
    }

    return DateFormat(
      'MMM d',
    ).format(date);
  }

  // ============================================================
  // MODULE ICON
  // ============================================================

  IconData _moduleIcon(
    LogModule module,
  ) {
    switch (module) {
      case LogModule.rfidNfc:
        return Icons.contactless;

      case LogModule.infrared:
        return Icons.wb_sunny_outlined;

      case LogModule.subGhzRf:
        return Icons.radio;

      case LogModule.wifiBluetooth:
        return Icons.bluetooth;

      case LogModule.controlAction:
        return Icons.lock_outline;

      case LogModule.securityAlert:
        return Icons.shield_outlined;
    }
  }

  // ============================================================
  // STATUS COLOR
  // ============================================================

  Color _statusColor(
    LogStatus status,
  ) {
    switch (status) {
      case LogStatus.success:
        return Colors.greenAccent;

      case LogStatus.failed:
        return Colors.redAccent;

      case LogStatus.queued:
        return Colors.orangeAccent;

      case LogStatus.info:
        return Colors.blueAccent;
    }
  }

  // ============================================================
  // STATUS LABEL
  // ============================================================

  String _statusLabel(
    LogStatus status,
  ) {
    switch (status) {
      case LogStatus.success:
        return 'Success';

      case LogStatus.failed:
        return 'Failed';

      case LogStatus.queued:
        return 'Queued';

      case LogStatus.info:
        return 'Info';
    }
  }

  // ============================================================
  // GROUP LOGS
  // ============================================================

  Map<String, List<LogEntry>> _groupLogs(
    List<LogEntry> logs,
  ) {
    final grouped =
        <String, List<LogEntry>>{};

    for (final log in logs) {
      final key =
          _sectionTitle(log.timestamp);

      grouped.putIfAbsent(
        key,
        () => [],
      );

      grouped[key]!.add(log);
    }

    return grouped;
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor:
          theme.scaffoldBackgroundColor,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 20,

        title: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              'Logs & History',
              style: TextStyle(
                fontSize: 21,
                fontWeight:
                    FontWeight.w700,
                color: _textColor,
              ),
            ),

            const SizedBox(height: 3),

            Text(
              'Everything CyberPulse has seen and done',
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    FontWeight.w400,
                color: _mutedColor,
              ),
            ),
          ],
        ),

        actions: [
          if (widget.isStudentResearcher)
            IconButton(
              tooltip: 'Delete all logs',
              icon: const Icon(
                Icons.delete_sweep_outlined,
                color: Colors.redAccent,
              ),
              onPressed: _confirmClearAll,
            ),
          const SizedBox(width: 8),
        ],

       
      ),

      body: StreamBuilder<List<LogEntry>>(
        stream: _logsService.logsStream(),

        builder: (
          context,
          snapshot,
        ) {
          if (snapshot.connectionState ==
                  ConnectionState.waiting &&
              !snapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(
                color: _accentColor,
              ),
            );
          }

          if (snapshot.hasError) {
            return _buildErrorState();
          }

          final allLogs =
              snapshot.data ?? [];

          final filteredLogs =
              _filterLogs(allLogs);

          final groupedLogs =
              _groupLogs(filteredLogs);

          return RefreshIndicator(
            color: _accentColor,

            onRefresh: () async {
              setState(() {});

              await Future.delayed(
                const Duration(
                  milliseconds: 500,
                ),
              );
            },

            child: CustomScrollView(
              physics:
                  const AlwaysScrollableScrollPhysics(),

              slivers: [
                // SEARCH
                SliverToBoxAdapter(
                  child: _buildSearch(),
                ),

                // MODULE FILTERS
                SliverToBoxAdapter(
                  child:
                      _buildFilterChips(),
                ),

                // DATE FILTER
                SliverToBoxAdapter(
                  child:
                      _buildDateFilter(),
                ),

                // SUMMARY
                SliverToBoxAdapter(
                  child: _buildSummary(
                    allLogs.length,
                    filteredLogs.length,
                  ),
                ),

                // EMPTY
                if (filteredLogs.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child:
                        _buildEmptyState(),
                  )

                // LOG LIST
                else
                  SliverPadding(
                    padding:
                        const EdgeInsets.fromLTRB(
                      18,
                      4,
                      18,
                      100,
                    ),

                    sliver: SliverList(
                      delegate:
                          SliverChildBuilderDelegate(
                        (
                          context,
                          index,
                        ) {
                          final entries =
                              groupedLogs.entries
                                  .toList();

                          final group =
                              entries[index];

                          return _buildDateGroup(
                            group.key,
                            group.value,
                          );
                        },

                        childCount:
                            groupedLogs.length,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // SEARCH
  // ============================================================

  Widget _buildSearch() {
    return Padding(
      padding:
          const EdgeInsets.fromLTRB(
        18,
        8,
        18,
        14,
      ),

      child: TextField(
        controller:
            _searchController,

        style: TextStyle(
          color: _textColor,
          fontSize: 13,
        ),

        onChanged: (_) {
          setState(() {});
        },

        decoration: InputDecoration(
          hintText:
              'Search logs, devices, actions...',

          hintStyle: TextStyle(
            color: _mutedColor,
            fontSize: 13,
          ),

          prefixIcon: Icon(
            Icons.search,
            color: _mutedColor,
          ),

          suffixIcon:
              _searchController
                      .text
                      .isNotEmpty
                  ? IconButton(
                      icon: Icon(
                        Icons.close,
                        color:
                            _mutedColor,
                      ),
                      onPressed: () {
                        _searchController
                            .clear();

                        setState(() {});
                      },
                    )
                  : null,

          filled: true,

          fillColor: _fieldColor,

          border: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(15),
            borderSide:
                BorderSide.none,
          ),

          enabledBorder:
              OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(15),
            borderSide:
                BorderSide.none,
          ),

          focusedBorder:
              OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(15),
            borderSide: BorderSide(
              color:
                  _accentColor.withOpacity(.45),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // FILTER CHIPS
  // ============================================================

  Widget _buildFilterChips() {
    final modules = [
      LogModule.rfidNfc,
      LogModule.infrared,
      LogModule.subGhzRf,
    ];

    return SizedBox(
      height: 45,

      child: ListView(
        padding:
            const EdgeInsets.symmetric(
          horizontal: 18,
        ),

        scrollDirection:
            Axis.horizontal,

        children: [
          _filterChip(
            label: 'All',
            selected:
                _selectedModule == null,
            onTap: () {
              setState(() {
                _selectedModule =
                    null;
              });
            },
          ),

          ...modules.map(
            (module) => _filterChip(
              label: module.label,
              selected:
                  _selectedModule ==
                      module,
              onTap: () {
                setState(() {
                  _selectedModule =
                      module;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding:
          const EdgeInsets.only(
        right: 8,
      ),

      child: FilterChip(
        label: Text(label),

        selected: selected,

        onSelected: (_) {
          onTap();
        },

        showCheckmark: false,

        backgroundColor:
            _cardColor,

        selectedColor:
            _accentColor.withOpacity(.15),

        side: BorderSide(
          color: selected
              ? _accentColor
              : _borderColor,
        ),

        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight:
              FontWeight.w600,

          color: selected
              ? _accentColor
              : _mutedColor,
        ),
      ),
    );
  }

  // ============================================================
  // DATE FILTER
  // ============================================================

  Widget _buildDateFilter() {
    return Padding(
      padding:
          const EdgeInsets.fromLTRB(
        18,
        14,
        18,
        4,
      ),

      child: Row(
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 16,
            color: _mutedColor,
          ),

          const SizedBox(width: 8),

          DropdownButtonHideUnderline(
            child:
                DropdownButton<String>(
              value: _dateFilter,

              dropdownColor:
                  _cardColor,

              iconEnabledColor:
                  _mutedColor,

              style: TextStyle(
                color: _textColor,
                fontSize: 13,
              ),

              items: const [
                DropdownMenuItem(
                  value: 'Today',
                  child:
                      Text('Today'),
                ),

                DropdownMenuItem(
                  value: 'This Week',
                  child: Text(
                    'This Week',
                  ),
                ),

                DropdownMenuItem(
                  value: 'This Month',
                  child: Text(
                    'This Month',
                  ),
                ),

                DropdownMenuItem(
                  value: 'All',
                  child: Text(
                    'All Time',
                  ),
                ),
              ],

              onChanged: (value) {
                if (value == null) {
                  return;
                }

                setState(() {
                  _dateFilter = value;
                });
              },
            ),
          ),

          const Spacer(),

          if (_selectedModule != null)
            Text(
              _selectedModule!.label,

              style: TextStyle(
                fontSize: 12,
                color:
                    _accentColor,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // SUMMARY
  // ============================================================

  Widget _buildSummary(
    int total,
    int visible,
  ) {
    return Padding(
      padding:
          const EdgeInsets.fromLTRB(
        18,
        12,
        18,
        12,
      ),

      child: Row(
        children: [
          Text(
            '$visible ${visible == 1 ? 'entry' : 'entries'}',

            style: TextStyle(
              fontSize: 13,
              fontWeight:
                  FontWeight.w600,
              color: _textColor,
            ),
          ),

          const Spacer(),

          if (visible != total)
            Text(
              '$total total',

              style: TextStyle(
                fontSize: 12,
                color: _mutedColor,
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // DATE GROUP
  // ============================================================

  Widget _buildDateGroup(
    String title,
    List<LogEntry> logs,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Padding(
          padding:
              const EdgeInsets.only(
            top: 10,
            bottom: 9,
          ),

          child: Text(
            title.toUpperCase(),

            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight:
                  FontWeight.w700,
              color: _mutedColor,
            ),
          ),
        ),

        ...logs.map(
          _buildLogCard,
        ),
      ],
    );
  }

  // ============================================================
  // LOG CARD
  // ============================================================

  Widget _buildLogCard(
    LogEntry log,
  ) {
    final icon =
        _moduleIcon(log.module);

    final statusColor =
        _statusColor(log.status);

    return Dismissible(
      key: ValueKey(log.id),

      direction:
          DismissDirection.endToStart,

      // Swipe left to delete
      confirmDismiss: (_) async {
        if (!widget.isStudentResearcher) {
          ScaffoldMessenger.of(context)
              .showSnackBar(
            const SnackBar(
              content: Text(
                'Only Student/Researcher users can delete logs.',
              ),
            ),
          );

          return false;
        }

        final confirmed =
            await showDialog<bool>(
          context: context,

          builder:
              (dialogContext) {
            return AlertDialog(
              title: const Text(
                'Delete log?',
              ),

              content: const Text(
                'This log will be permanently removed.',
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      false,
                    );
                  },
                  child:
                      const Text(
                    'Cancel',
                  ),
                ),

                FilledButton(
                  style:
                      FilledButton.styleFrom(
                    backgroundColor:
                        Colors.redAccent,
                    foregroundColor:
                        Colors.white,
                  ),

                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      true,
                    );
                  },

                  child:
                      const Text(
                    'Delete',
                  ),
                ),
              ],
            );
          },
        );

        if (confirmed != true) {
          return false;
        }

        return await _deleteLog(log);
      },

      background: Container(
        margin:
            const EdgeInsets.only(
          bottom: 10,
        ),

        padding:
            const EdgeInsets.only(
          right: 24,
        ),

        alignment:
            Alignment.centerRight,

        decoration: BoxDecoration(
          color: Colors.redAccent
              .withOpacity(.15),

          borderRadius:
              BorderRadius.circular(
            16,
          ),
        ),

        child: const Icon(
          Icons.delete_outline,
          color:
              Colors.redAccent,
          size: 28,
        ),
      ),

      child: Padding(
        padding:
            const EdgeInsets.only(
          bottom: 10,
        ),

        child: Material(
          color: _cardColor,

          borderRadius:
              BorderRadius.circular(
            16,
          ),

          child: InkWell(
            borderRadius:
                BorderRadius.circular(
              16,
            ),

            onTap: () {
              _openLogDetails(log);
            },

            child: Padding(
              padding:
                  const EdgeInsets.all(
                14,
              ),

              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,

                children: [
                  // ==================================================
                  // MODULE ICON
                  // ==================================================

                  Container(
                    width: 44,
                    height: 44,

                    decoration:
                        BoxDecoration(
                      color: _accentColor
                          .withOpacity(.08),

                      borderRadius:
                          BorderRadius
                              .circular(
                        13,
                      ),
                    ),

                    child: Icon(
                      icon,
                      color:
                          _accentColor,
                      size: 21,
                    ),
                  ),

                  const SizedBox(
                    width: 13,
                  ),

                  // ==================================================
                  // CONTENT
                  // ==================================================

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,

                      children: [
                        // ==================================================
                        // TITLE + TIME + DELETE
                        // ==================================================

                        Row(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,

                          children: [
                            Expanded(
                              child: Text(
                                log.title,

                                maxLines: 2,

                                overflow:
                                    TextOverflow
                                        .ellipsis,

                                style:
                                    TextStyle(
                                  fontSize: 14,
                                  fontWeight:
                                      FontWeight
                                          .w600,
                                  color:
                                      _textColor,
                                ),
                              ),
                            ),

                            const SizedBox(
                              width: 6,
                            ),

                            Text(
                              _relativeTime(
                                log.timestamp,
                              ),

                              style:
                                  TextStyle(
                                fontSize: 10,
                                color: _mutedColor
                                    .withOpacity(
                                  .7,
                                ),
                              ),
                            ),

                            // ==================================================
                            // DELETE BUTTON
                            // ==================================================

                            if (widget
                                .isStudentResearcher)
                              IconButton(
                                tooltip:
                                    'Delete log',

                                icon:
                                    const Icon(
                                  Icons
                                      .delete_outline,
                                  size: 18,
                                ),

                                color:
                                    Colors.redAccent,

                                padding:
                                    EdgeInsets.zero,

                                constraints:
                                    const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),

                                onPressed:
                                    () {
                                  _confirmDelete(
                                    log,
                                  );
                                },
                              ),
                          ],
                        ),

                        const SizedBox(
                          height: 5,
                        ),

                        // ==================================================
                        // DESCRIPTION
                        // ==================================================

                        Text(
                          log.description,

                          maxLines: 2,

                          overflow:
                              TextOverflow
                                  .ellipsis,

                          style: TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color:
                                _mutedColor,
                          ),
                        ),

                        const SizedBox(
                          height: 9,
                        ),

                        // ==================================================
                        // STATUS + MODULE
                        // ==================================================

                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,

                              decoration:
                                  BoxDecoration(
                                color:
                                    statusColor,
                                shape:
                                    BoxShape
                                        .circle,
                              ),
                            ),

                            const SizedBox(
                              width: 6,
                            ),

                            Text(
                              _statusLabel(
                                log.status,
                              ),

                              style:
                                  TextStyle(
                                fontSize: 10,
                                color:
                                    statusColor,
                                fontWeight:
                                    FontWeight
                                        .w600,
                              ),
                            ),

                            const SizedBox(
                              width: 12,
                            ),

                            Flexible(
                              child: Text(
                                log.module
                                    .label,

                                maxLines: 1,

                                overflow:
                                    TextOverflow
                                        .ellipsis,

                                style:
                                    TextStyle(
                                  fontSize: 10,
                                  color:
                                      _mutedColor,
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
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(32),

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [
            Container(
              width: 72,
              height: 72,

              decoration:
                  BoxDecoration(
                shape: BoxShape.circle,

                color: _accentColor
                    .withOpacity(.07),
              ),

              child: Icon(
                Icons.history_rounded,
                size: 32,
                color: _accentColor,
              ),
            ),

            const SizedBox(
              height: 18,
            ),

            Text(
              'No activity yet',

              style: TextStyle(
                fontSize: 17,
                fontWeight:
                    FontWeight.w700,
                color: _textColor,
              ),
            ),

            const SizedBox(
              height: 7,
            ),

            Text(
              'Logs will appear here as you use CyberPulse.',

              textAlign:
                  TextAlign.center,

              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: _mutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ERROR STATE
  // ============================================================

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(30),

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 45,
              color:
                  Colors.orangeAccent,
            ),

            const SizedBox(
              height: 14,
            ),

            Text(
              'Unable to load logs',

              style: TextStyle(
                fontSize: 17,
                fontWeight:
                    FontWeight.w700,
                color: _textColor,
              ),
            ),

            const SizedBox(
              height: 8,
            ),

            Text(
              'Check your Firebase connection and try again.',

              textAlign:
                  TextAlign.center,

              style: TextStyle(
                color: _mutedColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // OPEN LOG DETAILS
  // ============================================================

  void _openLogDetails(
    LogEntry log,
  ) {
    Navigator.push(
      context,

      MaterialPageRoute(
        builder: (_) =>
            LogEntryDetailScreen(
          log: log,

          isStudentResearcher:
              widget.isStudentResearcher,
        ),
      ),
    );
  }

  // ============================================================
  // EXPORT SHEET
  // ============================================================

  void _showExportSheet(
    BuildContext context,
  ) {
    String format = 'CSV';

    String scope =
        'Current filtered view';

    showModalBottomSheet(
      context: context,

      backgroundColor:
          _cardColor,

      showDragHandle: true,

      isScrollControlled: true,

      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (
            context,
            setSheetState,
          ) {
            return Padding(
              padding:
                  const EdgeInsets.fromLTRB(
                20,
                8,
                20,
                30,
              ),

              child: Column(
                mainAxisSize:
                    MainAxisSize.min,

                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,

                children: [
                  Text(
                    'Export Logs',

                    style: TextStyle(
                      fontSize: 19,
                      fontWeight:
                          FontWeight.w700,
                      color: _textColor,
                    ),
                  ),

                  const SizedBox(
                    height: 20,
                  ),

                  Text(
                    'Format',

                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          FontWeight.w600,
                      color: _mutedColor,
                    ),
                  ),

                  RadioListTile<String>(
                    value: 'CSV',
                    groupValue: format,

                    activeColor:
                        _accentColor,

                    title: Text(
                      'CSV',
                      style: TextStyle(
                        color:
                            _textColor,
                      ),
                    ),

                    onChanged: (value) {
                      if (value ==
                          null) {
                        return;
                      }

                      setSheetState(() {
                        format = value;
                      });
                    },
                  ),

                  RadioListTile<String>(
                    value: 'PDF',
                    groupValue: format,

                    activeColor:
                        _accentColor,

                    title: Text(
                      'PDF',
                      style: TextStyle(
                        color:
                            _textColor,
                      ),
                    ),

                    onChanged: (value) {
                      if (value ==
                          null) {
                        return;
                      }

                      setSheetState(() {
                        format = value;
                      });
                    },
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  Text(
                    'Scope',

                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          FontWeight.w600,
                      color: _mutedColor,
                    ),
                  ),

                  RadioListTile<String>(
                    value:
                        'Current filtered view',

                    groupValue: scope,

                    activeColor:
                        _accentColor,

                    title: Text(
                      'Current filtered view',
                      style: TextStyle(
                        color:
                            _textColor,
                      ),
                    ),

                    onChanged: (value) {
                      if (value ==
                          null) {
                        return;
                      }

                      setSheetState(() {
                        scope = value;
                      });
                    },
                  ),

                  RadioListTile<String>(
                    value: 'All logs',

                    groupValue: scope,

                    activeColor:
                        _accentColor,

                    title: Text(
                      'All logs',
                      style: TextStyle(
                        color:
                            _textColor,
                      ),
                    ),

                    onChanged: (value) {
                      if (value ==
                          null) {
                        return;
                      }

                      setSheetState(() {
                        scope = value;
                      });
                    },
                  ),

                  const SizedBox(
                    height: 12,
                  ),

                  SizedBox(
                    width:
                        double.infinity,

                    child:
                        FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(
                          sheetContext,
                        );

                        ScaffoldMessenger
                                .of(context)
                            .showSnackBar(
                          SnackBar(
                            content: Text(
                              '$format export will be connected next.',
                            ),
                          ),
                        );
                      },

                      icon: const Icon(
                        Icons
                            .file_download_outlined,
                      ),

                      label: const Text(
                        'Export',
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}