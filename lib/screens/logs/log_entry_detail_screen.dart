
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'models/log_entry.dart';

class LogEntryDetailScreen extends StatelessWidget {
  final LogEntry log;
  final bool isStudentResearcher;

  const LogEntryDetailScreen({
    super.key,
    required this.log,
    required this.isStudentResearcher,
  });

  // ============================================================
  // THEME
  // ============================================================

  Color _backgroundColor(BuildContext context) =>
      const Color(0xFF070B14);

  Color _cardColor(BuildContext context) =>
      const Color(0xFF101827);

  Color _primaryText(BuildContext context) =>
      Colors.white;

  Color _secondaryText(BuildContext context) =>
      Colors.white70;

  Color _accentColor(BuildContext context) =>
      const Color(0xFF00FFD1);

  // ============================================================
  // MODULE ICON
  // ============================================================

  IconData _moduleIcon(LogModule module) {
    switch (module) {
      case LogModule.rfidNfc:
        return Icons.nfc;
      case LogModule.infrared:
        return Icons.wb_sunny_outlined;
      case LogModule.subGhzRf:
        return Icons.wifi_tethering;
      case LogModule.wifiBluetooth:
        return Icons.bluetooth;
      case LogModule.controlAction:
        return Icons.touch_app_outlined;
      case LogModule.securityAlert:
        return Icons.security_outlined;
    }
  }

  // ============================================================
  // STATUS
  // ============================================================

