
import 'package:flutter/material.dart';

import '../../../models/rf_saved_remote.dart';
import '../../../services/rf_learning_service.dart';
import 'rf_button_detail_screen.dart';

class RfRemoteScreen extends StatefulWidget {
  final String remoteId;
  final bool isStudentResearcher;

  const RfRemoteScreen({
    super.key,
    required this.remoteId,
    required this.isStudentResearcher,
  });

  @override
  State<RfRemoteScreen> createState() => _RfRemoteScreenState();
}

class _RfRemoteScreenState extends State<RfRemoteScreen> {
  final RfLearningService _service = RfLearningService();

  bool _processing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RF Remote'),
        actions: [
          // BOTH ROLES CAN RENAME OR DELETE THE REMOTE
          PopupMenuButton<String>(
            enabled: !_processing,
            onSelected: (value) {
              if (value == 'rename') {
                _renameRemote();
              } else if (value == 'delete') {
                _deleteRemote();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'rename',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined),
                    SizedBox(width: 10),
                    Text('Rename'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline),
                    SizedBox(width: 10),
                    Text('Delete'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: StreamBuilder<List<RfSavedRemote>>(
        stream: _service.watchRemotes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load remote:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final remotes = snapshot.data ?? [];

          RfSavedRemote? remote;

          for (final item in remotes) {
            if (item.id == widget.remoteId) {
              remote = item;
              break;
            }
          }

          if (remote == null) {
            return _missingRemote();
          }

          return Column(
            children: [
              _header(remote),
              Expanded(
                child: remote.buttons.isEmpty
                    ? _emptyButtons()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          100,
                        ),
                        itemCount: remote.buttons.length,
                        itemBuilder: (context, index) {
                          final button = remote!.buttons[index];

                          return _buttonCard(
                            remote,
                            button,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),

      // BOTH ROLES CAN ADD BUTTONS
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _processing ? null : _addButton,
        icon: const Icon(Icons.add),
        label: const Text('Add Button'),
      ),
    );
  }

  // ============================================================
  // REMOTE HEADER
  // ============================================================

  Widget _header(RfSavedRemote remote) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.settings_remote_rounded,
              size: 30,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  remote.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${remote.brand} • ${remote.category}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${remote.buttons.length} saved buttons',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUTTON CARD
  // ============================================================

  Widget _buttonCard(
    RfSavedRemote remote,
    RfSavedButton button,
  ) {
    final colors = Theme.of(context).colorScheme;

    // COMMON USERS SEE BASIC STATUS ONLY.
    // TECHNICAL PROTOCOL DATA IS NOT SHOWN HERE.
    final subtitle = widget.isStudentResearcher
        ? button.learned
            ? 'Learned • ${button.protocol.isEmpty ? 'Protocol unknown' : button.protocol}'
            : 'Not learned yet'
        : button.learned
            ? 'Learned • Ready to use'
            : 'Not learned yet';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 5,
        ),
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          child: Icon(
            Icons.touch_app_rounded,
            color: colors.onPrimaryContainer,
          ),
        ),
        title: Text(
          button.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.chevron_right_rounded,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RfButtonDetailScreen(
                remoteId: remote.id,
                remoteName: remote.name,
                button: button,
                isStudentResearcher: widget.isStudentResearcher,
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // EMPTY BUTTONS
  // ============================================================

  Widget _emptyButtons() {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.touch_app_outlined,
              size: 60,
              color: colors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'No buttons saved',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add buttons such as Power, Speed, Light or Timer.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MISSING REMOTE
  // ============================================================

  Widget _missingRemote() {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.device_unknown_outlined,
              size: 60,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'Remote not found',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'This RF remote may have been deleted.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ADD BUTTON
  // ============================================================

  Future<void> _addButton() async {
    if (_processing) return;

    final controller = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add RF Button'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Button name',
              hintText: 'e.g. Power, Speed, Light',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (value) {
              if (value.trim().isNotEmpty) {
                Navigator.pop(dialogContext, value.trim());
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();

                if (value.isNotEmpty) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    Future.delayed(const Duration(milliseconds: 300), controller.dispose);

    if (name == null || name.trim().isEmpty) return;

    if (!mounted) return;

    setState(() => _processing = true);

    try {
     await _service.addButton(
  remoteId: widget.remoteId,
  buttonName: name.trim(),
);

      if (!mounted) return;

      _showMessage(
        '${name.trim()} added. You can learn it later.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage('Unable to add button: $e');
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  // ============================================================
  // RENAME REMOTE
  // ============================================================

  Future<void> _renameRemote() async {
    if (_processing) return;

    try {
      final current = await _service.getRemote(widget.remoteId);

      if (!mounted) return;

      if (current == null) {
        _showMessage('Remote not found.');
        return;
      }

      final controller = TextEditingController(
        text: current.name,
      );

      final name = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Rename RF Remote'),
            content: TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Device name',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (value) {
                if (value.trim().isNotEmpty) {
                  Navigator.pop(dialogContext, value.trim());
                }
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final value = controller.text.trim();

                  if (value.isNotEmpty) {
                    Navigator.pop(dialogContext, value);
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );

      Future.delayed(const Duration(milliseconds: 300), controller.dispose);

      if (name == null || name.trim().isEmpty) return;
      if (!mounted) return;

      setState(() => _processing = true);

      await _service.addButton(
  remoteId: widget.remoteId,
  buttonName: name.trim(),
);

      if (!mounted) return;

      _showMessage('Remote renamed successfully.');
    } catch (e) {
      if (!mounted) return;

      _showMessage('Rename failed: $e');
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  // ============================================================
  // DELETE REMOTE
  // ============================================================

  Future<void> _deleteRemote() async {
    if (_processing) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete RF Remote?'),
          content: const Text(
            'This will delete this remote and all its saved buttons.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    if (!mounted) return;

    setState(() => _processing = true);

    try {
      await _service.deleteRemote(widget.remoteId);

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('RF remote deleted successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage('Delete failed: $e');
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
  }
}
