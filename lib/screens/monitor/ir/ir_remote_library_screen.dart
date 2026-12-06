
import 'package:flutter/material.dart';

import '../../../models/ir_remote_profile.dart';
import '../../../services/ir_database_service.dart';
import '../../../services/ir_service.dart';

class IrRemoteLibraryScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const IrRemoteLibraryScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<IrRemoteLibraryScreen> createState() =>
      _IrRemoteLibraryScreenState();
}

class _IrRemoteLibraryScreenState
    extends State<IrRemoteLibraryScreen> {
  final IrDatabaseService _database = IrDatabaseService();

  final TextEditingController _categoryController =
      TextEditingController();

  final TextEditingController _brandController =
      TextEditingController();

  final TextEditingController _modelController =
      TextEditingController();

  bool _loading = false;
  String? _error;

  List<IrRemoteProfile> _profiles = [];

  bool _hasSearched = false;

  String _signalFilter = 'All';

  @override
  void dispose() {
    _categoryController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  // ============================================================
  // SEARCH DATABASE
  // ============================================================

  Future<void> _search() async {
    final category = _categoryController.text.trim();
    final brand = _brandController.text.trim();
    final model = _modelController.text.trim();

    if (category.isEmpty && brand.isEmpty && model.isEmpty) {
      setState(() {
        _error = 'Enter a category, brand or model.';
        _profiles = [];
        _hasSearched = false;
      });
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
      _profiles = [];
      _hasSearched = true;
      _signalFilter = 'All';
    });

    try {
      final results = await _database.searchProfiles(
        category: category.isEmpty ? null : category,
        brand: brand.isEmpty ? null : brand,
        model: model.isEmpty ? null : model,
      );

      if (!mounted) return;

      setState(() {
        _profiles = results;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Database search failed:\n$e';
      });
    }
  }

  // ============================================================
  // CLEAR SEARCH
  // ============================================================

  void _clearSearch() {
    _categoryController.clear();
    _brandController.clear();
    _modelController.clear();

    setState(() {
      _profiles = [];
      _error = null;
      _hasSearched = false;
      _signalFilter = 'All';
    });
  }

  // ============================================================
  // FILTER RESULTS
  // ============================================================

  List<IrRemoteProfile> get _filteredProfiles {
    if (_signalFilter == 'Raw') {
      return _profiles
          .where((profile) =>
              profile.buttons.any((button) => button.isRaw))
          .toList();
    }

    if (_signalFilter == 'Parsed') {
      return _profiles
          .where((profile) =>
              profile.buttons.any((button) => button.isParsed))
          .toList();
    }

    return _profiles;
  }

  // ============================================================
  // OPEN PROFILE
  // ============================================================

  Future<void> _openProfile(
    IrRemoteProfile profile,
  ) async {
    final imported = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => IrRemoteProfileDetailsScreen(
          profile: profile,
          canImport: widget.isStudentResearcher,
        ),
      ),
    );

    if (!mounted) return;

    if (imported == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Remote added to your saved appliances.',
          ),
        ),
      );

      Navigator.pop(context, true);
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Global IR Library'),
        actions: [
          IconButton(
            tooltip: 'Clear search',
            onPressed: _clearSearch,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),

      body: Column(
        children: [
          // SEARCH PANEL
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: colors.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Find Your Remote',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'Search the global infrared database '
                  'using appliance details.',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 18),

                TextField(
                  controller: _categoryController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Appliance Category',
                    hintText: 'e.g. TVs, Air Conditioner',
                    prefixIcon: Icon(Icons.category_outlined),
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _search(),
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: _brandController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Brand',
                    hintText: 'e.g. Samsung, Sony, LG',
                    prefixIcon: Icon(Icons.branding_watermark),
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _search(),
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: _modelController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Model',
                    hintText: 'e.g. UN40FH5005F',
                    prefixIcon: Icon(Icons.devices_outlined),
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _search(),
                ),

                const SizedBox(height: 14),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _loading ? null : _search,
                    icon: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.search),
                    label: Text(
                      _loading
                          ? 'Searching...'
                          : 'Search Global Database',
                    ),
                  ),
                ),
              ],
            ),
          ),

          Divider(
            height: 1,
            color: colors.outlineVariant,
          ),

          // RESULTS
          Expanded(
            child: _buildResults(),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RESULTS
  // ============================================================

  Widget _buildResults() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return _messageState(
        icon: Icons.error_outline,
        title: 'Search Error',
        message: _error!,
      );
    }

    if (!_hasSearched) {
      return _messageState(
        icon: Icons.settings_remote_outlined,
        title: 'Search for a Remote',
        message:
            'Enter an appliance category, brand or model '
            'to find available remote profiles.',
      );
    }

    if (_profiles.isEmpty) {
      return _messageState(
        icon: Icons.search_off_rounded,
        title: 'No Remotes Found',
        message:
            'No matching profiles were returned. '
            'Try a different category, brand or model.',
      );
    }

    final rawProfiles = _profiles.where((profile) =>
        profile.buttons.any((button) => button.isRaw)).length;

    final parsedProfiles = _profiles.where((profile) =>
        profile.buttons.any((button) => button.isParsed)).length;

    return ListView(
  padding: EdgeInsets.zero,
  children: [
    // SUMMARY
    Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_profiles.length} remote profiles found',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _countChip('Total: ${_profiles.length}', Icons.devices),
              _countChip('Raw: $rawProfiles', Icons.graphic_eq),
              _countChip('Parsed: $parsedProfiles', Icons.code),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'All', label: Text('All')),
              ButtonSegment(
                value: 'Raw',
                label: Text('Raw'),
                icon: Icon(Icons.graphic_eq),
              ),
              ButtonSegment(
                value: 'Parsed',
                label: Text('Parsed'),
                icon: Icon(Icons.code),
              ),
            ],
            selected: {_signalFilter},
            onSelectionChanged: (selection) {
              setState(() {
                _signalFilter = selection.first;
              });
            },
          ),
        ],
      ),
    ),

    // REMOTE PROFILES
    if (_filteredProfiles.isEmpty)
      Padding(
        padding: const EdgeInsets.all(24),
        child: _messageState(
          icon: Icons.filter_list_off,
          title: 'No Matching Profiles',
          message: 'No profiles contain this signal type.',
        ),
      )
    else
      ..._filteredProfiles.map((profile) {
        final rawCount =
            profile.buttons.where((button) => button.isRaw).length;
        final parsedCount =
            profile.buttons.where((button) => button.isParsed).length;

        return Card(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            leading: CircleAvatar(
              backgroundColor:
                  Theme.of(context).colorScheme.primaryContainer,
              child: const Icon(Icons.settings_remote_rounded),
            ),
            title: Text(
              '${profile.brand} ${profile.model}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile.category),
                  const SizedBox(height: 5),
                  Text('${profile.buttons.length} buttons'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _smallBadge('$rawCount Raw', Icons.graphic_eq),
                      _smallBadge('$parsedCount Parsed', Icons.code),
                    ],
                  ),
                ],
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _openProfile(profile),
          ),
        );
      }),
    const SizedBox(height: 20),
  ],
);
  }

  // ============================================================
  // COUNT CHIP
  // ============================================================

  Widget _countChip(String label, IconData icon) {
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }

  // ============================================================
  // SMALL BADGE
  // ============================================================

  Widget _smallBadge(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MESSAGE STATE
  // ============================================================

  Widget _messageState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 58,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// PROFILE DETAILS AND IMPORT
// ============================================================

class IrRemoteProfileDetailsScreen extends StatefulWidget {
  final IrRemoteProfile profile;
  final bool canImport;

  const IrRemoteProfileDetailsScreen({
    super.key,
    required this.profile,
    required this.canImport,
  });

  @override
  State<IrRemoteProfileDetailsScreen> createState() =>
      _IrRemoteProfileDetailsScreenState();
}

class _IrRemoteProfileDetailsScreenState
    extends State<IrRemoteProfileDetailsScreen> {
  final IrService _service = IrService();

  bool _importing = false;

  // ============================================================
  // IMPORT PROFILE
  // ============================================================

  Future<void> _importProfile() async {
    if (_importing) return;

    final profile = widget.profile;

    final rawCount =
        profile.buttons.where((button) => button.isRaw).length;

    final parsedCount =
        profile.buttons.where((button) => button.isParsed).length;

    // Warn before importing profiles that contain parsed signals.
    if (parsedCount > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Signal Compatibility'),
            content: Text(
              'This profile contains:\n\n'
              'Raw signals: $rawCount\n'
              'Parsed signals: $parsedCount\n\n'
              'Raw signals can use the current raw replay '
              'implementation. Parsed signals will be saved '
              'but need the upcoming firmware adapter '
              'before they can be replayed.\n\n'
              'Do you want to import this profile?',
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, true),
                child: const Text('Continue Import'),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !mounted) return;
    }

    setState(() {
      _importing = true;
    });

    try {
      await _service.importRemoteProfile(profile);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _importing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Import failed: $e'),
        ),
      );
    }
  }

  // ============================================================
  // BUILD DETAILS
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;

    final rawCount =
        profile.buttons.where((button) => button.isRaw).length;

    final parsedCount =
        profile.buttons.where((button) => button.isParsed).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Remote Details'),
      ),

      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // PROFILE INFORMATION
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.settings_remote_rounded,
                          size: 42,
                          color: Theme.of(context)
                              .colorScheme
                              .primary,
                        ),

                        const SizedBox(height: 14),

                        Text(
                          '${profile.brand} ${profile.model}',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge,
                        ),

                        const SizedBox(height: 12),

                        _detailRow(
                          'Category',
                          profile.category,
                        ),
                        _detailRow(
                          'Brand',
                          profile.brand,
                        ),
                        _detailRow(
                          'Model',
                          profile.model,
                        ),
                        _detailRow(
                          'Total buttons',
                          '${profile.buttons.length}',
                        ),
                        _detailRow(
                          'Raw signals',
                          '$rawCount',
                        ),
                        _detailRow(
                          'Parsed signals',
                          '$parsedCount',
                        ),

                        const Divider(height: 24),

                        Text(
                          'Source file',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium,
                        ),

                        const SizedBox(height: 4),

                        SelectableText(
                          profile.sourceFile,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // COMPATIBILITY INFORMATION
                Card(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.info_outline),
                            SizedBox(width: 8),
                            Text(
                              'Signal Compatibility',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        const Text(
                          'RAW: Can use the existing ESP32 raw '
                          'replay implementation.\n\n'
                          'PARSED: Protocol, address and command '
                          'information are imported into Firebase. '
                          'Parsed replay support will be added '
                          'through the firmware update.',
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                Text(
                  'Remote Buttons (${profile.buttons.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium,
                ),

                const SizedBox(height: 8),

                // BUTTONS
                ...profile.buttons.map((button) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        button.isRaw
                            ? Icons.graphic_eq
                            : Icons.code,
                        color: Theme.of(context)
                            .colorScheme
                            .primary,
                      ),

                      title: Text(button.name),

                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: button.isRaw
                            ? Text(
                                'RAW signal\n'
                                'Frequency: ${button.frequency} Hz\n'
                                'Timings: ${button.data.length}',
                              )
                            : Text(
                                'PARSED signal\n'
                                'Protocol: ${button.protocol}\n'
                                'Address: ${button.address}\n'
                                'Command: ${button.command}',
                              ),
                      ),

                      isThreeLine: true,

                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          button.type.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),

          // IMPORT BUTTON
          if (widget.canImport)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed:
                        _importing ? null : _importProfile,
                    icon: _importing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.download_done),
                    label: Text(
                      _importing
                          ? 'Importing...'
                          : 'Import Remote to CyberPulse',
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
  // DETAIL ROW
  // ============================================================

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }
}
