
import 'package:flutter/material.dart';

import '../../../models/rf_saved_remote.dart';
import '../../../services/rf_learning_service.dart';
import 'rf_remote_screen.dart';

class MyRfRemotesScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const MyRfRemotesScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<MyRfRemotesScreen> createState() =>
      _MyRfRemotesScreenState();
}

class _MyRfRemotesScreenState extends State<MyRfRemotesScreen> {
  final RfLearningService _service = RfLearningService();

  bool _removing = false;

  // ============================================================
  // REMOVE REMOTE - AVAILABLE TO EVERYONE
  // ============================================================

  Future<void> _removeRemote(RfSavedRemote remote) async {
    if (_removing) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Remote?'),
        content: Text(
          'Remove ${remote.brand} - ${remote.name} '
          'from your saved RF library?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _removing = true);

    try {
      await _service.deleteRemote(remote.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Remote removed from your library.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Remove failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _removing = false);
      }
    }
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.library_books_outlined,
              size: 64,
              color: Color(0xFF00FFD1),
            ),
            const SizedBox(height: 16),
            const Text(
              'No saved RF remotes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create a remote manually or import one '
              'from the RF database to see it here.',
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
  // REMOTE CARD
  // ============================================================

  Widget _buildRemoteCard(
    BuildContext context,
    RfSavedRemote remote,
  ) {
    const accent = Color(0xFF00FFD1);

    final colors = Theme.of(context).colorScheme;

    final totalButtons = remote.buttons.length;

    final learnedCount = remote.buttons
        .where((button) => button.learned)
        .length;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFF123C3A),
          child: Icon(
            Icons.settings_remote,
            color: accent,
          ),
        ),
        title: Text(
          remote.brand,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(remote.name),

              const SizedBox(height: 5),

              if (widget.isStudentResearcher) ...[
                Text(
                  '$totalButtons buttons • $learnedCount learned',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  remote.source == 'manual'
                      ? 'Manually created'
                      : 'Imported / saved',
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ] else ...[
                Text(
                  '$totalButtons available buttons',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        isThreeLine: true,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RfRemoteScreen(
                remoteId: remote.id,
                isStudentResearcher:
                    widget.isStudentResearcher,
              ),
            ),
          );
        },

        // REMOVE OPTION AVAILABLE TO BOTH ROLES
        trailing: IconButton(
          tooltip: 'Remove remote',
          onPressed: _removing
              ? null
              : () => _removeRemote(remote),
          icon: const Icon(
            Icons.delete_outline,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My RF Remotes'),
      ),
      body: StreamBuilder<List<RfSavedRemote>>(
        stream: _service.watchRemotes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load saved remotes.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final remotes = snapshot.data ?? [];

          if (remotes.isEmpty) {
            return _buildEmptyState(context);
          }

          return RefreshIndicator(
            onRefresh: () async {
              // Firebase stream refreshes automatically.
              await Future<void>.delayed(
                const Duration(milliseconds: 300),
              );
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: remotes.length,
              itemBuilder: (context, index) {
                return _buildRemoteCard(
                  context,
                  remotes[index],
                );
              },
            ),
          );
        },
      ),
    );
  }
}
