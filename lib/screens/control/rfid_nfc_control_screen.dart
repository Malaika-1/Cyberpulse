
import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../../models/rfid_card.dart';
import '../../services/rfid_service.dart';

class RfidNfcControlScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const RfidNfcControlScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<RfidNfcControlScreen> createState() =>
      _RfidNfcControlScreenState();
}

class _RfidNfcControlScreenState
    extends State<RfidNfcControlScreen> {
  final RfidService _rfidService = RfidService.instance;

  RfidCard? _selectedCard;

  bool _isSending = false;

  String _statusText = 'Ready';
  bool _statusSuccess = false;

  StreamSubscription<DatabaseEvent>? _controlResultSubscription;
  Timer? _controlTimeout;
  String? _activeRequestId;

  // ==============================================================
  // FIREBASE REFERENCES
  // ==============================================================

  DatabaseReference get _deviceStatusRef =>
      FirebaseDatabase.instance
          .ref()
          .child('devices')
          .child(RfidService.deviceId);

  DatabaseReference get _emulateCommandRef =>
      FirebaseDatabase.instance
          .ref()
          .child('commands')
          .child(RfidService.deviceId)
          .child('emulateRequested');

  DatabaseReference get _controlResultRef =>
      FirebaseDatabase.instance
          .ref()
          .child('controlResults')
          .child(RfidService.deviceId);

  @override
  void initState() {
    super.initState();
    _startControlResultListener();
  }

  void _startControlResultListener() {
    _controlResultSubscription = _controlResultRef.onValue.listen((event) {
      final value = event.snapshot.value;
      if (value == null || value is! Map) return;

      final data = Map<dynamic, dynamic>.from(value);
      final requestId = data['requestId']?.toString();

      if (requestId == null ||
          requestId.isEmpty ||
          requestId != _activeRequestId) {
        return;
      }

      final success = data['success'] == true;
      _controlTimeout?.cancel();

      if (!mounted) return;

      setState(() {
        _isSending = false;
        _statusSuccess = success;
        _statusText = success
            ? (data['message']?.toString() ?? 'CyberPulse completed the command.')
            : (data['status']?.toString() ?? 'CyberPulse could not complete the command.');
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'CyberPulse completed the command.'
                : 'CyberPulse failed to complete the command.',
          ),
        ),
      );

      _activeRequestId = null;
    });
  }

  @override
  void dispose() {
    _controlTimeout?.cancel();
    _controlResultSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final isDark =
        theme.brightness == Brightness.dark;

    final background =
        theme.scaffoldBackgroundColor;

    final card = colors.surface;

    final text = colors.onSurface;

    final muted =
        colors.onSurface.withValues(alpha: 0.62);

    final accent = colors.primary;

    final border =
        colors.onSurface.withValues(
      alpha: isDark ? 0.055 : 0.10,
    );

    final field = isDark
        ? const Color(0xFF151E31)
        : const Color(0xFFF0F4F5);

    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        title: Text(
          'RFID/NFC Control',
          style: TextStyle(
            color: text,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      body: StreamBuilder<List<RfidCard>>(
        stream: _rfidService.watchSavedCards(),

        builder: (context, snapshot) {
          final cards =
              snapshot.data ?? [];

          // ========================================================
          // KEEP SELECTED CARD SYNCHRONIZED
          // ========================================================

          if (_selectedCard != null) {
            final updated = cards
                .where(
                  (item) =>
                      item.cardId ==
                      _selectedCard!.cardId,
                )
                .toList();

            if (updated.isNotEmpty) {
              _selectedCard =
                  updated.first;
            } else {
              _selectedCard = null;
            }
          }

          return SingleChildScrollView(
            padding:
                const EdgeInsets.fromLTRB(
              20,
              10,
              20,
              30,
            ),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                // ==================================================
                // HEADER
                // ==================================================

                Text(
                  'RFID / NFC CONTROL',
                  style: TextStyle(
                    color: accent,
                    fontSize: 9,
                    fontWeight:
                        FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  'RFID/NFC Control',
                  style: TextStyle(
                    color: text,
                    fontSize: 27,
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  'Manage authorized RFID/NFC actions using your saved cards.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 23),

                // ==================================================
                // REAL DEVICE STATUS
                // ==================================================

                StreamBuilder<DatabaseEvent>(
                  stream:
                      _deviceStatusRef.onValue,

                  builder:
                      (
                    context,
                    deviceSnapshot,
                  ) {
                    final status =
                        _getDeviceStatus(
                      deviceSnapshot,
                    );

                    return _deviceStatusCard(
                      isOnline:
                          status.isOnline,
                      isLoading:
                          status.isLoading,
                      card: card,
                      text: text,
                      muted: muted,
                      accent: accent,
                      border: border,
                    );
                  },
                ),

                const SizedBox(height: 22),

                // ==================================================
                // SAVED CARDS TITLE
                // ==================================================

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'SAVED CARDS',
                        style: TextStyle(
                          color: muted,
                          fontSize: 10,
                          fontWeight:
                              FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),

                    Text(
                      '${cards.length} card${cards.length == 1 ? '' : 's'}',
                      style: TextStyle(
                        color: muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 11),

                // ==================================================
                // EMPTY
                // ==================================================

                if (cards.isEmpty)
                  _emptyState(
                    card: card,
                    text: text,
                    muted: muted,
                  ),

                // ==================================================
                // SAVED CARDS
                // ==================================================

                if (cards.isNotEmpty)
                  ...cards.map(
                    (rfidCard) =>
                        _savedCardTile(
                      context,
                      rfidCard,
                      card: card,
                      text: text,
                      muted: muted,
                      accent: accent,
                      border: border,
                    ),
                  ),

                // ==================================================
                // SELECTED CARD
                // ==================================================

                if (_selectedCard != null) ...[
                  const SizedBox(height: 12),

                  StreamBuilder<DatabaseEvent>(
                    stream:
                        _deviceStatusRef.onValue,

                    builder:
                        (
                      context,
                      deviceSnapshot,
                    ) {
                      final status =
                          _getDeviceStatus(
                        deviceSnapshot,
                      );

                      return _selectedCardSection(
                        context,
                        isDeviceOnline:
                            status.isOnline,
                        isDeviceLoading:
                            status.isLoading,
                        card: card,
                        field: field,
                        text: text,
                        muted: muted,
                        accent: accent,
                        border: border,
                      );
                    },
                  ),
                ],

                const SizedBox(height: 20),

                // ==================================================
                // COMMAND STATUS
                // ==================================================

                _commandStatus(
                  card: card,
                  text: text,
                  muted: muted,
                  border: border,
                ),

                const SizedBox(height: 16),

                // ==================================================
                // SAFETY
                // ==================================================

                _safetyNotice(
                  field: field,
                  muted: muted,
                  accent: accent,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ==============================================================
  // DEVICE STATUS
  //
  // SAME LOGIC AS HOME SCREEN
  // lastSeen <= 30 seconds = ONLINE
  // ==============================================================
  
  _DeviceStatus _getDeviceStatus(
    AsyncSnapshot<DatabaseEvent> snapshot,
  ) {
    if (snapshot.connectionState ==
        ConnectionState.waiting) {
      return const _DeviceStatus(
        isOnline: false,
        isLoading: true,
      );
    }

    if (snapshot.hasError) {
      return const _DeviceStatus(
        isOnline: false,
        isLoading: false,
      );
    }

    final value =
        snapshot.data?.snapshot.value;

    if (value == null ||
        value is! Map) {
      return const _DeviceStatus(
        isOnline: false,
        isLoading: false,
      );
    }

    final data =
        Map<dynamic, dynamic>.from(
      value,
    );

    // ------------------------------------------------------------
    // SAME FIELD USED BY HOME SCREEN
    // ------------------------------------------------------------

    final lastSeen =
        _toInt(
      data['lastSeen'],
    );

    if (lastSeen <= 0) {
      return const _DeviceStatus(
        isOnline: false,
        isLoading: false,
      );
    }

    // ------------------------------------------------------------
    // SUPPORT SECONDS + MILLISECONDS
    // ------------------------------------------------------------

    final lastSeenMs =
        lastSeen < 1000000000000
            ? lastSeen * 1000
            : lastSeen;

    final now =
        DateTime.now()
            .millisecondsSinceEpoch;

    final difference =
        now - lastSeenMs;

    final online =
        difference >= 0 &&
        difference <= 30000;

    return _DeviceStatus(
      isOnline: online,
      isLoading: false,
    );
  }

  // ==============================================================
  // INTEGER CONVERSION
  // ==============================================================

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is double) {
      return value.toInt();
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  // ==============================================================
  // DEVICE STATUS CARD
  // ==============================================================

  Widget _deviceStatusCard({
    required bool isOnline,
    required bool isLoading,
    required Color card,
    required Color text,
    required Color muted,
    required Color accent,
    required Color border,
  }) {
    final statusColor = isLoading
        ? Colors.orange
        : isOnline
            ? Colors.green
            : Colors.red;

    final statusText = isLoading
        ? 'Checking...'
        : isOnline
            ? 'Online'
            : 'Offline';

    return Container(
      padding:
          const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: card,
        borderRadius:
            BorderRadius.circular(19),
        border: Border.all(
          color: border,
        ),
      ),

      child: Row(
        children: [
          // --------------------------------------------------------
          // ICON
          // --------------------------------------------------------

          Container(
            width: 46,
            height: 46,

            decoration: BoxDecoration(
              color:
                  accent.withValues(
                alpha: 0.09,
              ),
              borderRadius:
                  BorderRadius.circular(13),
            ),

            child: Icon(
              Icons.contactless_rounded,
              color: accent,
              size: 24,
            ),
          ),

          const SizedBox(width: 13),

          // --------------------------------------------------------
          // DEVICE NAME
          // --------------------------------------------------------

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'CyberPulse ESP32',
                  style: TextStyle(
                    color: text,
                    fontSize: 13,
                    fontWeight:
                        FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'RFID/NFC controller',
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // --------------------------------------------------------
          // LIVE STATUS
          // --------------------------------------------------------

          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 6,
            ),

            decoration: BoxDecoration(
              color:
                  statusColor.withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius.circular(20),
            ),

            child: Row(
              mainAxisSize:
                  MainAxisSize.min,

              children: [
                Container(
                  width: 7,
                  height: 7,

                  decoration:
                      BoxDecoration(
                    color: statusColor,
                    shape:
                        BoxShape.circle,
                  ),
                ),

                const SizedBox(width: 5),

                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight:
                        FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // SAVED CARD TILE
  // ==============================================================

  Widget _savedCardTile(
    BuildContext context,
    RfidCard rfidCard, {
    required Color card,
    required Color text,
    required Color muted,
    required Color accent,
    required Color border,
  }) {
    final isSelected =
        _selectedCard?.cardId ==
            rfidCard.cardId;

    return Material(
      color: Colors.transparent,

      child: InkWell(
        onTap: () {
          setState(() {
            _selectedCard = rfidCard;

            _statusText =
                '${rfidCard.cardName} selected.';

            _statusSuccess = false;
          });
        },

        borderRadius:
            BorderRadius.circular(18),

        child: Container(
          margin:
              const EdgeInsets.only(
            bottom: 10,
          ),

          padding:
              const EdgeInsets.all(15),

          decoration: BoxDecoration(
            color: isSelected
                ? accent.withValues(
                    alpha: 0.08,
                  )
                : card,

            borderRadius:
                BorderRadius.circular(18),

            border: Border.all(
              color: isSelected
                  ? accent.withValues(
                      alpha: 0.35,
                    )
                  : border,

              width:
                  isSelected ? 1.3 : 1,
            ),
          ),

          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,

                decoration:
                    BoxDecoration(
                  color: accent.withValues(
                    alpha: 0.08,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    12,
                  ),
                ),

                child: Icon(
                  Icons.credit_card_rounded,
                  color: accent,
                  size: 21,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            rfidCard.cardName,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,

                            style: TextStyle(
                              color: text,
                              fontSize: 13,
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),
                        ),

                        if (rfidCard.favorite)
                          Icon(
                            Icons
                                .star_rounded,
                            color: accent,
                            size: 17,
                          ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    Text(
                      '${rfidCard.category} • '
                      '${rfidCard.scanCount} scans',
                      style: TextStyle(
                        color: muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Icon(
                isSelected
                    ? Icons
                        .check_circle_rounded
                    : Icons
                        .radio_button_unchecked_rounded,
                color: isSelected
                    ? accent
                    : muted,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==============================================================
  // SELECTED CARD
  // ==============================================================

  Widget _selectedCardSection(
    BuildContext context, {
    required bool isDeviceOnline,
    required bool isDeviceLoading,
    required Color card,
    required Color field,
    required Color text,
    required Color muted,
    required Color accent,
    required Color border,
  }) {
    final selected =
        _selectedCard!;

    return Container(
      padding:
          const EdgeInsets.all(17),

      decoration: BoxDecoration(
        color: card,

        borderRadius:
            BorderRadius.circular(19),

        border: Border.all(
          color:
              accent.withValues(
            alpha: 0.20,
          ),
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          // --------------------------------------------------------
          // SELECTED CARD HEADER
          // --------------------------------------------------------

          Row(
            children: [
              Icon(
                Icons
                    .radio_button_checked_rounded,
                color: accent,
                size: 19,
              ),

              const SizedBox(width: 8),

              Text(
                'Selected Card',
                style: TextStyle(
                  color: text,
                  fontSize: 14,
                  fontWeight:
                      FontWeight.w800,
                ),
              ),

              const Spacer(),

              IconButton(
                onPressed: () {
                  setState(() {
                    _selectedCard = null;
                    _statusText = 'Ready';
                    _statusSuccess = false;
                  });
                },

                icon: Icon(
                  Icons.close_rounded,
                  color: muted,
                  size: 19,
                ),

                tooltip:
                    'Clear selection',
              ),
            ],
          ),

          const SizedBox(height: 12),

          // --------------------------------------------------------
          // CARD INFORMATION
          // --------------------------------------------------------

          Container(
            width: double.infinity,

            padding:
                const EdgeInsets.all(14),

            decoration: BoxDecoration(
              color: field,
              borderRadius:
                  BorderRadius.circular(14),
            ),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,

                      decoration:
                          BoxDecoration(
                        color: accent
                            .withValues(
                          alpha: 0.09,
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(
                          11,
                        ),
                      ),

                      child: Icon(
                        Icons
                            .contactless_rounded,
                        color: accent,
                        size: 20,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        selected.cardName,
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,

                        style: TextStyle(
                          color: text,
                          fontSize: 15,
                          fontWeight:
                              FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                _infoRow(
                  'Category',
                  selected.category,
                  text,
                  muted,
                ),

                _infoRow(
                  'Scans',
                  '${selected.scanCount}',
                  text,
                  muted,
                ),

                if (selected.notes
                    .isNotEmpty)
                  _infoRow(
                    'Notes',
                    selected.notes,
                    text,
                    muted,
                  ),

                // ------------------------------------------------
                // TECHNICAL INFORMATION
                // STUDENT / RESEARCHER ONLY
                // ------------------------------------------------

                if (widget
                    .isStudentResearcher) ...[
                  const SizedBox(height: 8),

                  Divider(
                    color: border,
                    height: 1,
                  ),

                  const SizedBox(height: 10),

                  Text(
                    'TECHNICAL INFORMATION',
                    style: TextStyle(
                      color: muted,
                      fontSize: 9,
                      fontWeight:
                          FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),

                  const SizedBox(height: 9),

                  _infoRow(
                    'UID',
                    selected.uid,
                    text,
                    muted,
                  ),

                  _infoRow(
                    'UID Length',
                    '${selected.uidLength} bytes',
                    text,
                    muted,
                  ),

                  _infoRow(
                    'Type',
                    selected.type,
                    text,
                    muted,
                  ),

                  _infoRow(
                    'Source',
                    selected.source,
                    text,
                    muted,
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 15),

          // --------------------------------------------------------
          // DEVICE CHECKING
          // --------------------------------------------------------

          if (isDeviceLoading) ...[
            Container(
              width: double.infinity,

              padding:
                  const EdgeInsets.all(12),

              decoration: BoxDecoration(
                color: Colors.orange
                    .withValues(
                  alpha: 0.08,
                ),

                borderRadius:
                    BorderRadius.circular(
                  13,
                ),
              ),

              child: Row(
                children: [
                  const SizedBox(
                    width: 15,
                    height: 15,
                    child:
                        CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.orange,
                    ),
                  ),

                  const SizedBox(width: 10),

                  Text(
                    'Checking CyberPulse device status...',
                    style: TextStyle(
                      color: text,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
          ],

          // --------------------------------------------------------
          // DEVICE OFFLINE
          // --------------------------------------------------------

          if (!isDeviceLoading &&
              !isDeviceOnline) ...[
            Container(
              width: double.infinity,

              padding:
                  const EdgeInsets.all(12),

              decoration: BoxDecoration(
                color:
                    Colors.red.withValues(
                  alpha: 0.07,
                ),

                borderRadius:
                    BorderRadius.circular(
                  13,
                ),

                border: Border.all(
                  color:
                      Colors.red.withValues(
                    alpha: 0.15,
                  ),
                ),
              ),

              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  const Icon(
                    Icons
                        .wifi_off_rounded,
                    color: Colors.red,
                    size: 18,
                  ),

                  const SizedBox(width: 9),

                  Expanded(
                    child: Text(
                      'CyberPulse ESP32 is offline. Connect the device before sending a control command.',
                      style: TextStyle(
                        color: text,
                        fontSize: 10,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
          ],

          // --------------------------------------------------------
          // EXECUTE BUTTON
          // --------------------------------------------------------

          SizedBox(
            width: double.infinity,
            height: 49,

            child:
                ElevatedButton.icon(
              onPressed:
                  (_isSending ||
                          isDeviceLoading ||
                          !isDeviceOnline)
                      ? null
                      : () =>
                          _sendControlCommand(
                            context,
                          ),

              icon: _isSending
                  ? const SizedBox(
                      width: 17,
                      height: 17,

                      child:
                          CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(
                      isDeviceOnline
                          ? Icons
                              .play_arrow_rounded
                          : Icons
                              .wifi_off_rounded,
                    ),

              label: Text(
                _isSending
                    ? 'Sending...'
                    : isDeviceLoading
                        ? 'Checking Device...'
                        : isDeviceOnline
                            ? 'Execute RFID/NFC Action'
                            : 'Device Offline',
              ),

              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    accent,

                foregroundColor:
                    Theme.of(context)
                                .brightness ==
                            Brightness.dark
                        ? Colors.black
                        : Colors.white,

                disabledBackgroundColor:
                    isDeviceOnline
                        ? accent.withValues(
                            alpha: 0.45,
                          )
                        : muted.withValues(
                            alpha: 0.16,
                          ),

                disabledForegroundColor:
                    muted,

                elevation: 0,

                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // INFO ROW
  // ==============================================================

  Widget _infoRow(
    String label,
    String value,
    Color text,
    Color muted,
  ) {
    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 7,
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          SizedBox(
            width: 90,

            child: Text(
              label,
              style: TextStyle(
                color: muted,
                fontSize: 10,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: text,
                fontSize: 10,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // COMMAND STATUS
  // ==============================================================

  Widget _commandStatus({
    required Color card,
    required Color text,
    required Color muted,
    required Color border,
  }) {
    return Container(
      width: double.infinity,

      padding:
          const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: card,

        borderRadius:
            BorderRadius.circular(17),

        border: Border.all(
          color: _statusSuccess
              ? Colors.green.withValues(
                  alpha: 0.25,
                )
              : border,
        ),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            _statusSuccess
                ? Icons
                    .check_circle_outline_rounded
                : Icons.info_outline_rounded,

            color: _statusSuccess
                ? Colors.green
                : muted,

            size: 20,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'Command Status',
                  style: TextStyle(
                    color: text,
                    fontSize: 11,
                    fontWeight:
                        FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  _statusText,
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // EMPTY STATE
  // ==============================================================

  Widget _emptyState({
    required Color card,
    required Color text,
    required Color muted,
  }) {
    return Container(
      width: double.infinity,

      padding:
          const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 28,
      ),

      decoration: BoxDecoration(
        color: card,
        borderRadius:
            BorderRadius.circular(19),
      ),

      child: Column(
        children: [
          Icon(
            Icons.contactless_rounded,
            size: 40,
            color: muted,
          ),

          const SizedBox(height: 12),

          Text(
            'No Saved Cards',
            style: TextStyle(
              color: text,
              fontSize: 14,
              fontWeight:
                  FontWeight.w700,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            'Scan an RFID/NFC card and save it before using it from Control Center.',
            textAlign:
                TextAlign.center,

            style: TextStyle(
              color: muted,
              fontSize: 10,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // SAFETY
  // ==============================================================

  Widget _safetyNotice({
    required Color field,
    required Color muted,
    required Color accent,
  }) {
    return Container(
      padding:
          const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: field,

        borderRadius:
            BorderRadius.circular(17),

        border: Border.all(
          color:
              accent.withValues(
            alpha: 0.08,
          ),
        ),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.shield_outlined,
            color: muted,
            size: 19,
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Text(
              'Use RFID/NFC control only with cards, devices, and systems you own or are explicitly authorized to operate.',
              style: TextStyle(
                color: muted,
                fontSize: 10,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // SEND COMMAND
  // ==============================================================

Future<void> _sendControlCommand(
  BuildContext context,
) async {
  final selected = _selectedCard;

  if (selected == null) {
    return;
  }

  setState(() {
    _isSending = true;
    _statusText = 'Sending RFID/NFC command...';
    _statusSuccess = false;
  });

  try {
    final requestId =
        'req_${DateTime.now().millisecondsSinceEpoch}';

    await _emulateCommandRef.set({
      'requested': true,
      'requestId': requestId,
      'cardId': selected.cardId,
      'cardName': selected.cardName,
      'uid': selected.uid,
      'uidLength': selected.uidLength,
      'type': selected.type,
      'module': 'RFID/NFC',
      'source': 'PN532',
    });

    if (!mounted) return;

    setState(() {
      _statusText =
          '${selected.cardName} command sent to CyberPulse.';
      _statusSuccess = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${selected.cardName} command sent.'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    setState(() {
      _statusText = 'Failed to send RFID/NFC command.';
      _statusSuccess = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not send the RFID/NFC command.'),
      ),
    );
  } finally {
    if (mounted) {
      setState(() {
        _isSending = false;
      });
    }
  }
}

}

// ==================================================================
// DEVICE STATUS MODEL
// ==================================================================

class _DeviceStatus {
  final bool isOnline;
  final bool isLoading;

  const _DeviceStatus({
    required this.isOnline,
    required this.isLoading,
  });
}

