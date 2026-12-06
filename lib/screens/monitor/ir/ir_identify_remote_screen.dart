
import 'package:flutter/material.dart';

import '../../../models/ir_remote_profile.dart';
import '../../../services/ir_database_service.dart';
import '../../../services/ir_service.dart';

class IrIdentifyRemoteScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const IrIdentifyRemoteScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<IrIdentifyRemoteScreen> createState() =>
      _IrIdentifyRemoteScreenState();
}

class _IrIdentifyRemoteScreenState
    extends State<IrIdentifyRemoteScreen> {
  final IrService _irService = IrService();
  final IrDatabaseService _databaseService =
      IrDatabaseService();

  bool _identifying = false;
  bool _loadingProfiles = false;
  bool _importing = false;

  Map<String, dynamic>? _capturedSignal;
  List<IrRemoteProfile> _matches = [];

  String? _errorMessage;
  String _matchType = '';

  // ============================================================
  // START IDENTIFICATION
  // ============================================================

  Future<void> _identifyRemote() async {
    if (!widget.isStudentResearcher ||
        _identifying ||
        _loadingProfiles ||
        _importing) {
      return;
    }

    setState(() {
      _identifying = true;
      _capturedSignal = null;
      _matches = [];
      _errorMessage = null;
      _matchType = '';
    });

    try {
      final result = await _irService.identifyRemote();

      if (!mounted) return;

      if (result['success'] != true) {
        setState(() {
          _errorMessage =
              result['message']?.toString() ??
              'Unable to identify the remote.';
        });
        return;
      }

      _capturedSignal = result;

      await _findMatchingProfiles(result);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Identification failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _identifying = false;
        });
      }
    }
  }

  // ============================================================
  // SEARCH DATABASE INDEXES
  // ============================================================

 