  Color _statusColor(LogStatus status) {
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

  String _statusText(LogStatus status) {
    switch (status) {
      case LogStatus.success:
        return 'Success';
      case LogStatus.failed:
        return 'Failed';
      case LogStatus.queued:
        return 'Queued';
      case LogStatus.info:
        return 'Information';
    }
  }

  String _syncText(LogSyncStatus status) {
    switch (status) {
      case LogSyncStatus.synced:
        return 'Synced';
      case LogSyncStatus.bleFallback:
        return 'BLE Fallback';
      case LogSyncStatus.queuedOffline:
        return 'Queued Offline';
    }
  }

  // ============================================================
  // MASK RFID UID FOR COMMON USER
  // ============================================================

  String _maskedUid(String uid) {
    if (uid.length <= 4) {
      return '****';
    }

    final visiblePart = uid.substring(uid.length - 4);

    return '${'*' * (uid.length - 4)}$visiblePart';
  }

  // ============================================================
  // INFORMATION ROW
  // ============================================================

  Widget _infoRow(
    BuildContext context,
    String label,
    String value, {
    bool sensitive = false,
  }) {
    String displayValue = value;

    if (sensitive && !isStudentResearcher) {
      displayValue = _maskedUid(value);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: TextStyle(
                color: _secondaryText(context),
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              displayValue,
              style: TextStyle(
                color: _primaryText(context),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION
  // ============================================================

  Widget _section(
    BuildContext context,
    String title,
    List<Widget> children,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: _accentColor(context),
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          ...children,
        ],
      ),
    );
  }

  // ============================================================
  // IR ACTION LABEL
  // ============================================================

  String _irActionLabel() {
    final value = '${log.action ?? ''} ${log.title}'.toLowerCase();

    if (value.contains('capture')) {
      return 'Remote Button Capture';
    }

    if (value.contains('replay')) {
      return 'Button Replay';
    }

    if (value.contains('identify')) {
      return 'Remote Identification';
    }

    if (value.contains('import')) {
      return 'Remote Profile Import';
    }

    return log.title;
  }

  // ============================================================
  // IR DESCRIPTION
  // ============================================================

  String _irDescription() {
    if (log.description.trim().isEmpty) {
      return 'No additional information available.';
    }

    return log.description;
  }

  // ============================================================
  // RF ACTION LABEL
  // ============================================================

  String _rfActionLabel() {
    final action = (log.action ?? '').toLowerCase();

    if (action.contains('capture')) {
      return 'Signal Capture';
    }

    if (action.contains('transmit') ||
        action.contains('replay')) {
      return 'Signal Transmission';
    }

    return log.title;
  }

  // ============================================================
  // RF DESCRIPTION
  // ============================================================

  String _rfDescription() {
    final remote = log.deviceName?.trim();
    final button = log.buttonName?.trim();

    final parts = <String>[];

    if (remote != null && remote.isNotEmpty) {
      parts.add('Remote: $remote');
    }

    if (button != null && button.isNotEmpty) {
      parts.add('Button: $button');
    }

    parts.add('Result: ${_statusText(log.status)}');

    return parts.join(' • ');
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat(
      'dd MMM yyyy • hh:mm a',
    ).format(log.timestamp);

    return Scaffold(
      backgroundColor: _backgroundColor(context),
      appBar: AppBar(
        backgroundColor: _backgroundColor(context),
        elevation: 0,
        title: const Text(
          'Log Details',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          16,
          8,
          16,
          30,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==================================================
            // HEADER
            // ==================================================

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: _cardColor(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withOpacity(0.06),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _accentColor(context).withOpacity(0.10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      _moduleIcon(log.module),
                      color: _accentColor(context),
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          log.title,
                          style: TextStyle(
                            color: _primaryText(context),
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          log.module.label,
                          style: TextStyle(
                            color: _accentColor(context),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        // RF technical description is hidden
                        // from Common Users.
                        if (log.description.isNotEmpty &&
                            (log.module != LogModule.subGhzRf ||
                                isStudentResearcher)) ...[
                          const SizedBox(height: 8),
                          Text(
                            log.description,
                            style: TextStyle(
                              color: _secondaryText(context),
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ==================================================
            // ACTIVITY STATUS
            // ==================================================

            _section(
              context,
              'Activity Status',
              [
                _infoRow(
                  context,
                  'Status',
                  _statusText(log.status),
                ),
                _infoRow(
                  context,
                  'Sync',
                  _syncText(log.syncStatus),
                ),
                _infoRow(
                  context,
                  'Timestamp',
                  formattedDate,
                ),
              ],
            ),

            // ==================================================
            // RFID / NFC
            // ==================================================

            if (log.module == LogModule.rfidNfc)
              _section(
                context,
                'RFID / NFC Information',
                [
                  if (log.nickname != null)
                    _infoRow(
                      context,
                      'Nickname',
                      log.nickname!,
                    ),
                  if (log.uid != null)
                    _infoRow(
                      context,
                      'UID',
                      log.uid!,
                      sensitive: true,
                    ),
                  if (log.cardType != null)
                    _infoRow(
                      context,
                      'Card Type',
                      log.cardType!,
                    ),
                  _infoRow(
                    context,
                    'Action',
                    log.title,
                  ),
                ],
              ),

            // ==================================================
            // RFID / NFC TECHNICAL INFORMATION
            // ==================================================

            if (isStudentResearcher &&
                log.module == LogModule.rfidNfc &&
                (log.frequency != null ||
                    log.modulation != null ||
                    log.protocol != null))
              _section(
                context,
                'RFID / NFC Technical Information',
                [
                  if (log.frequency != null)
                    _infoRow(
                      context,
                      'Frequency',
                      log.frequency!,
                    ),
                  if (log.modulation != null)
                    _infoRow(
                      context,
                      'Modulation',
                      log.modulation!,
                    ),
                  if (log.protocol != null)
                    _infoRow(
                      context,
                      'Protocol',
                      log.protocol!,
                    ),
                ],
              ),

            // ==================================================
            // INFRARED INFORMATION
            // ==================================================

            if (log.module == LogModule.infrared)
              _section(
                context,
                'Infrared Activity',
                [
                  _infoRow(
                    context,
                    'Action',
                    _irActionLabel(),
                  ),
                  if (log.deviceName != null &&
                      log.deviceName!.isNotEmpty)
                    _infoRow(
                      context,
                      'Appliance',
                      log.deviceName!,
                    ),
                  if (log.buttonName != null &&
                      log.buttonName!.isNotEmpty)
                    _infoRow(
                      context,
                      'Button',
                      log.buttonName!,
                    ),
                  if (log.brand != null && log.brand!.isNotEmpty)
                    _infoRow(
                      context,
                      'Brand',
                      log.brand!,
                    ),
                  if (log.model != null && log.model!.isNotEmpty)
                    _infoRow(
                      context,
                      'Model',
                      log.model!,
                    ),
                  if (log.category != null && log.category!.isNotEmpty)
                    _infoRow(
                      context,
                      'Category',
                      log.category!,
                    ),
                  if (log.buttonCount != null)
                    _infoRow(
                      context,
                      'Imported Buttons',
                      log.buttonCount.toString(),
                    ),
                  _infoRow(
                    context,
                    'Result',
                    _statusText(log.status),
                  ),
                  _infoRow(
                    context,
                    'Details',
                    _irDescription(),
                  ),
                ],
              ),

            // ==================================================
            // INFRARED TECHNICAL INFORMATION
            // Student / Researcher only
            // ==================================================

            if (isStudentResearcher &&
                log.module == LogModule.infrared &&
                (log.protocol != null ||
                    log.protocolId != null ||
                    log.frequency != null ||
                    log.frequencyHz != null ||
                    log.modulation != null ||
                    log.address != null ||
                    log.command != null ||
                    log.bits != null ||
                    log.value != null ||
                    log.timingLength != null ||
                    log.captureType != null ||
                    log.captureId != null ||
                    log.requestId != null ||
                    log.applianceId != null ||
                    log.buttonId != null ||
                    log.triggeredBy != null ||
                    log.globalProfileId != null ||
                    log.sourceFile != null ||
                    log.source != null ||
                    log.matchType != null))
              _section(
                context,
                'Infrared Technical Information',
                [
                  if (log.protocol != null &&
                      log.protocol!.isNotEmpty)
                    _infoRow(
                      context,
                      'Protocol',
                      log.protocol!,
                    ),
                  if (log.protocolId != null &&
                      log.protocolId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Protocol ID',
                      log.protocolId!,
                    ),
                  if (log.frequency != null &&
                      log.frequency!.isNotEmpty)
                    _infoRow(
                      context,
                      'Frequency',
                      log.frequency!,
                    ),
                  if (log.frequencyHz != null)
                    _infoRow(
                      context,
                      'Frequency (Hz)',
                      log.frequencyHz.toString(),
                    ),
                  if (log.modulation != null &&
                      log.modulation!.isNotEmpty)
                    _infoRow(
                      context,
                      'Modulation',
                      log.modulation!,
                    ),
                  if (log.address != null &&
                      log.address!.isNotEmpty)
                    _infoRow(
                      context,
                      'Address',
                      log.address!,
                    ),
                  if (log.command != null &&
                      log.command!.isNotEmpty)
                    _infoRow(
                      context,
                      'Command',
                      log.command!,
                    ),
                  if (log.bits != null)
                    _infoRow(
                      context,
                      'Bits',
                      log.bits.toString(),
                    ),
                  if (log.value != null &&
                      log.value!.isNotEmpty)
                    _infoRow(
                      context,
                      'Signal Value',
                      log.value!,
                    ),
                  if (log.timingLength != null)
                    _infoRow(
                      context,
                      'Raw Timing Length',
                      log.timingLength.toString(),
                    ),
                  if (log.captureType != null &&
                      log.captureType!.isNotEmpty)
                    _infoRow(
                      context,
                      'Capture Type',
                      log.captureType!,
                    ),
                  if (log.captureId != null &&
                      log.captureId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Capture ID',
                      log.captureId!,
                    ),
                  if (log.applianceId != null &&
                      log.applianceId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Appliance ID',
                      log.applianceId!,
                    ),
                  if (log.buttonId != null &&
                      log.buttonId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Button ID',
                      log.buttonId!,
                    ),
                  if (log.matchType != null &&
                      log.matchType!.isNotEmpty)
                    _infoRow(
                      context,
                      'Database Match',
                      log.matchType!,
                    ),
                  if (log.globalProfileId != null &&
                      log.globalProfileId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Global Profile ID',
                      log.globalProfileId!,
                    ),
                  if (log.sourceFile != null &&
                      log.sourceFile!.isNotEmpty)
                    _infoRow(
                      context,
                      'Source File',
                      log.sourceFile!,
                    ),
                  if (log.source != null &&
                      log.source!.isNotEmpty)
                    _infoRow(
                      context,
                      'Source',
                      log.source!,
                    ),
                  if (log.requestId != null &&
                      log.requestId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Request ID',
                      log.requestId!,
                    ),
                  if (log.triggeredBy != null &&
                      log.triggeredBy!.isNotEmpty)
                    _infoRow(
                      context,
                      'Triggered By',
                      log.triggeredBy!,
                    ),
                ],
              ),

            // ==================================================
            // SUB-GHZ RF ACTIVITY
            // Available to all users
            // ==================================================

            if (log.module == LogModule.subGhzRf)
              _section(
                context,
                'Sub-GHz RF Activity',
                [
                  _infoRow(
                    context,
                    'Action',
                    _rfActionLabel(),
                  ),

                  if (log.deviceName != null &&
                      log.deviceName!.isNotEmpty)
                    _infoRow(
                      context,
                      'Remote',
                      log.deviceName!,
                    ),

                  if (log.brand != null &&
                      log.brand!.isNotEmpty)
                    _infoRow(
                      context,
                      'Brand',
                      log.brand!,
                    ),

                  if (log.model != null &&
                      log.model!.isNotEmpty)
                    _infoRow(
                      context,
                      'Model',
                      log.model!,
                    ),

                  if (log.category != null &&
                      log.category!.isNotEmpty)
                    _infoRow(
                      context,
                      'Category',
                      log.category!,
                    ),

                  if (log.buttonName != null &&
                      log.buttonName!.isNotEmpty)
                    _infoRow(
                      context,
                      'Button',
                      log.buttonName!,
                    ),

                  _infoRow(
                    context,
                    'Result',
                    _statusText(log.status),
                  ),

                  _infoRow(
                    context,
                    'Details',
                    _rfDescription(),
                  ),
                ],
              ),

            // ==================================================
            // SUB-GHZ RF TECHNICAL INFORMATION
            // Student / Researcher only
            // ==================================================

            if (isStudentResearcher &&
                log.module == LogModule.subGhzRf)
              _section(
                context,
                'RF Technical Information',
                [
                  if (log.protocol != null &&
                      log.protocol!.isNotEmpty)
                    _infoRow(
                      context,
                      'Protocol',
                      log.protocol!,
                    ),

                  if (log.protocolId != null &&
                      log.protocolId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Protocol ID',
                      log.protocolId!,
                    ),

                  if (log.frequency != null &&
                      log.frequency!.isNotEmpty)
                    _infoRow(
                      context,
                      'Frequency',
                      log.frequency!,
                    ),

                  if (log.frequencyHz != null)
                    _infoRow(
                      context,
                      'Frequency (Hz)',
                      log.frequencyHz.toString(),
                    ),

                  if (log.modulation != null &&
                      log.modulation!.isNotEmpty)
                    _infoRow(
                      context,
                      'Modulation',
                      log.modulation!,
                    ),

                  if (log.bits != null)
                    _infoRow(
                      context,
                      'Bits',
                      log.bits.toString(),
                    ),

                  if (log.timingLength != null)
                    _infoRow(
                      context,
                      'Raw Timing Length',
                      log.timingLength.toString(),
                    ),

                  if (log.captureType != null &&
                      log.captureType!.isNotEmpty)
                    _infoRow(
                      context,
                      'Capture Type',
                      log.captureType!,
                    ),

                  if (log.captureId != null &&
                      log.captureId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Capture ID',
                      log.captureId!,
                    ),

                  if (log.applianceId != null &&
                      log.applianceId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Remote ID',
                      log.applianceId!,
                    ),

                  if (log.buttonId != null &&
                      log.buttonId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Button ID',
                      log.buttonId!,
                    ),

                  if (log.requestId != null &&
                      log.requestId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Request ID',
                      log.requestId!,
                    ),

                  if (log.triggeredBy != null &&
                      log.triggeredBy!.isNotEmpty)
                    _infoRow(
                      context,
                      'Triggered By',
                      log.triggeredBy!,
                    ),

                  if (log.referenceId != null &&
                      log.referenceId!.isNotEmpty)
                    _infoRow(
                      context,
                      'Raw Data Reference',
                      log.referenceId!,
                    ),
                ],
              ),

            // ==================================================
            // OTHER TECHNICAL INFORMATION
            // ==================================================

            if (isStudentResearcher &&
                log.module != LogModule.rfidNfc &&
                log.module != LogModule.infrared &&
                log.module != LogModule.subGhzRf &&
                (log.frequency != null ||
                    log.modulation != null ||
                    log.protocol != null))
              _section(
                context,
                'Technical Information',
                [
                  if (log.frequency != null)
                    _infoRow(
                      context,
                      'Frequency',
                      log.frequency!,
                    ),
                  if (log.modulation != null)
                    _infoRow(
                      context,
                      'Modulation',
                      log.modulation!,
                    ),
                  if (log.protocol != null)
                    _infoRow(
                      context,
                      'Protocol',
                      log.protocol!,
                    ),
                ],
              ),

            // ==================================================
            // WI-FI / BLUETOOTH
            // ==================================================

            if (log.module == LogModule.wifiBluetooth)
              _section(
                context,
                'Wi-Fi / Bluetooth Information',
                [
                  _infoRow(
                    context,
                    'Device',
                    isStudentResearcher
                        ? (log.deviceName ?? 'Unknown device')
                        : 'Unknown device',
                  ),
                  if (isStudentResearcher &&
                      log.macAddress != null)
                    _infoRow(
                      context,
                      'MAC Address',
                      log.macAddress!,
                    ),
                  if (isStudentResearcher &&
                      log.rssi != null)
                    _infoRow(
                      context,
                      'RSSI',
                      '${log.rssi} dBm',
                    ),
                ],
              ),

            // ==================================================
            // CONTROL ACTION
            // ==================================================

            if (log.module == LogModule.controlAction)
              _section(
                context,
                'Control Action',
                [
                  _infoRow(
                    context,
                    'Action',
                    log.title,
                  ),
                  if (isStudentResearcher &&
                      log.triggeredBy != null)
                    _infoRow(
                      context,
                      'Triggered By',
                      log.triggeredBy!,
                    ),
                ],
              ),

            // ==================================================
            // SECURITY ALERT
            // ==================================================

            if (log.module == LogModule.securityAlert)
              _section(
                context,
                'Security Information',
                [
                  _infoRow(
                    context,
                    'Alert',
                    log.description,
                  ),
                ],
              ),

            // ==================================================
            // REFERENCE
            // Student / Researcher only
            // ==================================================

            if (isStudentResearcher &&
                log.referenceId != null &&
                log.referenceId!.isNotEmpty)
              _section(
                context,
                'Reference',
                [
                  _infoRow(
                    context,
                    'Reference ID',
                    log.referenceId!,
                  ),
                ],
              ),

            // ==================================================
            // FINAL STATUS
            // ==================================================

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _statusColor(log.status).withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _statusColor(log.status).withOpacity(0.18),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: _statusColor(log.status),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _statusText(log.status),
                      style: TextStyle(
                        color: _statusColor(log.status),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
