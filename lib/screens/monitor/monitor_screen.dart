import 'package:flutter/material.dart';

import 'rfid/rfid_screen.dart';
import 'rf/rf_screen.dart';
import 'ir/ir_screen.dart';

class MonitorScreen extends StatelessWidget {
  final bool isStudentResearcher;

  const MonitorScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      appBar: AppBar(
        automaticallyImplyLeading: true,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        title: Text(
          'Monitor',
          style: TextStyle(
            color: colors.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20,
          10,
          20,
          30,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isStudentResearcher
                  ? 'Signal intelligence workspace'
                  : 'Your wireless environment',
              style: TextStyle(
                color: colors.onSurface.withValues(alpha: .62),
                fontSize: 11,
              ),
            ),

            const SizedBox(height: 23),

            // ==================================================
            // RFID / NFC
            // ==================================================

            _module(
              context,
              Icons.contactless_rounded,
              'RFID / NFC',
              isStudentResearcher
                  ? 'Detailed card, tag and technology analysis'
                  : 'Detect and view supported cards or tags',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RfidScreen(
                      isStudentResearcher:
                          isStudentResearcher,
                    ),
                  ),
                );
              },
            ),

            // ==================================================
            // INFRARED
            // ==================================================

            _module(
              context,
              Icons.settings_remote_rounded,
              'Infrared',
              isStudentResearcher
                  ? 'Capture and organize appliance remote signals'
                  : 'View available infrared activity',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => IrScreen(
                      isStudentResearcher:
                          isStudentResearcher,
                    ),
                  ),
                );
              },
            ),

            // ==================================================
            // SUB-GHZ RF
            // ==================================================

            _module(
              context,
              Icons.cell_tower_rounded,
              'Sub-GHz RF',
              isStudentResearcher
                  ? 'Frequency and signal analysis'
                  : 'View supported RF activity',
             onTap: () {
                  Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RfScreen(
                      isStudentResearcher: isStudentResearcher,
                    ),
                  ),
                );
                },
            ),

            // ==================================================
            // RESEARCH BANNER
            // ==================================================

            if (isStudentResearcher) ...[
              const SizedBox(height: 15),
              _researchBanner(context),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MODULE CARD
  // ============================================================

  Widget _module(
    BuildContext context,
    IconData icon,
    String title,
    String description, {
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final isDark =
        theme.brightness == Brightness.dark;

    final border = colors.onSurface.withValues(
      alpha: isDark ? .05 : .10,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),

      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(19),

        child: InkWell(
          onTap: onTap,

          borderRadius:
              BorderRadius.circular(19),

          child: Container(
            padding: const EdgeInsets.all(16),

            decoration: BoxDecoration(
              borderRadius:
                  BorderRadius.circular(19),

              border: Border.all(
                color: border,
              ),
            ),

            child: Row(
              children: [
                // ------------------------------------------
                // ICON
                // ------------------------------------------

                Container(
                  width: 45,
                  height: 45,

                  decoration: BoxDecoration(
                    color: colors.primary
                        .withValues(alpha: .06),

                    borderRadius:
                        BorderRadius.circular(13),
                  ),

                  child: Icon(
                    icon,
                    color: colors.primary,
                  ),
                ),

                const SizedBox(width: 13),

                // ------------------------------------------
                // TEXT
                // ------------------------------------------

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 13,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        description,
                        style: TextStyle(
                          color: colors.onSurface
                              .withValues(alpha: .62),
                          fontSize: 10,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                // ------------------------------------------
                // ARROW
                // ------------------------------------------

                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.onSurface
                      .withValues(alpha: .38),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // RESEARCH BANNER
  // ============================================================

  Widget _researchBanner(
    BuildContext context,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final isDark =
        theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: colors.primary.withValues(
          alpha: isDark ? .035 : .06,
        ),

        borderRadius:
            BorderRadius.circular(17),

        border: Border.all(
          color: colors.primary.withValues(
            alpha: isDark ? .10 : .15,
          ),
        ),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.insights_outlined,
            color: colors.primary,
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Text(
              'Research mode provides technical metadata, signal visualizations, analysis tools and educational context.',
              style: TextStyle(
                color: colors.onSurface
                    .withValues(alpha: .62),
                fontSize: 10,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}