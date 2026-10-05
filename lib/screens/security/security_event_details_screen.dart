import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SecurityEventDetailsScreen
    extends StatelessWidget {
  final Map<String, dynamic> event;

  final bool isStudentResearcher;

  final Future<void> Function(
    Map<String, dynamic> event,
  ) onAcknowledge;

  final Future<void> Function(
    Map<String, dynamic> event,
  ) onDelete;

  const SecurityEventDetailsScreen({
    super.key,
    required this.event,
    required this.isStudentResearcher,
    required this.onAcknowledge,
    required this.onDelete,
  });

  // ============================================================
  // HELPERS
  // ============================================================

  String _value(
    dynamic value, {
    String fallback = 'Not available',
  }) {
    if (value == null) {
      return fallback;
    }

    final text =
        value.toString().trim();

    if (text.isEmpty) {
      return fallback;
    }

    return text;
  }

  String _humanize(String value) {
    return value
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .split(' ')
        .where(
          (word) => word.isNotEmpty,
        )
        .map(
          (word) =>
              '${word[0].toUpperCase()}'
              '${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  String _module() {
    final raw =
        event['module']
            ?.toString()
            .trim();

    if (raw == null ||
        raw.isEmpty) {
      return 'Unknown Module';
    }

    final lower =
        raw.toLowerCase();

    if (lower.contains('rfid') ||
        lower.contains('nfc')) {
      return 'RFID/NFC';
    }

    if (lower.contains('infrared') ||
        lower == 'ir') {
      return 'Infrared';
    }

    if (lower.contains('sub-ghz') ||
        lower.contains('sub ghz') ||
        lower == 'rf') {
      return 'Sub-GHz RF';
    }

    if (lower.contains('wi-fi') ||
        lower.contains('wifi') ||
        lower.contains('bluetooth')) {
      return 'Wi-Fi/Bluetooth';
    }

    return raw;
  }

  String _severity() {
    final raw =
        event['severity']
            ?.toString()
            .toLowerCase();

    switch (raw) {
      case 'critical':
        return 'Critical';

      case 'high':
        return 'High';

      case 'medium':
        return 'Medium';

      case 'low':
        return 'Low';

      default:
        return 'Info';
    }
  }

  String _eventType() {
    final raw =
        event['type']
            ?.toString()
            .trim();

    if (raw == null ||
        raw.isEmpty) {
      return 'Security Event';
    }

    switch (raw.toLowerCase()) {
      case 'rfid_unexpected_activity':
        return 'Unexpected RFID/NFC Activity';

      case 'infrared_unexpected_activity':
        return 'Unexpected Infrared Activity';

      case 'rf_unexpected_activity':
      case 'subghz_unexpected_activity':
        return 'Unexpected RF Activity';

      case 'wifi_unexpected_activity':
        return 'Unexpected Wi-Fi Activity';

      case 'bluetooth_unexpected_activity':
        return 'Unexpected Bluetooth Activity';

      default:
        return _humanize(raw);
    }
  }

  bool _acknowledged() {
    final value =
        event['acknowledged'];

    if (value is bool) {
      return value;
    }

    return value
            ?.toString()
            .toLowerCase() ==
        'true';
  }

  int _timestampMillis(
    dynamic timestamp,
  ) {
    if (timestamp == null) {
      return 0;
    }

    if (timestamp is int) {
      return timestamp;
    }

    if (timestamp is double) {
      return timestamp.toInt();
    }

    final parsed =
        int.tryParse(
      timestamp.toString(),
    );

    if (parsed != null) {
      return parsed;
    }

    final date =
        DateTime.tryParse(
      timestamp.toString(),
    );

    return date?.millisecondsSinceEpoch ??
        0;
  }

  String _formattedTimestamp() {
    final millis =
        _timestampMillis(
      event['timestamp'],
    );

    if (millis <= 0) {
      return 'Unknown time';
    }

    final date =
        DateTime.fromMillisecondsSinceEpoch(
      millis,
    );

    return DateFormat(
      'dd MMM yyyy • hh:mm a',
    ).format(date);
  }

  IconData _eventIcon() {
    final module =
        _module().toLowerCase();

    if (module.contains('rfid') ||
        module.contains('nfc')) {
      return Icons.contactless;
    }

    if (module.contains('infrared') ||
        module == 'ir') {
      return Icons.wb_sunny_outlined;
    }

    if (module.contains('sub-ghz') ||
        module.contains('rf')) {
      return Icons.cell_tower;
    }

    if (module.contains('wi-fi') ||
        module.contains('wifi') ||
        module.contains('bluetooth')) {
      return Icons.wifi_tethering;
    }

    return Icons.security;
  }

  Color _severityColor(
    ColorScheme colors,
    Brightness brightness,
  ) {
    switch (_severity().toLowerCase()) {
      case 'critical':
      case 'high':
        return colors.error;

      case 'medium':
        return brightness ==
                Brightness.dark
            ? const Color(
                0xFFFFB020,
              )
            : const Color(
                0xFFB77900,
              );

      case 'low':
        return brightness ==
                Brightness.dark
            ? const Color(
                0xFF00D68F,
              )
            : const Color(
                0xFF00875A,
              );

      default:
        return colors.primary;
    }
  }

  String _formatTechnicalValue(
    dynamic value,
  ) {
    if (value == null) {
      return 'Not available';
    }

    if (value is Map ||
        value is List) {
      try {
        return const JsonEncoder
            .withIndent('  ')
            .convert(value);
      } catch (_) {
        return value.toString();
      }
    }

    if (value is bool) {
      return value ? 'Yes' : 'No';
    }

    return value.toString();
  }

  // ============================================================
  // SAFE DESCRIPTION
  // ============================================================

  String _safeDescription() {
    return 'CyberPulse detected security-related '
        'activity in the ${_module()} module.\n\n'
        'Technical and device-sensitive information '
        'is restricted to Student / Researcher accounts.';
  }

  // ============================================================
  // TECHNICAL FIELDS
  // ============================================================

  List<MapEntry<String, dynamic>>
      _technicalFields() {
    final fields =
        <MapEntry<String, dynamic>>[];

    const preferredKeys = [
      'eventId',
      'deviceId',
      'source',
      'frequency',
      'uid',
      'uidLength',
      'cardType',
      'protocol',
      'signalStrength',
      'rawData',
      'detectionMode',
      'requiresInvestigation',
      'limitation',
    ];

    const publicKeys = {
      'type',
      'module',
      'severity',
      'description',
      'timestamp',
      'createdAt',
      'acknowledged',
    };

    final added = <String>{};

    for (final key in preferredKeys) {
      if (event.containsKey(key)) {
        fields.add(
          MapEntry(
            key,
            event[key],
          ),
        );

        added.add(key);
      }
    }

    // Future technical fields are automatically included.
    for (final entry in event.entries) {
      if (added.contains(entry.key)) {
        continue;
      }

      if (publicKeys.contains(entry.key)) {
        continue;
      }

      fields.add(entry);
    }

    return fields;
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    final theme =
        Theme.of(context);

    final colors =
        theme.colorScheme;

    final brightness =
        theme.brightness;

    final background =
        theme.scaffoldBackgroundColor;

    final card =
        colors.surface;

    final text =
        colors.onSurface;

    final muted =
        colors.onSurface.withValues(
      alpha: 0.62,
    );

    final border =
        colors.onSurface.withValues(
      alpha:
          brightness ==
                  Brightness.dark
              ? 0.12
              : 0.10,
    );

    final accent =
        colors.primary;

    final severityColor =
        _severityColor(
      colors,
      brightness,
    );

    final acknowledged =
        _acknowledged();

    return Scaffold(
      backgroundColor:
          background,
      appBar: AppBar(
        backgroundColor:
            background,
        elevation: 0,
        title: const Text(
          'Security Event',
          style: TextStyle(
            fontWeight:
                FontWeight.w700,
          ),
        ),
        actions: [
          if (isStudentResearcher)
            IconButton(
              tooltip:
                  'Event actions',
              icon: const Icon(
                Icons.more_vert,
              ),
              onPressed: () {
                _showActions(
                  context,
                );
              },
            ),
        ],
      ),
      body: ListView(
        padding:
            const EdgeInsets.fromLTRB(
          16,
          8,
          16,
          32,
        ),
        children: [
          _buildHero(
            text,
            muted,
            accent,
            severityColor,
            acknowledged,
          ),

          const SizedBox(
            height: 18,
          ),

          _buildSection(
            title:
                'Event Information',
            icon:
                Icons.info_outline,
            card: card,
            border: border,
            text: text,
            muted: muted,
            child: Column(
              children: [
                _buildInfoRow(
                  'Type',
                  _eventType(),
                  text,
                  muted,
                ),
                _buildDivider(
                  border,
                ),
                _buildInfoRow(
                  'Module',
                  _module(),
                  text,
                  muted,
                ),
                _buildDivider(
                  border,
                ),
                _buildInfoRow(
                  'Severity',
                  _severity(),
                  text,
                  muted,
                  valueColor:
                      severityColor,
                ),
                _buildDivider(
                  border,
                ),
                _buildInfoRow(
                  'Time',
                  _formattedTimestamp(),
                  text,
                  muted,
                ),
                _buildDivider(
                  border,
                ),
                _buildInfoRow(
                  'Status',
                  acknowledged
                      ? 'Acknowledged'
                      : 'Pending Review',
                  text,
                  muted,
                  valueColor:
                      acknowledged
                          ? const Color(
                              0xFF00B87A,
                            )
                          : const Color(
                              0xFFD38B00,
                            ),
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 18,
          ),

          _buildSection(
            title: 'Description',
            icon:
                Icons.description_outlined,
            card: card,
            border: border,
            text: text,
            muted: muted,
            child: Text(
              isStudentResearcher
                  ? _value(
                      event['description'],
                      fallback:
                          'No description available.',
                    )
                  : _safeDescription(),
              style: TextStyle(
                color: muted,
                fontSize: 13,
                height: 1.55,
              ),
            ),
          ),

          const SizedBox(
            height: 18,
          ),

          if (isStudentResearcher) ...[
            _buildSection(
              title:
                  'Technical Information',
              icon: Icons
                  .developer_board_outlined,
              card: card,
              border: border,
              text: text,
              muted: muted,
              child: Builder(
                builder: (context) {
                  final fields =
                      _technicalFields();

                  if (fields.isEmpty) {
                    return Text(
                      'No technical information available.',
                      style:
                          TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    );
                  }

                  return Column(
                    children:
                        fields.map(
                      (entry) {
                        return _buildTechnicalRow(
                          entry.key,
                          entry.value,
                          text,
                          muted,
                        );
                      },
                    ).toList(),
                  );
                },
              ),
            ),

            const SizedBox(
              height: 18,
            ),

            _buildInvestigationSection(
              card,
              border,
              text,
              muted,
              brightness,
            ),

            const SizedBox(
              height: 18,
            ),

            _buildActionButtons(
              context,
              acknowledged,
              colors,
            ),
          ] else
            _buildSafeNotice(
              card,
              border,
              text,
              muted,
              accent,
            ),
        ],
      ),
    );
  }

  // ============================================================
  // HERO
  // ============================================================

  Widget _buildHero(
    Color text,
    Color muted,
    Color accent,
    Color severityColor,
    bool acknowledged,
  ) {
    return Container(
      padding:
          const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient:
            LinearGradient(
          colors: [
            severityColor.withValues(
              alpha: 0.16,
            ),
            severityColor.withValues(
              alpha: 0.04,
            ),
          ],
        ),
        borderRadius:
            BorderRadius.circular(22),
        border: Border.all(
          color: severityColor
              .withValues(
            alpha: 0.25,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration:
                BoxDecoration(
              color: severityColor
                  .withValues(
                alpha: 0.12,
              ),
              borderRadius:
                  BorderRadius.circular(
                17,
              ),
            ),
            child: Icon(
              _eventIcon(),
              color:
                  severityColor,
              size: 29,
            ),
          ),
          const SizedBox(
            width: 15,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  _eventType(),
                  style: TextStyle(
                    color: text,
                    fontSize: 17,
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),
                const SizedBox(
                  height: 5,
                ),
                Text(
                  _module(),
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
                const SizedBox(
                  height: 7,
                ),
                Text(
                  _formattedTimestamp(),
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(
                  height: 9,
                ),
                Row(
                  children: [
                    _buildChip(
                      _severity(),
                      severityColor,
                    ),
                    const SizedBox(
                      width: 7,
                    ),
                    _buildChip(
                      acknowledged
                          ? 'Acknowledged'
                          : 'Needs Review',
                      acknowledged
                          ? const Color(
                              0xFF00B87A,
                            )
                          : const Color(
                              0xFFD38B00,
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(
    String label,
    Color color,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration:
          BoxDecoration(
        color:
            color.withValues(
          alpha: 0.10,
        ),
        borderRadius:
            BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight:
              FontWeight.w700,
        ),
      ),
    );
  }

  // ============================================================
  // ACTION MENU
  // ============================================================

  Future<void> _showActions(
    BuildContext context,
  ) async {
    final colors =
        Theme.of(context)
            .colorScheme;

    final acknowledged =
        _acknowledged();

    final action =
        await showModalBottomSheet<
            String>(
      context: context,
      backgroundColor:
          Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding:
              const EdgeInsets.fromLTRB(
            16,
            10,
            16,
            20,
          ),
          decoration:
              BoxDecoration(
            color: colors.surface,
            borderRadius:
                const BorderRadius.vertical(
              top: Radius.circular(
                25,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration:
                      BoxDecoration(
                    color: colors
                        .onSurface
                        .withValues(
                      alpha: 0.15,
                    ),
                    borderRadius:
                        BorderRadius.circular(
                      10,
                    ),
                  ),
                ),

                const SizedBox(
                  height: 16,
                ),

                if (!acknowledged)
                  ListTile(
                    leading: const Icon(
                      Icons
                          .check_circle_outline,
                    ),
                    title: const Text(
                      'Mark as acknowledged',
                    ),
                    onTap: () {
                      Navigator.of(
                        sheetContext,
                      ).pop(
                        'acknowledge',
                      );
                    },
                  ),

                ListTile(
                  leading: Icon(
                    Icons.delete_outline,
                    color:
                        colors.error,
                  ),
                  title: Text(
                    'Delete Alert',
                    style: TextStyle(
                      color:
                          colors.error,
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                  subtitle:
                      const Text(
                    'Permanently remove this event',
                  ),
                  onTap: () {
                    Navigator.of(
                      sheetContext,
                    ).pop(
                      'delete',
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!context.mounted) {
      return;
    }

    if (action == 'acknowledge') {
      await onAcknowledge(
        event,
      );
    }

    if (action == 'delete') {
      await onDelete(
        event,
      );
    }
  }

  // ============================================================
  // SECTION
  // ============================================================

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Color card,
    required Color border,
    required Color text,
    required Color muted,
    required Widget child,
  }) {
    return Container(
      padding:
          const EdgeInsets.all(17),
      decoration:
          BoxDecoration(
        color: card,
        borderRadius:
            BorderRadius.circular(19),
        border: Border.all(
          color: border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: text,
                size: 19,
              ),
              const SizedBox(
                width: 9,
              ),
              Text(
                title,
                style: TextStyle(
                  color: text,
                  fontSize: 14,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 16,
          ),
          child,
        ],
      ),
    );
  }

  // ============================================================
  // INFO ROW
  // ============================================================

  Widget _buildInfoRow(
    String label,
    String value,
    Color text,
    Color muted, {
    Color? valueColor,
  }) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        vertical: 5,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign:
                  TextAlign.right,
              style: TextStyle(
                color:
                    valueColor ?? text,
                fontSize: 12,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TECHNICAL ROW
  // ============================================================

  Widget _buildTechnicalRow(
    String key,
    dynamic value,
    Color text,
    Color muted,
  ) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        vertical: 8,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            _humanize(key),
            style: TextStyle(
              color: muted,
              fontSize: 11,
              fontWeight:
                  FontWeight.w500,
            ),
          ),
          const SizedBox(
            height: 5,
          ),
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.all(10),
            decoration:
                BoxDecoration(
              color:
                  muted.withValues(
                alpha: 0.045,
              ),
              borderRadius:
                  BorderRadius.circular(
                10,
              ),
            ),
            child:
                SelectableText(
              _formatTechnicalValue(
                value,
              ),
              style: TextStyle(
                color: text,
                fontSize: 12,
                fontWeight:
                    FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(
    Color border,
  ) {
    return Divider(
      height: 14,
      color: border,
    );
  }

  // ============================================================
  // INVESTIGATION
  // ============================================================

  Widget _buildInvestigationSection(
    Color card,
    Color border,
    Color text,
    Color muted,
    Brightness brightness,
  ) {
    final requires =
        event['requiresInvestigation'] ==
                true ||
            event['requiresInvestigation']
                    ?.toString()
                    .toLowerCase() ==
                'true';

    final color = requires
        ? (brightness ==
                Brightness.dark
            ? const Color(
                0xFFFFB020,
              )
            : const Color(
                0xFFB77900,
              ))
        : (brightness ==
                Brightness.dark
            ? const Color(
                0xFF00D68F,
              )
            : const Color(
                0xFF00875A,
              ));

    return _buildSection(
      title: 'Investigation',
      icon:
          Icons.manage_search_outlined,
      card: card,
      border: border,
      text: text,
      muted: muted,
      child: Row(
        children: [
          Icon(
            requires
                ? Icons
                    .warning_amber_rounded
                : Icons
                    .check_circle_outline,
            color: color,
            size: 24,
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Text(
              requires
                  ? 'This event is marked for further review.'
                  : 'No further investigation is currently required.',
              style: TextStyle(
                color: muted,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ACTION BUTTONS
  // ============================================================

  Widget _buildActionButtons(
    BuildContext context,
    bool acknowledged,
    ColorScheme colors,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,
      children: [
        if (!acknowledged)
          FilledButton.icon(
            onPressed: () async {
              await onAcknowledge(
                event,
              );
            },
            icon: const Icon(
              Icons
                  .check_circle_outline,
            ),
            label: const Text(
              'Acknowledge Alert',
            ),
            style:
                FilledButton.styleFrom(
              minimumSize:
                  const Size.fromHeight(
                52,
              ),
              backgroundColor:
                  colors.primary,
              foregroundColor:
                  colors.onPrimary,
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
              ),
            ),
          ),

        if (!acknowledged)
          const SizedBox(
            height: 10,
          ),

        // Delete button is visible on the
        // details screen for Student/Researcher.
        OutlinedButton.icon(
          onPressed: () async {
            await onDelete(event);
          },
          icon: Icon(
            Icons.delete_outline,
            color: colors.error,
          ),
          label: Text(
            'Delete Alert',
            style: TextStyle(
              color: colors.error,
            ),
          ),
          style:
              OutlinedButton.styleFrom(
            minimumSize:
                const Size.fromHeight(
              52,
            ),
            side: BorderSide(
              color: colors.error
                  .withValues(
                alpha: 0.45,
              ),
            ),
            shape:
                RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // COMMON USER
  // ============================================================

  Widget _buildSafeNotice(
    Color card,
    Color border,
    Color text,
    Color muted,
    Color accent,
  ) {
    return Container(
      padding:
          const EdgeInsets.all(17),
      decoration:
          BoxDecoration(
        color:
            accent.withValues(
          alpha: 0.06,
        ),
        borderRadius:
            BorderRadius.circular(18),
        border: Border.all(
          color:
              accent.withValues(
            alpha: 0.18,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline,
            color: accent,
            size: 22,
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Technical Details Restricted',
                  style: TextStyle(
                    color: text,
                    fontSize: 13,
                    fontWeight:
                        FontWeight.w700,
                  ),
                ),
                const SizedBox(
                  height: 6,
                ),
                Text(
                  'Device identifiers, raw signal data, '
                  'UIDs, frequencies, protocol details, '
                  'and other technical information are '
                  'available only to Student / Researcher accounts.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                    height: 1.5,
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