Future<void> _findMatchingProfiles(
  Map<String, dynamic> signal,
) async {
  if (!mounted) return;

  setState(() {
    _loadingProfiles = true;
    _errorMessage = null;
    _matches = [];
  });

  try {
    final captureType =
        _readString(signal, ['captureType', 'type'])
            .toLowerCase();

    final protocol = _readString(signal, ['protocol']);
    final address = _readString(signal, ['address']);
    final command = _readString(signal, ['command']);

    var frequency = _readNumber(
      signal,
      ['frequencyHz', 'frequency'],
    );

    final timingLength = _readNumber(
      signal,
      ['timingLength', 'rawLength'],
    );

    List<IrRemoteProfile> profiles = [];

    // ----------------------------------------------------------
    // PARSED SIGNAL MATCHING
    // ----------------------------------------------------------

    if (protocol.isNotEmpty &&
        address.isNotEmpty &&
        command.isNotEmpty) {
      profiles = await _databaseService.findParsedCandidates(
        protocol: protocol,
        address: address,
        command: command,
      );

      if (profiles.isNotEmpty) {
        _matchType = 'Parsed signal index';
      }
    }

    // ----------------------------------------------------------
    // RAW SIGNAL MATCHING
    // ----------------------------------------------------------

    if (profiles.isEmpty &&
        (captureType == 'raw' || timingLength > 0)) {

      // Database index uses Hz.
      // ESP32 may report frequency in kHz.
      if (frequency > 0 && frequency < 1000) {
        frequency *= 1000;
      }

      if (frequency > 0 && timingLength > 0) {
        profiles = await _databaseService.findRawCandidates(
          frequency: frequency,
          timingLength: timingLength,
        );

        if (profiles.isNotEmpty) {
          _matchType = 'Raw signal index';
        }
      }
    }

    if (!mounted) return;

    setState(() {
      _matches = profiles;

      if (profiles.isEmpty) {
        _errorMessage =
            'No matching profiles were found. '
            'Try capturing another button from your remote.';
      }
    });
  } catch (e) {
    if (!mounted) return;

    setState(() {
      _errorMessage = 'Database search failed: $e';
    });
  } finally {
    if (mounted) {
      setState(() {
        _loadingProfiles = false;
      });
    }
  }
}


  // ============================================================
  // IMPORT MATCHED REMOTE
  // ============================================================

  Future<void> _importProfile(
    IrRemoteProfile profile,
  ) async {
    if (_importing || !widget.isStudentResearcher) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Import Remote'),
          content: Text(
            'Import ${profile.brand} ${profile.model} '
            'into your saved appliances?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Import'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _importing = true;
      _errorMessage = null;
    });

    try {
      await _irService.importRemoteProfile(profile);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Remote imported successfully.'),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to import remote: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _importing = false;
        });
      }
    }
  }

  // ============================================================
  // HELPERS
  // ============================================================

  String _readString(
    Map<String, dynamic> data,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = data[key];

      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }

    return '';
  }

  int _readNumber(
    Map<String, dynamic> data,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = data[key];

      if (value is num) return value.toInt();

      if (value != null) {
        final parsed = int.tryParse(value.toString());
        if (parsed != null) return parsed;
      }
    }

    return 0;
  }

  int _rawCount(IrRemoteProfile profile) {
    return profile.buttons.where((button) => button.isRaw).length;
  }

  int _parsedCount(IrRemoteProfile profile) {
    return profile.buttons.where((button) => button.isParsed).length;
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Identify My Remote'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _instructionsCard(),
            const SizedBox(height: 20),
            _identifyButton(),
            const SizedBox(height: 20),

            if (_identifying) _capturingCard(),

            if (_loadingProfiles) _searchingCard(),

            if (_capturedSignal != null &&
                !_identifying &&
                !_loadingProfiles)
              _capturedSignalCard(),

            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              _errorCard(),
            ],

            if (_matches.isNotEmpty) ...[
              const SizedBox(height: 24),
              _resultsHeading(),
              const SizedBox(height: 12),
              ..._matches.map(_profileCard),
            ],

            if (_importing) ...[
              const SizedBox(height: 16),
              const Center(
                child: CircularProgressIndicator(),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text('Importing remote...'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // INSTRUCTIONS
  // ============================================================

  Widget _instructionsCard() {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.settings_remote_rounded,
              size: 42,
              color: colors.primary,
            ),
            const SizedBox(height: 14),
            const Text(
              'Identify your physical remote',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'CyberPulse will capture one infrared signal '
              'from your remote and search the global IR database '
              'for matching profiles.',
            ),
            const SizedBox(height: 16),
            _instructionRow(
              '1',
              'Point your remote towards CyberPulse.',
            ),
            _instructionRow(
              '2',
              'Press any button once when capture starts.',
            ),
            _instructionRow(
              '3',
              'Wait while CyberPulse searches the database.',
            ),
            _instructionRow(
              '4',
              'Select a matching remote to import it.',
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(
                  alpha: 0.35,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This is temporary identification. '
                      'The captured signal will not be saved '
                      'as a permanent appliance button.',
                      style: TextStyle(fontSize: 12),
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

  Widget _instructionRow(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 13,
            child: Text(
              number,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  // ============================================================
  // IDENTIFY BUTTON
  // ============================================================

  Widget _identifyButton() {
    final busy = _identifying || _loadingProfiles || _importing;

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton.icon(
        onPressed: busy ? null : _identifyRemote,
        icon: busy
            ? const SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.radar_rounded),
        label: Text(
          _identifying
              ? 'Waiting for Remote Signal...'
              : _loadingProfiles
                  ? 'Searching Database...'
                  : 'Identify Remote',
        ),
      ),
    );
  }

  // ============================================================
  // CAPTURING STATUS
  // ============================================================

  Widget _capturingCard() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              Icons.sensors_rounded,
              size: 42,
              color: Colors.orange,
            ),
            SizedBox(height: 12),
            Text(
              'Listening for infrared signal',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Point your remote at the CyberPulse IR receiver '
              'and press one button.',
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),
            LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SEARCH STATUS
  // ============================================================

  Widget _searchingCard() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Expanded(
              child: Text(
                'Searching the global IR database...',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CAPTURED SIGNAL DETAILS
  // ============================================================

  Widget _capturedSignalCard() {
    final signal = _capturedSignal!;

    final protocol = _readString(signal, ['protocol']);
    final captureType =
        _readString(signal, ['captureType', 'type']);

    final address = _readString(signal, ['address']);
    final command = _readString(signal, ['command']);

    final frequency = _readNumber(
      signal,
      ['frequency', 'frequencyHz'],
    );

    final timingLength = _readNumber(
      signal,
      ['timingLength', 'rawLength'],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Captured Signal',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            _detailRow('Type', captureType),
            if (protocol.isNotEmpty)
              _detailRow('Protocol', protocol),
            if (address.isNotEmpty)
              _detailRow('Address', address),
            if (command.isNotEmpty)
              _detailRow('Command', command),
            if (frequency > 0)
              _detailRow('Frequency', '$frequency Hz'),
            if (timingLength > 0)
              _detailRow('Timing length', '$timingLength'),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ERROR
  // ============================================================

  Widget _errorCard() {
    return Card(
      color: Theme.of(context)
          .colorScheme
          .errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Text(_errorMessage!),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // RESULTS HEADING
  // ============================================================

  Widget _resultsHeading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Matching Remote Profiles',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${_matches.length} matching profiles • $_matchType',
          style: TextStyle(
            color: Theme.of(context)
                .colorScheme
                .onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // MATCHED PROFILE CARD
  // ============================================================

  Widget _profileCard(IrRemoteProfile profile) {
    final rawCount = _rawCount(profile);
    final parsedCount = _parsedCount(profile);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  child: const Icon(
                    Icons.settings_remote_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.brand,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(profile.model),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: const Icon(
                    Icons.category_outlined,
                    size: 16,
                  ),
                  label: Text(profile.category),
                ),
                Chip(
                  avatar: const Icon(
                    Icons.radio_button_checked,
                    size: 16,
                  ),
                  label: Text('$parsedCount Parsed'),
                ),
                Chip(
                  avatar: const Icon(
                    Icons.graphic_eq,
                    size: 16,
                  ),
                  label: Text('$rawCount Raw'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Total buttons: ${profile.buttons.length}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _importing
                    ? null
                    : () => _importProfile(profile),
                icon: const Icon(Icons.download_rounded),
                label: const Text('Import This Remote'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
