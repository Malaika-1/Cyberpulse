import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final bool isDark = theme.brightness == Brightness.dark;

    // ============================================================
    // THEME COLORS
    // ============================================================

    final Color background = theme.scaffoldBackgroundColor;

    final Color card = colors.surface;

    final Color field = isDark
        ? const Color(0xFF151E31)
        : const Color(0xFFF0F4F5);

    final Color accent = colors.primary;

    final Color muted = colors.onSurface.withValues(
      alpha: isDark ? 0.62 : 0.60,
    );

    final Color primaryText = colors.onSurface;

    final Color border = colors.onSurface.withValues(
      alpha: isDark ? 0.07 : 0.10,
    );

    final Color divider = colors.onSurface.withValues(
      alpha: isDark ? 0.06 : 0.08,
    );

    return Scaffold(
      backgroundColor: background,

      // ============================================================
      // APP BAR
      // ============================================================

      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: primaryText,
        elevation: 0,
        surfaceTintColor: Colors.transparent,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),

        title: Text(
          'About CyberPulse',
          style: TextStyle(
            color: primaryText,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      // ============================================================
      // BODY
      // ============================================================

      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          22,
          15,
          22,
          40,
        ),
        children: [
          _brand(
            card: card,
            accent: accent,
            primaryText: primaryText,
            isDark: isDark,
          ),

          const SizedBox(height: 25),

          _section(
            context,
            'ABOUT',
            [
              _row(
                context,
                Icons.memory_outlined,
                'Project',
                'CyberPulse',
              ),

              _divider(context),

              _row(
                context,
                Icons.description_outlined,
                'Description',
                'Advanced Digital Signal Intelligence Device',
              ),

              _divider(context),

              _row(
                context,
                Icons.school_outlined,
                'Purpose',
                'Educational, practical, and research-oriented wireless signal interaction.',
              ),

              _divider(context),

              _row(
                context,
                Icons.code_outlined,
                'Platform',
                'ESP32 + Flutter + Firebase',
              ),
            ],
          ),

          const SizedBox(height: 22),

          _section(
            context,
            'SUPPORTED TECHNOLOGIES',
            [
              _technology(
                context,
                Icons.contactless_outlined,
                'RFID / NFC',
              ),

              _technology(
                context,
                Icons.settings_remote_outlined,
                'Infrared',
              ),

              _technology(
                context,
                Icons.wifi_tethering_outlined,
                'Sub-GHz RF',
              ),

              _technology(
                context,
                Icons.wifi_outlined,
                'Wi-Fi',
              ),

              _technology(
                context,
                Icons.bluetooth_outlined,
                'Bluetooth',
              ),
            ],
          ),

          const SizedBox(height: 22),

          // ========================================================
          // FOOTER BRAND CARD
          // ========================================================

          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: field,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: accent.withValues(alpha: .10),
              ),
            ),
            child: Column(
              children: [
                Text(
                  'CYBERPULSE',
                  style: TextStyle(
                    color: accent,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  'Smart Signal Intelligence',
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),

                const SizedBox(height: 13),

                Text(
                  'Built to bridge wireless technology education with practical everyday interaction and responsible research.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 14),

                Text(
                  'Version 1.0.0',
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // BRAND HEADER
  // ==============================================================

  Widget _brand({
    required Color card,
    required Color accent,
    required Color primaryText,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accent.withValues(
            alpha: isDark ? .12 : .15,
          ),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: accent.withValues(
                alpha: isDark ? .08 : .10,
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: accent.withValues(
                  alpha: isDark ? .18 : .22,
                ),
              ),
            ),
            child: Icon(
              Icons.radar_rounded,
              color: accent,
              size: 39,
            ),
          ),

          const SizedBox(height: 17),

          Text(
            'CYBERPULSE',
            style: TextStyle(
              color: primaryText,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            'Smart Signal Intelligence',
            style: TextStyle(
              color: accent,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: .5,
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // SECTION
  // ==============================================================

  Widget _section(
    BuildContext context,
    String title,
    List<Widget> children,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final bool isDark =
        theme.brightness == Brightness.dark;

    final Color muted = colors.onSurface.withValues(
      alpha: isDark ? 0.62 : 0.60,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: muted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),

        const SizedBox(height: 9),

        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: colors.onSurface.withValues(
                alpha: isDark ? .055 : .10,
              ),
            ),
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  // ==============================================================
  // INFORMATION ROW
  // ==============================================================

  Widget _row(
    BuildContext context,
    IconData icon,
    String title,
    String value,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final bool isDark =
        theme.brightness == Brightness.dark;

    final Color muted = colors.onSurface.withValues(
      alpha: isDark ? 0.62 : 0.60,
    );

    return Padding(
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: colors.primary,
            size: 21,
          ),

          const SizedBox(width: 13),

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

                const SizedBox(height: 4),

                Text(
                  value,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // TECHNOLOGY TILE
  // ==============================================================

  Widget _technology(
    BuildContext context,
    IconData icon,
    String title,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final bool isDark =
        theme.brightness == Brightness.dark;

    final Color field = isDark
        ? const Color(0xFF151E31)
        : const Color(0xFFF0F4F5);

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: field,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(
          icon,
          color: colors.primary,
          size: 20,
        ),
      ),

      title: Text(
        title,
        style: TextStyle(
          color: colors.onSurface,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ==============================================================
  // DIVIDER
  // ==============================================================

  Widget _divider(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final bool isDark =
        theme.brightness == Brightness.dark;

    return Divider(
      height: 1,
      indent: 55,
      color: colors.onSurface.withValues(
        alpha: isDark ? .045 : .08,
      ),
    );
  }
}

