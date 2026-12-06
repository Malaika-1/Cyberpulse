
import 'package:flutter/material.dart';

import '../../../models/rf_profile.dart';
import '../../../services/rf_database_service.dart';
import 'rf_remote_detail_screen.dart';

class RfRemoteExplorerScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const RfRemoteExplorerScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<RfRemoteExplorerScreen> createState() =>
      _RfRemoteExplorerScreenState();
}

class _RfRemoteExplorerScreenState
    extends State<RfRemoteExplorerScreen> {
  final RfDatabaseService _service = RfDatabaseService();

  final TextEditingController _searchController =
      TextEditingController();

  List<RfProfile> _profiles = [];

  bool _loading = false;
  String? _error;
  bool _hasSearched = false;

  final List<String> _categories = [
    'Ceiling Fans',
    'Gates',
    'LED',
    'Restaurant Pagers',
  ];

  // ============================================================
  // SEARCH DATABASE
  // ============================================================

  Future<void> _search({String? value}) async {
    final query = (value ?? _searchController.text).trim();

    if (query.isEmpty) {
      setState(() {
        _profiles = [];
        _error = 'Enter a brand, model, or category.';
        _hasSearched = false;
      });
      return;
    }

    if (value != null) {
      _searchController.text = value;
    }

    setState(() {
      _loading = true;
      _error = null;
      _profiles = [];
      _hasSearched = true;
    });

    try {
      final results = await _service.searchProfiles(
        query,
        limit: 50,
      );

      if (!mounted) return;

      setState(() {
        _profiles = results;

        if (results.isEmpty) {
          _error = 'No matching RF profiles found for "$query".';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Search failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // MAIN SCREEN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'RF Database',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildSearchHeader(),

          if (_hasSearched &&
              !_loading &&
              _profiles.isNotEmpty)
            _buildResultSummary(),

          Expanded(
            child: _buildResults(),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SEARCH HEADER
  // ============================================================

  Widget _buildSearchHeader() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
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
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.library_books_rounded,
                  color: colors.onPrimaryContainer,
                  size: 25,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Import RF Profiles',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Explore the global Sub-GHz database.',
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

          Text(
            'SEARCH BY BRAND, MODEL OR CATEGORY',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 9),

          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              hintText: 'e.g. Ceiling Fans, 0 Fan off, subghz',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                tooltip: 'Search',
                onPressed: _loading ? null : () => _search(),
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
              filled: true,
              fillColor: colors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: colors.outlineVariant,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: colors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),

          const SizedBox(height: 15),

          Text(
            'POPULAR CATEGORIES',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 9),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _categories.map((category) {
              return ActionChip(
                avatar: Icon(
                  _categoryIcon(category),
                  size: 16,
                ),
                label: Text(category),
                onPressed: _loading
                    ? null
                    : () => _search(value: category),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CATEGORY ICONS
  // ============================================================

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'ceiling fans':
        return Icons.air_rounded;

      case 'gates':
        return Icons.garage_outlined;

      case 'led':
        return Icons.lightbulb_outline_rounded;

      case 'restaurant pagers':
        return Icons.notifications_active_outlined;

      default:
        return Icons.devices_other_rounded;
    }
  }

  // ============================================================
  // RESULT SUMMARY
  // ============================================================

  Widget _buildResultSummary() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
      child: Row(
        children: [
          Text(
            'Search Results',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              '${_profiles.length} profiles',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w800,
              ),
            ),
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
      return _loadingState();
    }

    if (_error != null) {
      return _messageState(
        icon: Icons.search_off_rounded,
        title: 'No Results',
        message: _error!,
        showRetry: _hasSearched,
      );
    }

    if (_profiles.isEmpty) {
      return _initialState();
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: _profiles.length,
      itemBuilder: (context, index) {
        return _profileCard(_profiles[index]);
      },
    );
  }

  // ============================================================
  // PROFILE CARD
  // ============================================================

  Widget _profileCard(RfProfile profile) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final rawCount = profile.signals
        .where((signal) => signal.isRaw)
        .length;

    final decodedCount = profile.signals.length - rawCount;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openProfile(profile),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 47,
                    height: 47,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.settings_remote_rounded,
                      color: colors.onPrimaryContainer,
                      size: 24,
                    ),
                  ),

                  const SizedBox(width: 13),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.brand,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          profile.model,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),

              // TECHNICAL INFORMATION: STUDENT / RESEARCHER ONLY

              if (widget.isStudentResearcher) ...[
                const SizedBox(height: 15),

                Divider(
                  height: 1,
                  color: colors.outlineVariant,
                ),

                const SizedBox(height: 13),

                Row(
                  children: [
                    _signalInfo(
                      icon: Icons.wifi_tethering_rounded,
                      label: 'Signals',
                      value: '${profile.signals.length}',
                    ),
                    const SizedBox(width: 17),
                    _signalInfo(
                      icon: Icons.data_object_rounded,
                      label: 'RAW',
                      value: '$rawCount',
                    ),
                    const SizedBox(width: 17),
                    _signalInfo(
                      icon: Icons.memory_rounded,
                      label: 'Decoded',
                      value: '$decodedCount',
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 13),

              Row(
                children: [
                  Icon(
                    Icons.library_add_outlined,
                    size: 16,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'View profile and import',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 17,
                    color: colors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SIGNAL INFORMATION
  // ============================================================

  Widget _signalInfo({
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Expanded(
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: colors.primary,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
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
  // OPEN PROFILE DETAIL
  // ============================================================

  void _openProfile(RfProfile profile) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RfRemoteDetailScreen(
          profile: profile,
          isStudentResearcher: widget.isStudentResearcher,
        ),
      ),
    );
  }

  // ============================================================
  // LOADING STATE
  // ============================================================

  Widget _loadingState() {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 18),
          Text(
            'Searching RF database...',
            style: TextStyle(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INITIAL STATE
  // ============================================================

  Widget _initialState() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.travel_explore_rounded,
                size: 40,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Explore RF Profiles',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              'Search the global RF database by brand, model, or category to find available remote profiles.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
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
    bool showRetry = false,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 52,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (showRetry) ...[
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: _loading ? null : () => _search(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try Again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
