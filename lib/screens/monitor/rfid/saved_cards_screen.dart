import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/rfid_card.dart';
import '../../../services/rfid_service.dart';
import 'rfid_card_detail_screen.dart';

class SavedCardsScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const SavedCardsScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<SavedCardsScreen> createState() =>
      _SavedCardsScreenState();
}

class _SavedCardsScreenState
    extends State<SavedCardsScreen> {
  final RfidService _rfidService =
      RfidService.instance;

  StreamSubscription<List<RfidCard>>?
      _cardsSubscription;

  final TextEditingController
      _searchController =
      TextEditingController();

  List<RfidCard> _allCards = [];

  String _searchQuery = '';
  String _selectedCategory = 'All';

  bool _isLoading = true;

  final List<String> _categories = [
    'All',
    'Access',
    'Identification',
    'Transit',
    'Membership',
    'Payment',
    'University',
    'Research',
    'Other',
  ];

  @override
  void initState() {
    super.initState();

    _searchController.addListener(
      _onSearchChanged,
    );

    _listenToCards();
  }

  @override
  void dispose() {
    _cardsSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // FIREBASE LISTENER
  // ============================================================

  void _listenToCards() {
    try {
      _cardsSubscription =
          _rfidService.watchSavedCards().listen(
        (cards) {
          if (!mounted) return;

          setState(() {
            _allCards = cards;
            _isLoading = false;
          });
        },
        onError: (_) {
          if (!mounted) return;

          setState(() {
            _isLoading = false;
          });
        },
      );
    } catch (_) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // ============================================================
  // SEARCH
  // ============================================================

  void _onSearchChanged() {
    if (!mounted) return;

    setState(() {
      _searchQuery =
          _searchController.text
              .trim()
              .toLowerCase();
    });
  }

  // ============================================================
  // FILTERED CARDS
  // ============================================================

  List<RfidCard> get _filteredCards {
    List<RfidCard> result =
        List<RfidCard>.from(_allCards);

    if (_selectedCategory == 'Favorite') {
      result = result
          .where(
            (card) => card.favorite,
          )
          .toList();
    } else if (_selectedCategory != 'All') {
      result = result
          .where(
            (card) =>
                card.category ==
                _selectedCategory,
          )
          .toList();
    }

    if (_searchQuery.isNotEmpty) {
      result = result.where((card) {
        final name =
            card.cardName.toLowerCase();

        final category =
            card.category.toLowerCase();

        final notes =
            card.notes.toLowerCase();

        return name.contains(
              _searchQuery,
            ) ||
            category.contains(
              _searchQuery,
            ) ||
            notes.contains(
              _searchQuery,
            );
      }).toList();
    }

    return result;
  }

  // ============================================================
  // FAVORITE
  // ============================================================

  Future<void> _toggleFavorite(
    RfidCard card,
  ) async {
    try {
      await _rfidService.setFavorite(
        card.cardId,
        !card.favorite,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Could not update favorite: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // DELETE
  // ============================================================

  Future<void> _deleteCard(
    RfidCard card,
  ) async {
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
            'Are you sure you want to delete "${card.cardName}"?',
            style: TextStyle(
              color: colors
                  .onSurface
                  .withValues(
                alpha: .70,
              ),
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

    try {
      await _rfidService.deleteCard(
        card.cardId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            '${card.cardName} deleted.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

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
  // OPEN DETAILS
  // ============================================================

  Future<void> _openDetails(
    RfidCard card,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            RfidCardDetailScreen(
          card: card,
          isStudentResearcher:
              widget.isStudentResearcher,
        ),
      ),
    );
  }

  // ============================================================
  // FORMAT TIME
  // ============================================================

  String _formatTime(int timestamp) {
    if (timestamp <= 0) {
      return 'Not available';
    }

    try {
      final date =
          DateTime.fromMillisecondsSinceEpoch(
        timestamp * 1000,
      );

      return DateFormat(
        'dd MMM yyyy, hh:mm a',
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

    final isDark =
        theme.brightness ==
            Brightness.dark;

    final background =
        theme.scaffoldBackgroundColor;

    final text =
        colors.onSurface;

    final muted =
        colors.onSurface.withValues(
      alpha: .62,
    );

    final border =
        colors.onSurface.withValues(
      alpha: isDark ? .05 : .10,
    );

    final cards =
        _filteredCards;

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
          'Saved Cards',
          style: TextStyle(
            color: text,
            fontWeight:
                FontWeight.w800,
          ),
        ),
      ),

      body: Column(
        children: [
          Padding(
            padding:
                const EdgeInsets.fromLTRB(
              20,
              8,
              20,
              0,
            ),
            child: Column(
              children: [
                // SEARCH
                TextField(
                  controller:
                      _searchController,

                  decoration:
                      InputDecoration(
                    hintText:
                        'Search saved cards...',

                    prefixIcon:
                        const Icon(
                      Icons
                          .search_rounded,
                    ),

                    suffixIcon:
                        _searchQuery
                                .isNotEmpty
                            ? IconButton(
                                icon:
                                    const Icon(
                                  Icons
                                      .clear_rounded,
                                ),
                                onPressed:
                                    () {
                                  _searchController
                                      .clear();
                                },
                              )
                            : null,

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
                        15,
                      ),
                      borderSide:
                          BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(
                  height: 14,
                ),

                // CATEGORY FILTER
                SizedBox(
                  height: 40,

                  child:
                      ListView.separated(
                    scrollDirection:
                        Axis.horizontal,

                    itemCount:
                        _categories.length,

                    separatorBuilder:
                        (_, __) =>
                            const SizedBox(
                      width: 8,
                    ),

                    itemBuilder:
                        (context, index) {
                      final category =
                          _categories[
                              index];

                      final selected =
                          _selectedCategory ==
                              category;

                      return ChoiceChip(
                        label:
                            Text(category),

                        selected:
                            selected,

                        onSelected:
                            (_) {
                          setState(() {
                            _selectedCategory =
                                category;
                          });
                        },

                        selectedColor:
                            colors.primary
                                .withValues(
                              alpha: .16,
                            ),

                        backgroundColor:
                            colors.surface,

                        side:
                            BorderSide(
                          color:
                              selected
                                  ? colors
                                      .primary
                                  : border,
                        ),

                        labelStyle:
                            TextStyle(
                          color:
                              selected
                                  ? colors
                                      .primary
                                  : muted,
                          fontWeight:
                              FontWeight.w700,
                          fontSize: 11,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 16,
          ),

          Expanded(
            child: _buildCardList(
              cards,
              text,
              muted,
              border,
              colors.primary,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CARD LIST
  // ============================================================

  Widget _buildCardList(
    List<RfidCard> cards,
    Color text,
    Color muted,
    Color border,
    Color accent,
  ) {
    if (_isLoading) {
      return Center(
        child:
            CircularProgressIndicator(
          color: accent,
        ),
      );
    }

    if (_allCards.isEmpty) {
      return _buildEmptyState(
        icon: Icons
            .bookmark_border_rounded,
        title:
            'No saved cards',
        message:
            'Scan an RFID / NFC card and save it to see it here.',
        accent: accent,
        text: text,
        muted: muted,
      );
    }

    if (cards.isEmpty) {
      return _buildEmptyState(
        icon: Icons
            .search_off_rounded,
        title:
            'No cards found',
        message:
            'Try a different search or category.',
        accent: accent,
        text: text,
        muted: muted,
      );
    }

    return ListView.separated(
      padding:
          const EdgeInsets.fromLTRB(
        20,
        0,
        20,
        30,
      ),

      itemCount:
          cards.length,

      separatorBuilder:
          (_, __) =>
              const SizedBox(
        height: 10,
      ),

      itemBuilder:
          (context, index) {
        return _buildCardTile(
          cards[index],
          text,
          muted,
          border,
          accent,
        );
      },
    );
  }

  // ============================================================
  // CARD TILE
  // ============================================================

  Widget _buildCardTile(
    RfidCard card,
    Color text,
    Color muted,
    Color border,
    Color accent,
  ) {
    return Material(
      color:
          Theme.of(context)
              .colorScheme
              .surface,

      borderRadius:
          BorderRadius.circular(18),

      child: InkWell(
        borderRadius:
            BorderRadius.circular(18),

        onTap: () {
          _openDetails(card);
        },

        child: Container(
          padding:
              const EdgeInsets.all(16),

          decoration:
              BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              18,
            ),

            border:
                Border.all(
              color: border,
            ),
          ),

          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,

                decoration:
                    BoxDecoration(
                  color:
                      accent.withValues(
                    alpha: .10,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),

                child: Icon(
                  Icons
                      .contactless_rounded,
                  color: accent,
                  size: 25,
                ),
              ),

              const SizedBox(
                width: 13,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,

                  children: [
                    Text(
                      card.cardName,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style: TextStyle(
                        color: text,
                        fontSize: 14,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),

                    const SizedBox(
                      height: 5,
                    ),

                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            card.category,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                TextStyle(
                              color:
                                  accent,
                              fontSize:
                                  11,
                              fontWeight:
                                  FontWeight
                                      .w700,
                            ),
                          ),
                        ),

                        const SizedBox(
                          width: 7,
                        ),

                        Text(
                          '•',
                          style:
                              TextStyle(
                            color:
                                muted,
                          ),
                        ),

                        const SizedBox(
                          width: 7,
                        ),

                        Text(
                          '${card.scanCount} scan${card.scanCount == 1 ? '' : 's'}',
                          style:
                              TextStyle(
                            color:
                                muted,
                            fontSize:
                                10,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 4,
                    ),

                    Text(
                      'Last scanned: ${_formatTime(card.lastScannedAt)}',
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style: TextStyle(
                        color: muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(
                width: 5,
              ),

              IconButton(
                tooltip:
                    card.favorite
                        ? 'Remove favorite'
                        : 'Add favorite',

                onPressed: () {
                  _toggleFavorite(
                    card,
                  );
                },

                icon: Icon(
                  card.favorite
                      ? Icons
                          .star_rounded
                      : Icons
                          .star_border_rounded,

                  color:
                      card.favorite
                          ? Colors.amber
                          : muted,
                ),
              ),

              Icon(
                Icons
                    .chevron_right_rounded,
                color: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
    required Color accent,
    required Color text,
    required Color muted,
  }) {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(30),

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [
            Container(
              width: 76,
              height: 76,

              decoration:
                  BoxDecoration(
                color:
                    accent.withValues(
                  alpha: .10,
                ),
                shape:
                    BoxShape.circle,
              ),

              child: Icon(
                icon,
                color: accent,
                size: 35,
              ),
            ),

            const SizedBox(
              height: 18,
            ),

            Text(
              title,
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
              message,
              textAlign:
                  TextAlign.center,
              style: TextStyle(
                color: muted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}