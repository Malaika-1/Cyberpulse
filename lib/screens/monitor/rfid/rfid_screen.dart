import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../services/device_pairing_guard.dart';

import '../../../models/rfid_card.dart';
import '../../../services/rfid_service.dart';

class RfidScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const RfidScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<RfidScreen> createState() => _RfidScreenState();
}

class _RfidScreenState extends State<RfidScreen> {
  final DatabaseReference _database =
      FirebaseDatabase.instance.ref();

  final RfidService _rfidService =
      RfidService.instance;

  final String _deviceId = 'esp32_CP_DEVICE';

  late final DatabaseReference _commandRef;
  late final DatabaseReference _resultRef;
  DatabaseReference? _pairedDeviceRef;

  StreamSubscription<DatabaseEvent>? _resultSubscription;
  StreamSubscription<DatabaseEvent>? _deviceStatusSubscription;
  StreamSubscription<DatabaseEvent>? _pairingSubscription;
  Timer? _deviceStatusTimer;

  late final DatabaseReference _deviceStatusRef;

  bool _isDevicePaired = false;
  bool _isCheckingPairing = true;

  bool _isDeviceOnline = false;
  String _deviceStatus = 'Checking connection...';
  int? _lastSeenMs;

  bool _isScanning = false;
  bool _isProcessing = false;
  bool _isSaving = false;
  bool _isDeleting = false;

  String _status = 'Ready to scan';
  String? _errorMessage;

  String? _uid;
  int? _uidLength;
  String? _cardType;
  String? _source;
  String? _module;
  int? _scannedAt;

  // Firebase ID of the currently saved card.
  String? _savedCardId;

