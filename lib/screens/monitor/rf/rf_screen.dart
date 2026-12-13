import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../../../models/rf_saved_remote.dart';
import '../../../services/rf_learning_service.dart';

import 'rf_remote_screen.dart';
import 'rf_remote_explorer_screen.dart';
import 'rf_protocol_match_screen.dart';
import '../../../services/device_pairing_guard.dart';

class RfScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const RfScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<RfScreen> createState() => _RfScreenState();
}

class _RfScreenState extends State<RfScreen> {
  final RfLearningService _service = RfLearningService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  StreamSubscription<DatabaseEvent>? _pairingSubscription;
  bool _isDevicePaired = false;
  bool _isCheckingPairing = true;

  DatabaseReference? get _pairedDeviceRef {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _database.ref('users/$uid/device');
  }

  @override
  void initState() {
    super.initState();
    _listenForPairing();
  }

  @override
  void dispose() {
    _pairingSubscription?.cancel();
    super.dispose();
  }

  void _listenForPairing() {
    final ref = _pairedDeviceRef;
    if (ref == null) {
      _isCheckingPairing = false;
      _isDevicePaired = false;
      return;
    }

    _pairingSubscription = ref.onValue.listen(
      (event) {
        if (!mounted) return;
        final raw = event.snapshot.value;
        String? pairedId;

        if (raw is Map) {
          pairedId = raw['deviceId']?.toString().trim();
        } else if (raw is String) {
          pairedId = raw.trim();
        }

        setState(() {
          _isCheckingPairing = false;
          _isDevicePaired = pairedId != null && pairedId.isNotEmpty;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() {
          _isCheckingPairing = false;
          _isDevicePaired = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Sub-GHz RF',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // CYBERPULSE DEVICE STATUS
          StreamBuilder<bool>(
            stream: _service.watchDeviceOnline(),
            initialData: false,
            builder: (context, snapshot) {
              final isOnline =
                  snapshot.connectionState == ConnectionState.active &&
                  snapshot.hasData &&
                  snapshot.data == true &&
                  !snapshot.hasError;

              return _deviceStatusBanner(isOnline);
            },
          ),

          // RF REMOTES
          Expanded(
            child: StreamBuilder<List<RfSavedRemote>>(
              stream: _service.watchRemotes(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return _errorState(snapshot.error.toString());
                }

                final remotes = snapshot.data ?? [];

                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _buildHeader(remotes.length),
                    ),

                    if (remotes.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _emptyState(),
                      )
                    else ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              Text(
                                'My RF Remotes',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              const Spacer(),
                              Text(
                                '${remotes.length} saved',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              return _remoteCard(remotes[index]);
                            },
                            childCount: remotes.length,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),

      // BOTH ROLES CAN ADD RF REMOTES
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddRemoteOptions,
        icon: Icon(
          (!_isCheckingPairing && !_isDevicePaired)
              ? Icons.link_off_rounded
              : Icons.add_rounded,
        ),
        label: Text(
          (!_isCheckingPairing && !_isDevicePaired)
              ? 'Pair Device'
              : 'Add RF Remote',
        ),
      ),
    );
  }

  // ============================================================
  // CYBERPULSE ONLINE / OFFLINE STATUS
  // ============================================================

  Widget _deviceStatusBanner(bool isOnline) {
    final colors = Theme.of(context).colorScheme;

    final bool unpaired = !_isCheckingPairing && !_isDevicePaired;
    final statusColor = unpaired
        ? colors.error
        : _isCheckingPairing
            ? Colors.orange
            : isOnline
                ? Colors.green
                : colors.error;

    final titleText = _isCheckingPairing
        ? 'Checking CyberPulse...'
        : unpaired
            ? 'CyberPulse Unpaired'
            : isOnline
                ? 'CyberPulse Online'
                : 'CyberPulse Offline';

    final subtitleText = _isCheckingPairing
        ? 'Checking device pairing and connection'
        : unpaired
            ? 'Pair your ESP32 to add, import, or learn RF remotes'
            : isOnline
                ? 'Device connected and ready'
                : 'Connect your ESP32 to use RF learning';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(
            unpaired
                ? Icons.link_off_rounded
                : isOnline
                    ? Icons.wifi_rounded
                    : Icons.wifi_off_rounded,
            color: statusColor,
            size: 21,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitleText,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(int remoteCount) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.settings_input_antenna_rounded,
                  size: 28,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RF Remote Manager',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Manage your Sub-GHz remote profiles.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Divider(
            color: colors.outlineVariant,
            height: 1,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                Icons.folder_special_outlined,
                size: 19,
                color: colors.primary,
              ),
              const SizedBox(width: 9),
              Text(
                'Saved remote profiles',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Text(
                '$remoteCount',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // REMOTE CARD
  // ============================================================

  Widget _remoteCard(RfSavedRemote remote) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 11),
      elevation: 0,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openRemote(remote),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 49,
                height: 49,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  Icons.settings_remote_rounded,
                  color: colors.onPrimaryContainer,
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      remote.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      remote.brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.radio_button_checked_rounded,
                          size: 13,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${remote.buttons.length} buttons',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.secondaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Sub-GHz',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSecondaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openRemote(RfSavedRemote remote) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RfRemoteScreen(
          remoteId: remote.id,
          isStudentResearcher: widget.isStudentResearcher,
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _emptyState() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 20, 32, 110),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.settings_remote_outlined,
                size: 43,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'No RF Remotes Yet',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              'Import an existing profile from the RF database or create your own remote manually.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: _showAddRemoteOptions,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Your First Remote'),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ERROR STATE
  // ============================================================

  Widget _errorState(String error) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: colors.error,
            ),
            const SizedBox(height: 14),
            const Text(
              'Unable to load RF remotes',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ADD RF REMOTE OPTIONS
  // ============================================================

  Future<void> _showAddRemoteOptions() async {
    final pairedDeviceId = await DevicePairingGuard.ensurePaired(
      context,
      actionLabel: 'add RF remotes',
    );
    if (pairedDeviceId == null || !mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final colors = theme.colorScheme;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add RF Remote',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose how you want to add a remote profile.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),

                // OPTION 1: IMPORT FROM DATABASE
                _optionTile(
                  context: sheetContext,
                  icon: Icons.library_books_rounded,
                  title: 'Import from Database',
                  subtitle: 'Browse and import existing RF profiles.',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RfRemoteExplorerScreen(
                          isStudentResearcher:
                              widget.isStudentResearcher,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 10),

                // OPTION 2: MATCH BY PROTOCOL
                _optionTile(
                  context: sheetContext,
                  icon: Icons.manage_search_rounded,
                  title: 'Match by Protocol',
                  subtitle: 'Find RF profiles using a protocol.',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RfProtocolMatchScreen(
                          isStudentResearcher:
                              widget.isStudentResearcher,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 10),

                // OPTION 3: ADD MANUALLY
                _optionTile(
                  context: sheetContext,
                  icon: Icons.add_circle_outline_rounded,
                  title: 'Add Manually',
                  subtitle: 'Create a remote and add your own buttons.',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showAddRemoteDialog();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _optionTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: colors.onPrimaryContainer,
                  size: 23,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // MANUAL REMOTE CREATION
  // ============================================================

  Future<void> _showAddRemoteDialog() async {
    final pairedDeviceId = await DevicePairingGuard.ensurePaired(
      context,
      actionLabel: 'create RF remotes',
    );
    if (pairedDeviceId == null) return;

    final brandController = TextEditingController();
    final nameController = TextEditingController();
    String category = 'subghz';

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final colors = Theme.of(context).colorScheme;

              return AlertDialog(
                title: const Text('Create RF Remote'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: brandController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Brand',
                          hintText: 'e.g. Generic',
                          prefixIcon: Icon(Icons.business_outlined),
                        ),
                      ),
                      const SizedBox(height: 15),
                      TextField(
                        controller: nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Device Name',
                          hintText: 'e.g. Bedroom Fan',
                          prefixIcon: Icon(Icons.devices_outlined),
                        ),
                      ),
                      const SizedBox(height: 15),
                      DropdownButtonFormField<String>(
                        value: category,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'subghz',
                            child: Text('Sub-GHz'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              category = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 19,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                'You can add buttons to this remote after creating it.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('Cancel'),
                  ),
                  FilledButton.icon(
                    onPressed: () async {
                      final brand = brandController.text.trim();
                      final name = nameController.text.trim();

                      if (brand.isEmpty || name.isEmpty) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Please enter the brand and device name.',
                            ),
                          ),
                        );
                        return;
                      }

                      try {
                        final remoteId = await _service.createRemote(
                          brand: brand,
                          name: name,
                          category: category,
                        );

                        if (!mounted) return;

                        Navigator.pop(dialogContext);

                        Navigator.push(
                          this.context,
                          MaterialPageRoute(
                            builder: (_) => RfRemoteScreen(
                              remoteId: remoteId,
                              isStudentResearcher:
                                  widget.isStudentResearcher,
                            ),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;

                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text('Could not create remote: $e'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Create'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      Future.delayed(const Duration(milliseconds: 300), () {
        brandController.dispose();
        nameController.dispose();
      });
    }
  }
}