import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/rfid_card.dart';
import '../../../services/rfid_service.dart';

class RfidCardDetailScreen extends StatefulWidget {
  final RfidCard card;
  final bool isStudentResearcher;

  const RfidCardDetailScreen({
    super.key,
    required this.card,
    required this.isStudentResearcher,
  });

  @override
  State<RfidCardDetailScreen> createState() =>
      _RfidCardDetailScreenState();
}

class _RfidCardDetailScreenState
    extends State<RfidCardDetailScreen> {
  final RfidService _rfidService =
      RfidService.instance;

  late RfidCard _card;

  bool _isDeleting = false;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();

    _card = widget.card;
  }

  // ============================================================
  // REFRESH CARD
  // ============================================================

  Future<void> _refreshCard() async {
    try {
      final updated =
          await _rfidService.getCard(
        _card.cardId,
      );

      if (!mounted) return;

      if (updated != null) {
        setState(() {
          _card = updated;
        });
      }
    } catch (_) {}
  }

  // ============================================================
  // FAVORITE
  // ============================================================

  Future<void> _toggleFavorite() async {
    if (_isUpdating) return;

    setState(() {
      _isUpdating = true;
    });

    try {
      await _rfidService.setFavorite(
        _card.cardId,
        !_card.favorite,
      );

      if (!mounted) return;

      setState(() {
        _card = _card.copyWith(
          favorite:
              !_card.favorite,
        );

        _isUpdating = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isUpdating = false;
      });

      _showMessage(
        'Could not update favorite.',
      );
    }
  }

  // ============================================================
  // RENAME
  // ============================================================

  Future<void> _renameCard() async {
    final controller =
        TextEditingController(
      text: _card.cardName,
    );

    final theme =
        Theme.of(context);

    final colors =
        theme.colorScheme;

    final newName =
        await showDialog<String>(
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

          title:
              const Text(
            'Rename Card',
          ),

          content:
              TextField(
            controller:
                controller,
            autofocus: true,
            textInputAction:
                TextInputAction.done,
            decoration:
                const InputDecoration(
              labelText:
                  'Card Name',
              hintText:
                  'e.g. University Card',
            ),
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
              onPressed: () {
                final name =
                    controller.text
                        .trim();

                if (name.isEmpty) {
                  return;
                }

                Navigator.pop(
                  dialogContext,
                  name,
                );
              },
              child:
                  const Text('Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (newName == null ||
        newName.trim().isEmpty) {
      return;
    }

    try {
      await _rfidService.renameCard(
        _card.cardId,
        newName.trim(),
      );

      if (!mounted) return;

      setState(() {
        _card = _card.copyWith(
          cardName:
              newName.trim(),
        );
      });

      _showMessage(
        'Card renamed successfully.',
      );
    } catch (e) {
      _showMessage(
        'Could not rename card.',
      );
    }
  }

  // ============================================================
  // CATEGORY
  // ============================================================

  Future<void> _changeCategory() async {
    final categories = [
      'Access',
      'Identification',
      'Transit',
      'Membership',
      'Payment',
      'University',
      'Research',
      'Other',
    ];

    final theme =
        Theme.of(context);

    final colors =
        theme.colorScheme;

    final selected =
        await showModalBottomSheet<String>(
      context: context,
      backgroundColor:
          colors.surface,

      shape:
          const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),

      builder: (context) {
        return SafeArea(
          child: Padding(
            padding:
                const EdgeInsets.fromLTRB(
              20,
              18,
              20,
              20,
            ),

            child: Column(
              mainAxisSize:
                  MainAxisSize.min,

              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'Select Category',
                  style: TextStyle(
                    color:
                        colors.onSurface,
                    fontSize: 18,
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),

                const SizedBox(
                  height: 15,
                ),

                ...categories.map(
                  (category) {
                    final selected =
                        category ==
                            _card.category;

                    return ListTile(
                      contentPadding:
                          EdgeInsets.zero,

                      leading: Icon(
                        selected
                            ? Icons
                                .radio_button_checked
                            : Icons
                                .radio_button_off,
                        color:
                            selected
                                ? colors
                                    .primary
                                : colors
                                    .onSurface
                                    .withValues(
                                  alpha: .50,
                                ),
                      ),

                      title: Text(
                        category,
                        style:
                            TextStyle(
                          color:
                              colors
                                  .onSurface,
                          fontWeight:
                              selected
                                  ? FontWeight
                                      .w700
                                  : FontWeight
                                      .w500,
                        ),
                      ),

                      onTap: () {
                        Navigator.pop(
                          context,
                          category,
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected == null ||
        selected == _card.category) {
      return;
    }

    try {
      await _rfidService.updateCategory(
        _card.cardId,
        selected,
      );

      if (!mounted) return;

      setState(() {
        _card = _card.copyWith(
          category: selected,
        );
      });

      _showMessage(
        'Category updated.',
      );
    } catch (_) {
      _showMessage(
        'Could not update category.',
      );
    }
  }

  // ============================================================
  // NOTES
  // ============================================================

  Future<void> _editNotes() async {
    final controller =
        TextEditingController(
      text: _card.notes,
    );

    final theme =
        Theme.of(context);

    final colors =
        theme.colorScheme;

    final notes =
        await showDialog<String>(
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

          title:
              const Text(
            'Edit Notes',
          ),

          content:
              TextField(
            controller:
                controller,
            autofocus: true,
            maxLines: 5,
            decoration:
                const InputDecoration(
              hintText:
                  'Add notes about this card...',
              alignLabelWithHint:
                  true,
            ),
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
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  controller.text.trim(),
                );
              },
              child:
                  const Text('Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (notes == null) {
      return;
    }

    try {
      await _rfidService.updateNotes(
        _card.cardId,
        notes,
      );

      if (!mounted) return;

      setState(() {
        _card = _card.copyWith(
          notes: notes,
        );
      });

      _showMessage(
        'Notes updated.',
      );
    } catch (_) {
      _showMessage(
        'Could not update notes.',
      );
    }
  }

  // ============================================================
  // DELETE
  // ============================================================

  Future<void> _deleteCard() async {
    if (_isDeleting) return;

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

              const SizedBox(
                width: 10,
              ),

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
            '"${_card.cardName}" will be permanently removed from your saved cards.',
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
        _card.cardId,
      );

      if (!mounted) return;

      Navigator.pop(
        context,
        true,
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isDeleting = false;
      });

      _showMessage(
        'Could not delete card.',
      );
    }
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
        'dd MMM yyyy, hh:mm:ss a',
      ).format(date);
    } catch (_) {
      return 'Not available';
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content:
            Text(message),
      ),
    );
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

    final accent =
        colors.primary;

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
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),

        title: Text(
          'Card Details',
          style: TextStyle(
            color: text,
            fontWeight:
                FontWeight.w800,
          ),
        ),

        actions: [
          IconButton(
            tooltip:
                'Favorite',
            onPressed:
                _toggleFavorite,
            icon: Icon(
              _card.favorite
                  ? Icons
                      .star_rounded
                  : Icons
                      .star_border_rounded,
              color:
                  _card.favorite
                      ? Colors.amber
                      : muted,
            ),
          ),
        ],
      ),

      body:
          RefreshIndicator(
        onRefresh:
            _refreshCard,

        child:
            SingleChildScrollView(
          physics:
              const AlwaysScrollableScrollPhysics(),

          padding:
              const EdgeInsets.fromLTRB(
            20,
            10,
            20,
            35,
          ),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              // ==================================================
              // HEADER
              // ==================================================

              Center(
                child: Column(
                  children: [
                    Container(
                      width: 82,
                      height: 82,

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
                        Icons
                            .contactless_rounded,
                        color:
                            accent,
                        size: 40,
                      ),
                    ),

                    const SizedBox(
                      height: 15,
                    ),

                    Text(
                      _card.cardName,
                      textAlign:
                          TextAlign.center,
                      style: TextStyle(
                        color: text,
                        fontSize: 21,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),

                    const SizedBox(
                      height: 6,
                    ),

                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),

                      decoration:
                          BoxDecoration(
                        color:
                            accent.withValues(
                          alpha: .10,
                        ),
                        borderRadius:
                            BorderRadius.circular(
                          20,
                        ),
                      ),

                      child: Text(
                        _card.category,
                        style: TextStyle(
                          color:
                              accent,
                          fontSize: 11,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(
                height: 25,
              ),

              // ==================================================
              // ACTIONS
              // ==================================================

              Row(
                children: [
                  Expanded(
                    child:
                        _actionButton(
                      icon:
                          Icons.edit_outlined,
                      label:
                          'Rename',
                      onTap:
                          _renameCard,
                      accent:
                          accent,
                      border:
                          border,
                      text:
                          text,
                    ),
                  ),

                  const SizedBox(
                    width: 10,
                  ),

                  Expanded(
                    child:
                        _actionButton(
                      icon:
                          _card.favorite
                              ? Icons
                                  .star_rounded
                              : Icons
                                  .star_border_rounded,
                      label:
                          _card.favorite
                              ? 'Favorite'
                              : 'Favorite',
                      onTap:
                          _toggleFavorite,
                      accent:
                          accent,
                      border:
                          border,
                      text:
                          text,
                    ),
                  ),
                ],
              ),

              const SizedBox(
                height: 10,
              ),

              Row(
                children: [
                  Expanded(
                    child:
                        _actionButton(
                      icon:
                          Icons
                              .category_outlined,
                      label:
                          'Category',
                      onTap:
                          _changeCategory,
                      accent:
                          accent,
                      border:
                          border,
                      text:
                          text,
                    ),
                  ),

                  const SizedBox(
                    width: 10,
                  ),

                  Expanded(
                    child:
                        _actionButton(
                      icon:
                          Icons
                              .notes_outlined,
                      label:
                          'Notes',
                      onTap:
                          _editNotes,
                      accent:
                          accent,
                      border:
                          border,
                      text:
                          text,
                    ),
                  ),
                ],
              ),

              const SizedBox(
                height: 25,
              ),

              // ==================================================
              // NOTES
              // ==================================================

              _sectionTitle(
                'Notes',
                text,
              ),

              const SizedBox(
                height: 10,
              ),

              _infoCard(
                child: Row(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,

                  children: [
                    Icon(
                      Icons
                          .notes_outlined,
                      color:
                          muted,
                      size: 20,
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    Expanded(
                      child:
                          Text(
                        _card.notes
                                .trim()
                                .isEmpty
                            ? 'No notes added.'
                            : _card.notes,
                        style:
                            TextStyle(
                          color:
                              _card.notes
                                      .trim()
                                      .isEmpty
                                  ? muted
                                  : text,
                          fontSize:
                              13,
                          height:
                              1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(
                height: 24,
              ),

              // ==================================================
              // SCAN ACTIVITY
              // ==================================================

              _sectionTitle(
                'Scan Activity',
                text,
              ),

              const SizedBox(
                height: 10,
              ),

              _infoCard(
                child: Column(
                  children: [
                    _detailRow(
                      Icons
                          .repeat_rounded,
                      'Scan Count',
                      '${_card.scanCount}',
                      text,
                      muted,
                    ),

                    const Divider(
                      height: 24,
                    ),

                    _detailRow(
                      Icons
                          .access_time_rounded,
                      'Last Scanned',
                      _formatTime(
                        _card
                            .lastScannedAt,
                      ),
                      text,
                      muted,
                    ),

                    const Divider(
                      height: 24,
                    ),

                    _detailRow(
                      Icons
                          .bookmark_added_outlined,
                      'Saved',
                      _formatTime(
                        _card.savedAt,
                      ),
                      text,
                      muted,
                    ),
                  ],
                ),
              ),

              // ==================================================
              // TECHNICAL DETAILS
              // ==================================================

              if (widget
                  .isStudentResearcher) ...[
                const SizedBox(
                  height: 24,
                ),

                _sectionTitle(
                  'Technical Details',
                  text,
                ),

                const SizedBox(
                  height: 10,
                ),

                _infoCard(
                  child: Column(
                    children: [
                      _detailRow(
                        Icons
                            .fingerprint_rounded,
                        'UID',
                        _card.uid,
                        text,
                        muted,
                      ),

                      const Divider(
                        height: 24,
                      ),

                      _detailRow(
                        Icons
                            .numbers_rounded,
                        'UID Length',
                        '${_card.uidLength} bytes',
                        text,
                        muted,
                      ),

                      const Divider(
                        height: 24,
                      ),

                      _detailRow(
                        Icons
                            .memory_rounded,
                        'Technology / Type',
                        _card.type,
                        text,
                        muted,
                      ),

                      const Divider(
                        height: 24,
                      ),

                      _detailRow(
                        Icons
                            .sensors_rounded,
                        'Source',
                        _card.source,
                        text,
                        muted,
                      ),

                      const Divider(
                        height: 24,
                      ),

                      _detailRow(
                        Icons
                            .developer_board_rounded,
                        'Module',
                        _card.module,
                        text,
                        muted,
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(
                height: 30,
              ),

              // ==================================================
              // DELETE
              // ==================================================

              SizedBox(
                width:
                    double.infinity,
                height: 50,

                child:
                    OutlinedButton.icon(
                  onPressed:
                      _isDeleting
                          ? null
                          : _deleteCard,

                  icon:
                      _isDeleting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child:
                                  CircularProgressIndicator(
                                strokeWidth:
                                    2,
                              ),
                            )
                          : const Icon(
                              Icons
                                  .delete_outline_rounded,
                              color:
                                  Colors.red,
                            ),

                  label: Text(
                    _isDeleting
                        ? 'Deleting...'
                        : 'Delete Card',
                    style:
                        const TextStyle(
                      color:
                          Colors.red,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),

                  style:
                      OutlinedButton.styleFrom(
                    side:
                        BorderSide(
                      color:
                          Colors.red
                              .withValues(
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
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // ACTION BUTTON
  // ============================================================

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color accent,
    required Color border,
    required Color text,
  }) {
    return Material(
      color:
          Theme.of(context)
              .colorScheme
              .surface,

      borderRadius:
          BorderRadius.circular(14),

      child: InkWell(
        borderRadius:
            BorderRadius.circular(14),

        onTap: onTap,

        child: Container(
          height: 48,

          decoration:
              BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              14,
            ),

            border:
                Border.all(
              color: border,
            ),
          ),

          child: Row(
            mainAxisAlignment:
                MainAxisAlignment.center,

            children: [
              Icon(
                icon,
                color: accent,
                size: 19,
              ),

              const SizedBox(
                width: 7,
              ),

              Text(
                label,
                style: TextStyle(
                  color: text,
                  fontSize: 12,
                  fontWeight:
                      FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(
    String title,
    Color text,
  ) {
    return Text(
      title,
      style: TextStyle(
        color: text,
        fontSize: 15,
        fontWeight:
            FontWeight.w800,
      ),
    );
  }

  // ============================================================
  // INFO CARD
  // ============================================================

  Widget _infoCard({
    required Widget child,
  }) {
    final colors =
        Theme.of(context)
            .colorScheme;

    final isDark =
        Theme.of(context)
                .brightness ==
            Brightness.dark;

    return Container(
      width: double.infinity,

      padding:
          const EdgeInsets.all(17),

      decoration:
          BoxDecoration(
        color:
            colors.surface,

        borderRadius:
            BorderRadius.circular(
          18,
        ),

        border:
            Border.all(
          color:
              colors.onSurface
                  .withValues(
            alpha:
                isDark
                    ? .05
                    : .10,
          ),
        ),
      ),

      child: child,
    );
  }

  // ============================================================
  // DETAIL ROW
  // ============================================================

  Widget _detailRow(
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
                  fontSize: 10,
                ),
              ),

              const SizedBox(
                height: 4,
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