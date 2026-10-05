import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'profile_screen.dart';
import 'security_screen.dart';
import 'device_pairing_screen.dart';
import 'ethical_use_screen.dart';
import 'privacy_screen.dart';
import 'app_preferences_screen.dart';
import 'about_screen.dart';

class SettingsScreen extends StatelessWidget {
  final bool isStudentResearcher;

  const SettingsScreen({
    super.key,
    required this.isStudentResearcher,
  });

  void _open(
    BuildContext context,
    Widget screen,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final card = colors.surface;
    final text = colors.onSurface;
    final muted = colors.onSurface.withValues(alpha: .62);
    final accent = colors.primary;

    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Sign Out?',
            style: TextStyle(
              color: text,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'Are you sure you want to sign out of CyberPulse?',
            style: TextStyle(
              color: muted,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Cancel',
                style: TextStyle(color: muted),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Sign Out',
                style: TextStyle(
                  color: accent,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true) return;

    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.pushNamedAndRemoveUntil(
      context,
      '/login',
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final background = theme.scaffoldBackgroundColor;
    final card = colors.surface;

    final field = isDark
        ? const Color(0xFF151E31)
        : const Color(0xFFF0F4F5);

    final accent = colors.primary;
    final secondary = colors.secondary;
    final text = colors.onSurface;

    final muted = colors.onSurface.withValues(alpha: .62);

    final border = colors.onSurface.withValues(
      alpha: isDark ? .055 : .10,
    );

    final dividerColor = colors.onSurface.withValues(
      alpha: isDark ? .045 : .08,
    );

    final danger = isDark
        ? const Color(0xFFFF6B6B)
        : const Color(0xFFD32F2F);

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          if (isDark)
            Positioned(
              top: -100,
              right: -100,
              child: _glow(
                secondary.withValues(alpha: 0.12),
                280,
              ),
            ),

          if (isDark)
            Positioned(
              bottom: -120,
              left: -120,
              child: _glow(
                accent.withValues(alpha: 0.07),
                300,
              ),
            ),

          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // ============================================================
                // HEADER
                // ============================================================

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      22,
                      20,
                      22,
                      10,
                    ),
                    child: Row(
                      children: [
                        _backButton(
                          context,
                          field: field,
                          text: text,
                          border: border,
                        ),

                        const SizedBox(width: 14),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Settings',
                                style: TextStyle(
                                  color: text,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ),

                              const SizedBox(height: 4),

                              Text(
                                'Manage your CyberPulse experience',
                                style: TextStyle(
                                  color: muted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: field,
                            borderRadius:
                                BorderRadius.circular(14),
                            border: Border.all(
                              color: border,
                            ),
                          ),
                          child: Icon(
                            Icons.settings_outlined,
                            color: accent,
                            size: 21,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ============================================================
                // ACCOUNT HEADER
                // ============================================================

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      22,
                      15,
                      22,
                      0,
                    ),
                    child: _accountHeader(
                      user,
                      card: card,
                      field: field,
                      accent: accent,
                      secondary: secondary,
                      text: text,
                      muted: muted,
                      border: border,
                    ),
                  ),
                ),

                // ============================================================
                // ACCOUNT
                // ============================================================

                SliverToBoxAdapter(
                  child: _section(
                    context,
                    title: 'ACCOUNT',
                    card: card,
                    muted: muted,
                    border: border,
                    children: [
                      _settingTile(
                        context,
                        icon: Icons.person_outline,
                        title: 'Profile',
                        subtitle:
                            'Manage your account information',
                        field: field,
                        accent: accent,
                        text: text,
                        muted: muted,
                        onTap: () => _open(
                          context,
                          const ProfileScreen(),
                        ),
                      ),

                      _divider(dividerColor),

                      _settingTile(
                        context,
                        icon: Icons.lock_outline,
                        title: 'Security',
                        subtitle:
                            'Password and account security',
                        field: field,
                        accent: accent,
                        text: text,
                        muted: muted,
                        onTap: () => _open(
                          context,
                          const SecurityScreen(),
                        ),
                      ),
                    ],
                  ),
                ),

                // ============================================================
                // DEVICE
                // ============================================================

                SliverToBoxAdapter(
                  child: _section(
                    context,
                    title: 'DEVICE',
                    card: card,
                    muted: muted,
                    border: border,
                    children: [
                      _settingTile(
                        context,
                        icon: Icons.link,
                        title: 'Device Pairing',
                        subtitle:
                            'Connect your CyberPulse device',
                        field: field,
                        accent: accent,
                        text: text,
                        muted: muted,
                        onTap: () => _open(
                          context,
                          const DevicePairingScreen(),
                        ),
                      ),
                    ],
                  ),
                ),

                // ============================================================
                // SAFETY & PRIVACY
                // ============================================================

                SliverToBoxAdapter(
                  child: _section(
                    context,
                    title: 'SAFETY & PRIVACY',
                    card: card,
                    muted: muted,
                    border: border,
                    children: [
                      _settingTile(
                        context,
                        icon: Icons.shield_outlined,
                        title: 'Ethical Use',
                        subtitle:
                            'Responsible CyberPulse usage',
                        field: field,
                        accent: accent,
                        text: text,
                        muted: muted,
                        onTap: () => _open(
                          context,
                          const EthicalUseScreen(),
                        ),
                      ),

                      _divider(dividerColor),

                      _settingTile(
                        context,
                        icon: Icons.privacy_tip_outlined,
                        title: 'Privacy',
                        subtitle:
                            'Permissions and data privacy',
                        field: field,
                        accent: accent,
                        text: text,
                        muted: muted,
                        onTap: () => _open(
                          context,
                          const PrivacyScreen(),
                        ),
                      ),
                    ],
                  ),
                ),

                // ============================================================
                // PREFERENCES
                // ============================================================

                SliverToBoxAdapter(
                  child: _section(
                    context,
                    title: 'PREFERENCES',
                    card: card,
                    muted: muted,
                    border: border,
                    children: [
                      _settingTile(
                        context,
                        icon: Icons.tune,
                        title: 'App Preferences',
                        subtitle:
                            'Customize your app experience',
                        field: field,
                        accent: accent,
                        text: text,
                        muted: muted,
                        onTap: () => _open(
                          context,
                          const AppPreferencesScreen(),
                        ),
                      ),
                    ],
                  ),
                ),

                // ============================================================
                // ABOUT
                // ============================================================

                SliverToBoxAdapter(
                  child: _section(
                    context,
                    title: 'ABOUT',
                    card: card,
                    muted: muted,
                    border: border,
                    children: [
                      _settingTile(
                        context,
                        icon: Icons.info_outline,
                        title: 'About CyberPulse',
                        subtitle:
                            'Project information and version',
                        field: field,
                        accent: accent,
                        text: text,
                        muted: muted,
                        onTap: () => _open(
                          context,
                          const AboutScreen(),
                        ),
                      ),
                    ],
                  ),
                ),

                // ============================================================
                // SIGN OUT
                // ============================================================

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      22,
                      8,
                      22,
                      35,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: OutlinedButton.icon(
                            onPressed: () => _logout(context),
                            icon: Icon(
                              Icons.logout,
                              size: 19,
                              color: danger,
                            ),
                            label: Text(
                              'Sign Out',
                              style: TextStyle(
                                color: danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: danger,
                              side: BorderSide(
                                color: danger.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        Text(
                          'CYBERPULSE',
                          style: TextStyle(
                            color: accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.2,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          'Smart Signal Intelligence',
                          style: TextStyle(
                            color: muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // ACCOUNT HEADER
  // ==========================================================================

  Widget _accountHeader(
    User? user, {
    required Color card,
    required Color field,
    required Color accent,
    required Color secondary,
    required Color text,
    required Color muted,
    required Color border,
  }) {
    final name =
        user?.displayName?.trim().isNotEmpty == true
            ? user!.displayName!
            : 'CyberPulse User';

    final email =
        user?.email ?? 'No email available';

    final researcherColor = accent;

    final everydayColor = _isLightBlue(secondary)
        ? secondary
        : const Color(0xFF527DFF);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              shape: BoxShape.circle,
              border: Border.all(
                color: accent.withValues(alpha: 0.25),
              ),
            ),
            child: Icon(
              Icons.person_outline,
              color: accent,
              size: 26,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: (isStudentResearcher
                            ? researcherColor
                            : everydayColor)
                        .withValues(alpha: 0.10),
                    borderRadius:
                        BorderRadius.circular(8),
                  ),
                  child: Text(
                    isStudentResearcher
                        ? 'STUDENT / RESEARCHER'
                        : 'EVERYDAY USER',
                    style: TextStyle(
                      color: isStudentResearcher
                          ? researcherColor
                          : everydayColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // SECTION
  // ==========================================================================

  Widget _section(
    BuildContext context, {
    required String title,
    required Color card,
    required Color muted,
    required Color border,
    required List<Widget> children,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        22,
        25,
        22,
        0,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              title,
              style: TextStyle(
                color: muted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ),

          const SizedBox(height: 9),

          Container(
            decoration: BoxDecoration(
              color: card,
              borderRadius:
                  BorderRadius.circular(19),
              border: Border.all(
                color: border,
              ),
            ),
            child: Column(
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // SETTING TILE
  // ==========================================================================

  Widget _settingTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Color field,
    required Color accent,
    required Color text,
    required Color muted,
    String? badge,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius:
          BorderRadius.circular(19),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 14,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: field,
                borderRadius:
                    BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: accent,
                size: 21,
              ),
            ),

            const SizedBox(width: 13),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: text,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                      if (badge != null) ...[
                        const SizedBox(width: 7),

                        Container(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration:
                              BoxDecoration(
                            color: accent
                                .withValues(
                              alpha: 0.08,
                            ),
                            borderRadius:
                                BorderRadius.circular(
                              5,
                            ),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              color: accent,
                              fontSize: 7,
                              fontWeight:
                                  FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  const SizedBox(height: 4),

                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow:
                        TextOverflow.ellipsis,
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            Icon(
              Icons.chevron_right,
              color:
                  muted.withValues(alpha: .70),
              size: 21,
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // DIVIDER
  // ==========================================================================

  Widget _divider(Color color) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 70,
      endIndent: 15,
      color: color,
    );
  }

  // ==========================================================================
  // BACK BUTTON
  // ==========================================================================

  Widget _backButton(
    BuildContext context, {
    required Color field,
    required Color text,
    required Color border,
  }) {
    return InkWell(
      onTap: () => Navigator.pop(context),
      borderRadius:
          BorderRadius.circular(13),
      child: Container(
        width: 43,
        height: 43,
        decoration: BoxDecoration(
          color: field,
          borderRadius:
              BorderRadius.circular(13),
          border: Border.all(
            color: border,
          ),
        ),
        child: Icon(
          Icons.arrow_back_ios_new,
          color: text,
          size: 17,
        ),
      ),
    );
  }

  // ==========================================================================
  // GLOW
  // ==========================================================================

  Widget _glow(
    Color color,
    double size,
  ) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color,
            blurRadius: size * 0.45,
            spreadRadius: size * 0.08,
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // COLOR HELPER
  // ==========================================================================

  bool _isLightBlue(Color color) {
    return color.blue > color.red &&
        color.blue > color.green;
  }
}