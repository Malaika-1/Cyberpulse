import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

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
    final text = colors.onSurface;

    final muted = colors.onSurface.withValues(alpha: .62);

    final border = colors.onSurface.withValues(
      alpha: isDark ? .055 : .10,
    );

    final dividerColor = colors.onSurface.withValues(
      alpha: isDark ? .045 : .08,
    );

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Privacy',
          style: TextStyle(
            color: text,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          22,
          10,
          22,
          35,
        ),
        children: [
          _hero(
            card: card,
            accent: accent,
            text: text,
            muted: muted,
          ),

          const SizedBox(height: 22),

          _section(
            title: 'YOUR ACCOUNT',
            card: card,
            muted: muted,
            border: border,
            children: [
              _row(
                icon: Icons.email_outlined,
                title: 'Account email',
                value: user?.email ?? 'Not available',
                field: field,
                accent: accent,
                muted: muted,
                text: text,
              ),

              _divider(dividerColor),

              _row(
                icon: Icons.verified_user_outlined,
                title: 'Email verification',
                value: user?.emailVerified == true
                    ? 'Verified'
                    : 'Not verified',
                field: field,
                accent: accent,
                muted: muted,
                text: text,
              ),
            ],
          ),

          const SizedBox(height: 22),

          _section(
            title: 'DATA PRINCIPLES',
            card: card,
            muted: muted,
            border: border,
            children: [
              _privacyPoint(
                icon: Icons.person_outline,
                title: 'Account data',
                description:
                    'Your profile information is associated with your Firebase account.',
                accent: accent,
                text: text,
                muted: muted,
              ),

              _divider(dividerColor),

              _privacyPoint(
                icon: Icons.devices_outlined,
                title: 'Device association',
                description:
                    'Your paired device ID is stored with your account so the app can identify your CyberPulse device.',
                accent: accent,
                text: text,
                muted: muted,
              ),

              _divider(dividerColor),

              _privacyPoint(
                icon: Icons.storage_outlined,
                title: 'Saved signals',
                description:
                    'Signals and logs are stored according to the CyberPulse data-management settings and Firebase rules.',
                accent: accent,
                text: text,
                muted: muted,
              ),

              _divider(dividerColor),

              _privacyPoint(
                icon: Icons.lock_outline,
                title: 'Access control',
                description:
                    'Sensitive data should be protected by authenticated, user-scoped Firebase access rules.',
                accent: accent,
                text: text,
                muted: muted,
              ),
            ],
          ),

          const SizedBox(height: 22),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: field,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  color: accent,
                ),

                const SizedBox(width: 11),

                Expanded(
                  child: Text(
                    'CyberPulse should never be used to collect another person’s private information without permission.',
                    style: TextStyle(
                      color: muted,
                      fontSize: 10,
                      height: 1.5,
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

  Widget _hero({
    required Color card,
    required Color accent,
    required Color text,
    required Color muted,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accent.withValues(alpha: .12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.privacy_tip_outlined,
            color: accent,
            size: 30,
          ),

          const SizedBox(height: 13),

          Text(
            'Privacy by Design',
            style: TextStyle(
              color: text,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'CyberPulse separates user identity, device association, and signal data so the application can apply appropriate access controls.',
            style: TextStyle(
              color: muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _section({
    required String title,
    required Color card,
    required Color muted,
    required Color border,
    required List<Widget> children,
  }) {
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
            color: card,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: border,
            ),
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _row({
    required IconData icon,
    required String title,
    required String value,
    required Color field,
    required Color accent,
    required Color muted,
    required Color text,
  }) {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: field,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: accent,
              size: 20,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                    color: text,
                    fontSize: 12,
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

  Widget _privacyPoint({
    required IconData icon,
    required String title,
    required String description,
    required Color accent,
    required Color text,
    required Color muted,
  }) {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: accent,
            size: 21,
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: text,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  description,
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(Color color) {
    return Divider(
      height: 1,
      indent: 70,
      color: color,
    );
  }
}