  @override
  void initState() {
    super.initState();

    _uid = FirebaseAuth.instance.currentUser?.uid;

    if (_uid == null) {
      throw Exception('User is not authenticated.');
    }

    _pairedDeviceRef = _database
        .child('users')
        .child(_uid!)
        .child('device');

    _commandRef = _database
        .child('users')
        .child(_uid!)
        .child('rfid')
        .child(_deviceId);

    _resultRef = _database
        .child('users')
        .child(_uid!)
        .child('rfid')
        .child(_deviceId)
        .child('scanResult');

    _deviceStatusRef =
        _database.child('devices').child(_deviceId);

    _listenForPairing();
    _listenForScanResults();
    _listenForDeviceStatus();

    _deviceStatusTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _refreshDeviceStatus(),
    );
  }

  @override
  void dispose() {
    _resultSubscription?.cancel();
    _deviceStatusSubscription?.cancel();
    _pairingSubscription?.cancel();
    _deviceStatusTimer?.cancel();
    super.dispose();
  }

  // ============================================================
  // LISTEN FOR DEVICE PAIRING
  // ============================================================

  void _listenForPairing() {
    final ref = _pairedDeviceRef;
    if (ref == null) {
      _isCheckingPairing = false;
      _isDevicePaired = false;
      _status = 'Device not paired';
      return;
    }

    _pairingSubscription = ref.onValue.listen((event) {
      if (!mounted) return;

      final raw = event.snapshot.value;
      String? pairedId;

      if (raw is Map) {
        pairedId = raw['deviceId']?.toString().trim();
      } else if (raw is String) {
        pairedId = raw.trim();
      }

      final paired = pairedId != null && pairedId.isNotEmpty;

      setState(() {
        _isCheckingPairing = false;
        _isDevicePaired = paired;

        if (!paired && !_isScanning && !_isProcessing) {
          _status = 'Device not paired';
          _errorMessage =
              'Pair your CyberPulse ESP32 before scanning RFID / NFC cards.';
        } else if (paired && _status == 'Device not paired') {
          _status = 'Ready to scan';
          if (_errorMessage ==
              'Pair your CyberPulse ESP32 before scanning RFID / NFC cards.') {
            _errorMessage = null;
          }
        }
      });

      if (!paired && (_isScanning || _isProcessing)) {
        _stopScanBecauseUnpaired();
      }
    }, onError: (_) {
      if (!mounted) return;
      setState(() {
        _isCheckingPairing = false;
        _isDevicePaired = false;
      });
    });
  }

  Future<void> _stopScanBecauseUnpaired() async {
    try {
      await _commandRef.child('scanRequested').set(false);
    } catch (_) {}

    if (!mounted) return;

    if (_isScanning || _isProcessing) {
      setState(() {
        _isScanning = false;
        _isProcessing = false;
        _status = 'Device not paired';
        _errorMessage =
            'Pair your CyberPulse ESP32 before scanning RFID / NFC cards.';
      });
    }
  }

  // ============================================================
  // LISTEN FOR ESP32 RESULT
  // ============================================================

  void _listenForScanResults() {
    _resultSubscription =
        _resultRef.onValue.listen((event) {
      final data = event.snapshot.value;

      if (data == null || data is! Map) {
        return;
      }

      final Map result =
          Map<dynamic, dynamic>.from(data);

      final bool success =
          result['success'] == true;

      if (success) {
        _handleSuccessfulScan(result);
      } else {
        _handleScanFailure(result);
      }
    });
  }

  // ============================================================
  // DEVICE STATUS
  // ============================================================

  void _listenForDeviceStatus() {
    _deviceStatusSubscription =
        _deviceStatusRef.onValue.listen((event) {
      final value = event.snapshot.value;

      if (value is Map) {
        final data = Map<dynamic, dynamic>.from(value);
        _lastSeenMs = _normalizeTimestamp(data['lastSeen']);
        _updateDeviceOnlineState();
      } else {
        _setDeviceOffline('Device is offline');
      }
    });
  }

  void _refreshDeviceStatus() {
    _updateDeviceOnlineState();
  }

  void _updateDeviceOnlineState() {
    final lastSeenMs = _lastSeenMs;
    final now = DateTime.now().millisecondsSinceEpoch;

    final online =
        lastSeenMs != null &&
        now >= lastSeenMs &&
        now - lastSeenMs <= 30000;

    if (!mounted) return;

    if (_isDeviceOnline != online) {
      setState(() {
        _isDeviceOnline = online;
        _deviceStatus = online ? 'Online' : 'Offline';
      });
    } else if (_deviceStatus != (online ? 'Online' : 'Offline')) {
      setState(() {
        _deviceStatus = online ? 'Online' : 'Offline';
      });
    }

    if (!online && (_isScanning || _isProcessing)) {
      _stopScanBecauseOffline();
    }
  }

  void _setDeviceOffline(String status) {
    if (!mounted) return;

    if (_isDeviceOnline || _deviceStatus != status) {
      setState(() {
        _isDeviceOnline = false;
        _deviceStatus = status;
      });
    }

    if (_isScanning || _isProcessing) {
      _stopScanBecauseOffline();
    }
  }

  Future<void> _stopScanBecauseOffline() async {
    try {
      await _commandRef.child('scanRequested').set(false);
    } catch (_) {}

    if (!mounted) return;

    if (_isScanning || _isProcessing) {
      setState(() {
        _isScanning = false;
        _isProcessing = false;
        _status = 'Device is offline';
        _errorMessage =
            'Connect the CyberPulse ESP32 before scanning.';
      });
    }
  }

  int? _normalizeTimestamp(dynamic value) {
    if (value == null) return null;

    int? timestamp;

    if (value is num) {
      timestamp = value.toInt();
    } else {
      timestamp = int.tryParse(value.toString());
    }

    if (timestamp == null || timestamp <= 0) return null;

    // ESP32 normally sends Unix seconds. Firebase/UI may use milliseconds.
    return timestamp < 1000000000000
        ? timestamp * 1000
        : timestamp;
  }

  // ============================================================
  // SUCCESS
  // ============================================================

  void _handleSuccessfulScan(Map result) {
    if (!mounted) return;

    final String? detectedUid =
        result['uid']?.toString();

    setState(() {
      _isScanning = false;
      _isProcessing = false;
      _isSaving = false;
      _isDeleting = false;

      _status = 'RFID / NFC card detected';
      _errorMessage = null;

      _uid = detectedUid;

      _uidLength = result['uidLength'] is int
          ? result['uidLength']
          : int.tryParse(
              result['uidLength']?.toString() ?? '',
            );

      _cardType =
          result['type']?.toString();

      _source =
          result['source']?.toString();

      _module =
          result['module']?.toString();

      _scannedAt = result['scannedAt'] is int
          ? result['scannedAt']
          : int.tryParse(
              result['scannedAt']?.toString() ?? '',
            );

      // New scan is not considered saved yet.
      _savedCardId = null;
    });
  }

  // ============================================================
  // FAILURE
  // ============================================================

  void _handleScanFailure(Map result) {
    if (!mounted) return;

    final String message =
        result['message']?.toString() ??
            'Unable to detect RFID / NFC card.';

    setState(() {
      _isScanning = false;
      _isProcessing = false;
      _isSaving = false;
      _isDeleting = false;

      _errorMessage = message;

      if (message
          .toLowerCase()
          .contains('cancel')) {
        _status = 'Scan cancelled';
      } else if (message
          .toLowerCase()
          .contains('timeout')) {
        _status = 'No card detected';
      } else {
        _status = 'Scan failed';
      }
    });
  }

  // ============================================================
  // START SCAN
  // ============================================================

  Future<void> _startScan() async {
    final pairedDeviceId = await DevicePairingGuard.ensurePaired(
      context,
      actionLabel: 'scan RFID / NFC cards',
    );
    if (pairedDeviceId == null) return;

    if (_isScanning || _isProcessing) {
      return;
    }

    // Never send a scan command while the ESP32 is offline.
    if (!_isDeviceOnline) {
      if (!mounted) return;

      setState(() {
        _status = 'Device is offline';
        _errorMessage =
            'Connect the CyberPulse ESP32 before scanning.';
      });
      return;
    }

    setState(() {
      _isScanning = true;
      _isProcessing = true;

      _status =
          'Place a card near the PN532...';

      _errorMessage = null;

      _uid = null;
      _uidLength = null;
      _cardType = null;
      _source = null;
      _module = null;
      _scannedAt = null;

      _savedCardId = null;
    });

    try {
      await _resultRef.remove();

      await _commandRef
          .child('scanRequested')
          .set(true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isScanning = false;
        _isProcessing = false;
        _status = 'Unable to start scan';
        _errorMessage = e.toString();
      });
    }
  }

  // ============================================================
  // CANCEL / RESET
  // ============================================================

  Future<void> _resetScan() async {
    try {
      await _commandRef
          .child('scanRequested')
          .set(false);
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      _isScanning = false;
      _isProcessing = false;

      _status = (!_isCheckingPairing && !_isDevicePaired)
          ? 'Device not paired'
          : 'Ready to scan';
      _errorMessage = null;

      _uid = null;
      _uidLength = null;
      _cardType = null;
      _source = null;
      _module = null;
      _scannedAt = null;

      _savedCardId = null;
    });
  }

  // ============================================================
  // SAVE CARD DIALOG
  // ============================================================

  Future<void> _showSaveCardDialog() async {
    if (_uid == null || _isSaving || _isDeleting) {
      return;
    }

    final TextEditingController nameController =
        TextEditingController();

    final TextEditingController notesController =
        TextEditingController();

    String selectedCategory = 'Other';

    final categories = <String>[
      'Access',
      'Identification',
      'Transit',
      'Membership',
      'Payment',
      'University',
      'Research',
      'Other',
    ];

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final theme =
            Theme.of(dialogContext);

        final colors =
            theme.colorScheme;

        final isDark =
            theme.brightness ==
                Brightness.dark;

        return StatefulBuilder(
          builder:
              (context, setDialogState) {
            return AlertDialog(
              backgroundColor:
                  colors.surface,

              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(22),
              ),

              title: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration:
                        BoxDecoration(
                      color:
                          colors.primary.withValues(
                        alpha: .12,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons
                          .contactless_rounded,
                      color:
                          colors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Save Card',
                      style: TextStyle(
                        color:
                            colors.onSurface,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),

              content:
                  SingleChildScrollView(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'What is this card?',
                      style: TextStyle(
                        color:
                            colors.onSurface,
                        fontSize: 14,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Give your card a name so you can easily find it later.',
                      style: TextStyle(
                        color: colors
                            .onSurface
                            .withValues(
                          alpha: .62,
                        ),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(height: 18),

                    TextField(
                      controller:
                          nameController,
                      textInputAction:
                          TextInputAction.next,
                      decoration:
                          InputDecoration(
                        hintText:
                            'e.g. University Card',
                        labelText:
                            'Card Name',
                        prefixIcon:
                            const Icon(
                          Icons
                              .badge_outlined,
                        ),
                        filled: true,
                        fillColor:
                            isDark
                                ? const Color(
                                    0xFF151E31,
                                  )
                                : const Color(
                                    0xFFF0F4F5,
                                  ),
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(
                            14,
                          ),
                          borderSide:
                              BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    Text(
                      'Category',
                      style: TextStyle(
                        color:
                            colors.onSurface,
                        fontSize: 13,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 8),

                    DropdownButtonFormField<
                        String>(
                      initialValue:
                          selectedCategory,
                      decoration:
                          InputDecoration(
                        filled: true,
                        fillColor:
                            isDark
                                ? const Color(
                                    0xFF151E31,
                                  )
                                : const Color(
                                    0xFFF0F4F5,
                                  ),
                        prefixIcon:
                            const Icon(
                          Icons
                              .category_outlined,
                        ),
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(
                            14,
                          ),
                          borderSide:
                              BorderSide.none,
                        ),
                      ),
                      items:
                          categories.map(
                        (category) {
                          return DropdownMenuItem<
                              String>(
                            value: category,
                            child:
                                Text(category),
                          );
                        },
                      ).toList(),
                      onChanged:
                          (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedCategory =
                                value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 18),

                    TextField(
                      controller:
                          notesController,
                      maxLines: 3,
                      decoration:
                          InputDecoration(
                        labelText:
                            'Notes (optional)',
                        hintText:
                            'Add something you want to remember...',
                        alignLabelWithHint:
                            true,
                        prefixIcon:
                            const Padding(
                          padding:
                              EdgeInsets.only(
                            bottom: 45,
                          ),
                          child: Icon(
                            Icons
                                .notes_outlined,
                          ),
                        ),
                        filled: true,
                        fillColor:
                            isDark
                                ? const Color(
                                    0xFF151E31,
                                  )
                                : const Color(
                                    0xFFF0F4F5,
                                  ),
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(
                            14,
                          ),
                          borderSide:
                              BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              actionsPadding:
                  const EdgeInsets.fromLTRB(
                20,
                0,
                20,
                18,
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  child:
                      const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: () async {
                    final name =
                        nameController
                            .text
                            .trim();

                    if (name.isEmpty) {
                      ScaffoldMessenger.of(
                        dialogContext,
                      ).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please enter a card name.',
                          ),
                        ),
                      );
                      return;
                    }

                    Navigator.pop(
                      dialogContext,
                    );

                    await _saveCard(
                      name: name,
                      category:
                          selectedCategory,
                      notes:
                          notesController
                              .text
                              .trim(),
                    );
                  },
                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor:
                        colors.primary,
                    foregroundColor:
                        isDark
                            ? Colors.black
                            : Colors.white,
                    elevation: 0,
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        12,
                      ),
                    ),
                  ),
                  child:
                      const Text('Save Card'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    notesController.dispose();
  }

  // ============================================================
  // SAVE CARD
  // ============================================================

  Future<void> _saveCard({
    required String name,
    required String category,
    required String notes,
  }) async {
    if (_uid == null ||
        _isSaving ||
        _isDeleting) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final existing =
          await _rfidService.findCardByUid(
        _uid!,
      );

      if (existing != null) {
        if (!mounted) return;

        setState(() {
          _isSaving = false;
          _savedCardId =
              existing.cardId;
          _status = 'Card already saved';
        });

        await _showExistingCardDialog(
          existing,
        );

        return;
      }

      final cardId =
          await _rfidService.saveCard(
        cardName: name,
        uid: _uid!,
        uidLength:
            _uidLength ?? 0,
        type:
            _cardType ?? 'Unknown',
        source:
            _source ?? 'PN532',
        module:
            _module ?? 'RFID/NFC',
        category:
            category,
        notes:
            notes,
      );

      if (!mounted) return;

      setState(() {
        _savedCardId = cardId;
        _isSaving = false;
        _status = 'Card saved successfully';
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: Colors.white,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$name saved successfully.',
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Could not save card: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // EXISTING CARD
  // ============================================================

  Future<void> _showExistingCardDialog(
    RfidCard card,
  ) async {
    if (!mounted) return;

    final theme =
        Theme.of(context);

    final colors =
        theme.colorScheme;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor:
              colors.surface,

          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(20),
          ),

          title:
              const Text(
            'Card Already Saved',
          ),

          content: Text(
            'This card is already saved as "${card.cardName}".',
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context),
              child:
                  const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // DELETE SAVED CARD
  // ============================================================

  Future<void> _deleteSavedCard() async {
    final cardId = _savedCardId;

    if (cardId == null ||
        _isDeleting ||
        _isSaving) {
      return;
    }

    final theme =
        Theme.of(context);

    final colors =
        theme.colorScheme;

    final confirmed =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor:
              colors.surface,

          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(20),
          ),

          title: Row(
            children: [
              const Icon(
                Icons
                    .delete_outline_rounded,
                color: Colors.red,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Delete Card?',
                  style: TextStyle(
                    color:
                        colors.onSurface,
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),

          content: Text(
            'This saved card will be permanently removed from your saved cards.',
            style: TextStyle(
              color: colors
                  .onSurface
                  .withValues(alpha: .70),
              height: 1.4,
            ),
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
                  const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    Colors.red,
                foregroundColor:
                    Colors.white,
                elevation: 0,
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    12,
                  ),
                ),
              ),
              child:
                  const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      await _rfidService.deleteCard(
        cardId,
      );

      if (!mounted) return;

      setState(() {
        _savedCardId = null;
        _isDeleting = false;
        _status = 'Card deleted';
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.delete_outline,
                color: Colors.white,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Saved card deleted successfully.',
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isDeleting = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Could not delete card: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // FORMAT TIME
  // ============================================================

  String _formatTime(int? timestamp) {
    if (timestamp == null) {
      return 'Not available';
    }

    try {
      final date =
          DateTime.fromMillisecondsSinceEpoch(
        timestamp * 1000,
      );

      return DateFormat(
        'dd MMM yyyy, hh:mm:ss a',
      ).format(date);
    } catch (_) {
      return 'Not available';
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme =
        Theme.of(context);

    final colors =
        theme.colorScheme;

    final bool isDark =
        theme.brightness ==
            Brightness.dark;

    final Color background =
        theme.scaffoldBackgroundColor;

    final Color card =
        colors.surface;

    final Color accent =
        colors.primary;

    final Color text =
        colors.onSurface;

    final Color muted =
        colors.onSurface.withValues(
      alpha: .62,
    );

    final Color border =
        colors.onSurface.withValues(
      alpha: isDark ? .05 : .10,
    );

    return Scaffold(
      backgroundColor:
          background,

      appBar: AppBar(
        backgroundColor:
            background,
        elevation: 0,

        leading:
            IconButton(
          icon: Icon(
            Icons
                .arrow_back_ios_new_rounded,
            color: text,
            size: 20,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),

        title: Text(
          'RFID / NFC',
          style: TextStyle(
            color: text,
            fontWeight:
                FontWeight.w800,
          ),
        ),
      ),

      body:
          SingleChildScrollView(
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
            Text(
              widget
                      .isStudentResearcher
                  ? 'RFID / NFC technical monitoring'
                  : 'Scan and save your supported cards',
              style: TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),

            const SizedBox(
              height: 24,
            ),

            _buildDeviceStatusCard(
              context,
              card,
              accent,
              text,
              muted,
              border,
            ),

            const SizedBox(height: 16),

            _buildScannerCard(
              context,
              card,
              accent,
              text,
              muted,
              border,
              isDark,
            ),

            if (_uid != null) ...[
              const SizedBox(
                height: 20,
              ),

              _buildResultCard(
                context,
                text,
                muted,
                card,
                border,
                accent,
                isDark,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // DEVICE STATUS CARD
  // ============================================================

  Widget _buildDeviceStatusCard(
    BuildContext context,
    Color card,
    Color accent,
    Color text,
    Color muted,
    Color border,
  ) {
    final bool unpaired = !_isCheckingPairing && !_isDevicePaired;
    final online = _isDeviceOnline;
    final statusColor = unpaired
        ? Colors.red
        : _isCheckingPairing
            ? Colors.orange
            : online
                ? Colors.green
                : Colors.red;
    final statusLabel = _isCheckingPairing
        ? 'Checking...'
        : unpaired
            ? 'Unpaired'
            : _deviceStatus;
    final subtitleText = unpaired
        ? 'Device not paired — pair to scan cards'
        : online
            ? 'RFID / NFC reader is ready'
            : 'Connect the device to scan cards';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: .10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              unpaired
                  ? Icons.link_off_rounded
                  : online
                      ? Icons.wifi_rounded
                      : Icons.wifi_off_rounded,
              color: statusColor,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CyberPulse ESP32',
                  style: TextStyle(
                    color: text,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitleText,
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SCANNER CARD
  // ============================================================

  Widget _buildScannerCard(
    BuildContext context,
    Color card,
    Color accent,
    Color text,
    Color muted,
    Color border,
    bool isDark,
  ) {
    final bool canScan =
        !_isCheckingPairing && _isDevicePaired && _isDeviceOnline;

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(22),

      decoration:
          BoxDecoration(
        color: card,
        borderRadius:
            BorderRadius.circular(20),
        border:
            Border.all(
          color: border,
        ),
      ),

      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,

            decoration:
                BoxDecoration(
              color:
                  accent.withValues(
                alpha: .12,
              ),
              shape:
                  BoxShape.circle,
            ),

            child: Icon(
              _isScanning
                  ? Icons.sensors_rounded
                  : Icons
                      .contactless_rounded,
              size: 38,
              color: accent,
            ),
          ),

          const SizedBox(
            height: 18,
          ),

          Text(
            _status,
            textAlign:
                TextAlign.center,
            style: TextStyle(
              color: text,
              fontSize: 17,
              fontWeight:
                  FontWeight.w800,
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          Text(
            _isScanning
                ? 'Keep the card close to the PN532 reader.'
                : (!_isCheckingPairing && !_isDevicePaired)
                    ? 'Pair your CyberPulse ESP32 to enable scanning.'
                    : !_isDeviceOnline
                        ? 'Connect the CyberPulse ESP32 to enable scanning.'
                        : 'Press the button below to scan an RFID / NFC card.',
            textAlign:
                TextAlign.center,
            style: TextStyle(
              color: muted,
              fontSize: 12,
              height: 1.4,
            ),
          ),

          if (_errorMessage != null) ...[
            const SizedBox(
              height: 14,
            ),

            Container(
              width:
                  double.infinity,
              padding:
                  const EdgeInsets.all(12),

              decoration:
                  BoxDecoration(
                color:
                    Colors.red.withValues(
                  alpha: .08,
                ),
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
              ),

              child: Text(
                _errorMessage!,
                textAlign:
                    TextAlign.center,
                style:
                    const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                ),
              ),
            ),
          ],

          const SizedBox(
            height: 22,
          ),

          SizedBox(
            width:
                double.infinity,
            height: 52,

            child:
                ElevatedButton.icon(
              onPressed:
                  _isScanning
                      ? _resetScan
                      : canScan
                          ? _startScan
                          : null,

              icon: Icon(
                _isScanning
                    ? Icons.close
                    : Icons.nfc,
              ),

              label: Text(
                _isScanning
                    ? 'Cancel Scan'
                    : (!_isCheckingPairing && !_isDevicePaired)
                        ? 'Device Unpaired'
                        : 'Scan RFID / NFC',
              ),

              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    accent,
                foregroundColor:
                    isDark
                        ? Colors.black
                        : Colors.white,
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

  // ============================================================
  // RESULT CARD
  // ============================================================

  Widget _buildResultCard(
    BuildContext context,
    Color text,
    Color muted,
    Color card,
    Color border,
    Color accent,
    bool isDark,
  ) {
    final bool isSaved =
        _savedCardId != null;

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(20),

      decoration:
          BoxDecoration(
        color: card,
        borderRadius:
            BorderRadius.circular(20),
        border:
            Border.all(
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
                isSaved
                    ? Icons
                        .verified_rounded
                    : Icons
                        .check_circle_rounded,
                color:
                    isSaved
                        ? accent
                        : Colors.green,
                size: 22,
              ),

              const SizedBox(
                width: 9,
              ),

              Expanded(
                child: Text(
                  isSaved
                      ? 'Card Saved'
                      : 'Card Detected',
                  style: TextStyle(
                    color: text,
                    fontSize: 16,
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 20,
          ),

          // ======================================================
          // COMMON USER
          // ======================================================

          if (!widget
              .isStudentResearcher) ...[
            _infoRow(
              Icons
                  .credit_card_rounded,
              'Card',
              'RFID / NFC card detected',
              text,
              muted,
            ),

            const SizedBox(
              height: 14,
            ),

            _infoRow(
              Icons
                  .access_time_rounded,
              'Scanned',
              _formatTime(
                _scannedAt,
              ),
              text,
              muted,
            ),

            const SizedBox(
              height: 20,
            ),

            if (!isSaved)
              _buildSaveButton(
                accent,
                isDark,
              ),

            if (isSaved) ...[
              _buildSavedBanner(
                accent,
                text,
                muted,
              ),

              const SizedBox(
                height: 12,
              ),

              _buildDeleteButton(
                border,
              ),
            ],
          ]

          // ======================================================
          // STUDENT / RESEARCHER
          // ======================================================

          else ...[
            _infoRow(
              Icons
                  .fingerprint_rounded,
              'UID',
              _uid ?? 'Unknown',
              text,
              muted,
            ),

            const SizedBox(
              height: 14,
            ),

            _infoRow(
              Icons.numbers_rounded,
              'UID Length',
              '${_uidLength ?? '-'} bytes',
              text,
              muted,
            ),

            const SizedBox(
              height: 14,
            ),

            _infoRow(
              Icons.memory_rounded,
              'Technology / Type',
              _cardType ??
                  'Unknown',
              text,
              muted,
            ),

            const SizedBox(
              height: 14,
            ),

            _infoRow(
              Icons.sensors_rounded,
              'Source',
              _source ??
                  'Unknown',
              text,
              muted,
            ),

            const SizedBox(
              height: 14,
            ),

            _infoRow(
              Icons
                  .developer_board_rounded,
              'Module',
              _module ??
                  'Unknown',
              text,
              muted,
            ),

            const SizedBox(
              height: 14,
            ),

            _infoRow(
              Icons
                  .access_time_rounded,
              'Scan Timestamp',
              _formatTime(
                _scannedAt,
              ),
              text,
              muted,
            ),

            const SizedBox(
              height: 20,
            ),

            if (!isSaved)
              _buildSaveButton(
                accent,
                isDark,
              ),

            if (isSaved) ...[
              _buildSavedBanner(
                accent,
                text,
                muted,
              ),

              const SizedBox(
                height: 12,
              ),

              _buildDeleteButton(
                border,
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ============================================================
  // SAVE BUTTON
  // ============================================================

  Widget _buildSaveButton(
    Color accent,
    bool isDark,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 50,

      child:
          ElevatedButton.icon(
        onPressed:
            _isSaving ||
                    _isDeleting
                ? null
                : _showSaveCardDialog,

        icon: _isSaving
            ? const SizedBox(
                width: 18,
                height: 18,
                child:
                    CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
            : const Icon(
                Icons
                    .bookmark_add_outlined,
              ),

        label: Text(
          _isSaving
              ? 'Saving...'
              : 'Save Card',
        ),

        style:
            ElevatedButton.styleFrom(
          backgroundColor:
              accent,
          foregroundColor:
              isDark
                  ? Colors.black
                  : Colors.white,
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
    );
  }

  // ============================================================
  // SAVED BANNER
  // ============================================================

  Widget _buildSavedBanner(
    Color accent,
    Color text,
    Color muted,
  ) {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(13),

      decoration:
          BoxDecoration(
        color:
            accent.withValues(
          alpha: .08,
        ),
        borderRadius:
            BorderRadius.circular(14),
      ),

      child: Row(
        children: [
          Icon(
            Icons
                .check_circle_outline_rounded,
            color: accent,
            size: 20,
          ),

          const SizedBox(
            width: 10,
          ),

          Expanded(
            child: Text(
              'This card is saved to your account.',
              style: TextStyle(
                color: text,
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
  // DELETE BUTTON
  // ============================================================

  Widget _buildDeleteButton(
    Color border,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 48,

      child:
          OutlinedButton.icon(
        onPressed:
            _isDeleting ||
                    _isSaving
                ? null
                : _deleteSavedCard,

        icon: _isDeleting
            ? const SizedBox(
                width: 18,
                height: 18,
                child:
                    CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
            : const Icon(
                Icons
                    .delete_outline_rounded,
                color: Colors.red,
              ),

        label: Text(
          _isDeleting
              ? 'Deleting...'
              : 'Delete Saved Card',
          style:
              const TextStyle(
            color: Colors.red,
            fontWeight:
                FontWeight.w700,
          ),
        ),

        style:
            OutlinedButton.styleFrom(
          side:
              BorderSide(
            color:
                Colors.red.withValues(
              alpha: .35,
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
    );
  }

  // ============================================================
  // INFO ROW
  // ============================================================

  Widget _infoRow(
    IconData icon,
    String title,
    String value,
    Color text,
    Color muted,
  ) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Icon(
          icon,
          color: muted,
          size: 19,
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
                title,
                style: TextStyle(
                  color: muted,
                  fontSize: 11,
                ),
              ),

              const SizedBox(
                height: 3,
              ),

              Text(
                value,
                style: TextStyle(
                  color: text,
                  fontSize: 13,
                  fontWeight:
                      FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}