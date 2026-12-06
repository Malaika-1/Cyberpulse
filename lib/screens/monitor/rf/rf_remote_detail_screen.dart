
import 'package:flutter/material.dart';

import '../../../models/rf_profile.dart';
import '../../../services/rf_database_service.dart';

class RfRemoteDetailScreen extends StatefulWidget {
  final RfProfile profile;
  final bool isStudentResearcher;

  const RfRemoteDetailScreen({
    super.key,
    required this.profile,
    required this.isStudentResearcher,
  });

  @override
  State<RfRemoteDetailScreen> createState() =>
      _RfRemoteDetailScreenState();
}

class _RfRemoteDetailScreenState
    extends State<RfRemoteDetailScreen> {
  final RfDatabaseService _service = RfDatabaseService();

  bool _importing = false;
  final Set<int> _loadingSignals = {};

  // ============================================================
  // IMPORT REMOTE - AVAILABLE TO EVERYONE
  // ============================================================

  Future<void> _importRemote() async {
    if (_importing) return;

    setState(() => _importing = true);

    try {
      await _service.importRemote(widget.profile);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('RF remote imported successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Import failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _importing = false);
      }
    }
  }

  // ============================================================
  // INSPECT RAW SIGNAL - STUDENT / RESEARCHER ONLY
  // ============================================================

  Future<void> _inspectRawSignal(RfSignal signal) async {
    if (!widget.isStudentResearcher) return;
    if (_loadingSignals.contains(signal.index)) return;

    setState(() => _loadingSignals.add(signal.index));

    try {
      final timings = await _service.loadRawSignal(signal);

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (dialogContext) {
          final colors = Theme.of(context).colorScheme;

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.data_object),
                SizedBox(width: 10),
                Expanded(child: Text('RAW Signal Data')),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dialogInfo(
                    'Frequency',
                    '${signal.frequency} Hz',
                  ),
                  _dialogInfo(
                    'Protocol',
                    signal.protocol,
                  ),
                  _dialogInfo(
                    'Preset',
                    signal.preset,
                  ),
                  _dialogInfo(
                    'Expected values',
                    '${signal.rawDataLength}',
                  ),
                  _dialogInfo(
                    'Loaded values',
                    '${timings.length}',
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'RAW data successfully loaded for inspection.',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load RAW data: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loadingSignals.remove(signal.index));
      }
    }
  }

  // ============================================================
  // DIALOG INFO
  // ============================================================

  Widget _dialogInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not available' : value,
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
  // GENERAL INFO
  // ============================================================

  Widget _info(String label, String value) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not available' : value,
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
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(String title, IconData icon) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 10),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SIGNAL CARD - STUDENT / RESEARCHER ONLY
  // ============================================================

  Widget _signalCard(RfSignal signal) {
    final colors = Theme.of(context).colorScheme;
    final isLoading = _loadingSignals.contains(signal.index);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.graphic_eq,
                  color: colors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Signal ${signal.index + 1}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                Chip(
                  avatar: Icon(
                    signal.isRaw
                        ? Icons.waves
                        : Icons.memory,
                    size: 15,
                  ),
                  label: Text(
                    signal.isRaw ? 'RAW' : 'DECODED',
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const Divider(height: 24),
            _info('Protocol', signal.protocol),
            _info('Frequency', '${signal.frequency} Hz'),
            _info(
              'Frequency MHz',
              (signal.frequency / 1000000).toStringAsFixed(3),
            ),
            _info('Preset', signal.preset),
            _info('Type', signal.type),
            if (signal.isRaw) ...[
              const SizedBox(height: 8),
              _info('RAW length', '${signal.rawDataLength}'),
              _info('RAW chunks', '${signal.rawChunkCount}'),
              _info('Chunk size', '${signal.rawChunkSize}'),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: !signal.hasRawData || isLoading
                      ? null
                      : () => _inspectRawSignal(signal),
                  icon: isLoading
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.download),
                  label: Text(
                    isLoading
                        ? 'Loading RAW data...'
                        : signal.hasRawData
                            ? 'Load RAW Data'
                            : 'RAW Data Unavailable',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final colors = Theme.of(context).colorScheme;
    final isStudentResearcher = widget.isStudentResearcher;

    // Technical counts are calculated only for researchers.
    final rawCount = isStudentResearcher
        ? profile.signals.where((signal) => signal.isRaw).length
        : 0;

    final decodedCount = isStudentResearcher
        ? profile.signals.length - rawCount
        : 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('RF Remote Details'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // REMOTE OVERVIEW

          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.settings_remote,
                      size: 32,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    profile.brand,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    profile.model,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                  ),
                  const Divider(height: 28),

                  // Basic information visible to everyone.
                  _info('Category', profile.category),

                  // Technical metadata visible only to researchers.
                  if (isStudentResearcher) ...[
                    _info('Device ID', profile.deviceId),
                    _info('Signals', '${profile.signals.length}'),
                    _info('Source', profile.sourceFile),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // IMPORT - AVAILABLE TO EVERYONE

          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: _importing ? null : _importRemote,
              icon: _importing
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.library_add),
              label: Text(
                _importing
                    ? 'Importing...'
                    : 'Import This Remote',
              ),
            ),
          ),

          // TECHNICAL SIGNAL INFORMATION
          // STUDENT / RESEARCHER ONLY

          if (isStudentResearcher) ...[
            const SizedBox(height: 28),

            _sectionTitle(
              'SIGNALS',
              Icons.graphic_eq,
            ),

            Row(
              children: [
                Expanded(
                  child: _summaryCard(
                    'Total',
                    '${profile.signals.length}',
                    Icons.sensors,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _summaryCard(
                    'RAW',
                    '$rawCount',
                    Icons.waves,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _summaryCard(
                    'Decoded',
                    '$decodedCount',
                    Icons.memory,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            if (profile.signals.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Center(
                    child: Text('No signals available.'),
                  ),
                ),
              )
            else
              ...profile.signals.map(_signalCard),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // SUMMARY CARD
  // ============================================================

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 8,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: colors.primary,
              size: 21,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
