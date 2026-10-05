import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends State<EmailVerificationScreen> {
  final AuthService _authService = AuthService();

  bool _isChecking = false;
  bool _isResending = false;

  // ------------------------------------------------------------
  // THEME
  // ------------------------------------------------------------

  ThemeData get _theme => Theme.of(context);

  ColorScheme get _colors => _theme.colorScheme;

  bool get _isDark =>
      _theme.brightness == Brightness.dark;

  Color get _background =>
      _theme.scaffoldBackgroundColor;

  Color get _card =>
      _colors.surface;

  Color get _field => _isDark
      ? const Color(0xFF151E31)
      : const Color(0xFFF0F4F5);

  Color get _accent =>
      _colors.primary;

  Color get _secondary =>
      _colors.secondary;

  Color get _text =>
      _colors.onSurface;

  Color get _muted =>
      _colors.onSurface.withValues(alpha: 0.62);

  Color get _border =>
      _colors.onSurface.withValues(
        alpha: _isDark ? 0.055 : 0.10,
      );

  Color get _danger => _isDark
      ? const Color(0xFFFF6B6B)
      : const Color(0xFFD32F2F);

  // ------------------------------------------------------------
  // CHECK EMAIL VERIFICATION
  // ------------------------------------------------------------

  Future<void> _checkVerification() async {
    if (_isChecking) return;

    setState(() {
      _isChecking = true;
    });

    try {
      final user = _authService.currentUser;

      if (user == null) {
        _showMessage(
          'No account is currently signed in.',
          isError: true,
        );

        return;
      }

      await user.reload();

      final refreshedUser =
          _authService.currentUser;

      if (refreshedUser == null) {
        _showMessage(
          'Unable to check your account.',
          isError: true,
        );

        return;
      }

      if (refreshedUser.emailVerified) {
        if (!mounted) return;

        _showMessage(
          'Email verified successfully.',
          isError: false,
        );

        await Future.delayed(
          const Duration(milliseconds: 700),
        );

        if (!mounted) return;

        Navigator.pushNamedAndRemoveUntil(
          context,
          '/login',
          (route) => false,
        );
      } else {
        _showMessage(
          'Your email is not verified yet. '
          'Please check your inbox and click the verification link.',
          isError: true,
        );
      }
    } catch (e) {
      _showMessage(
        'Unable to check verification status. '
        'Please try again.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }

  // ------------------------------------------------------------
  // RESEND VERIFICATION
  // ------------------------------------------------------------

  Future<void> _resendVerification() async {
    if (_isResending) return;

    setState(() {
      _isResending = true;
    });

    final error =
        await _authService.resendVerificationEmail();

    if (!mounted) return;

    setState(() {
      _isResending = false;
    });

    if (error != null) {
      _showMessage(
        error,
        isError: true,
      );
    } else {
      _showMessage(
        'Verification email sent again. '
        'Please check your inbox.',
        isError: false,
      );
    }
  }

  // ------------------------------------------------------------
  // LOGOUT
  // ------------------------------------------------------------

  Future<void> _logout() async {
    await _authService.logout();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(
      context,
      '/login',
      (route) => false,
    );
  }

  // ------------------------------------------------------------
  // MESSAGE
  // ------------------------------------------------------------

  void _showMessage(
    String message, {
    required bool isError,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: isError
                    ? _danger
                    : _accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: _text,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: _card,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final email =
        _authService.currentUser?.email ?? '';

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          _buildBackgroundGlow(),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 30,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 500,
                  ),
                  child: Column(
                    children: [
                      _buildLogo(),

                      const SizedBox(height: 35),

                      _buildVerificationCard(email),

                      const SizedBox(height: 20),

                      _buildSecurityNote(),

                      const SizedBox(height: 25),

                      _buildLogoutButton(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // BACKGROUND
  // ------------------------------------------------------------

  Widget _buildBackgroundGlow() {
    if (!_isDark) {
      return const SizedBox.shrink();
    }

    return Stack(
      children: [
        Positioned(
          top: -130,
          right: -100,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _secondary.withValues(alpha: 0.13),
                  blurRadius: 150,
                  spreadRadius: 50,
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: -150,
          left: -100,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _accent.withValues(alpha: 0.08),
                  blurRadius: 150,
                  spreadRadius: 50,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // LOGO
  // ------------------------------------------------------------

  Widget _buildLogo() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: _accent,
            shape: BoxShape.circle,
            boxShadow: _isDark
                ? [
                    BoxShadow(
                      color: _accent.withValues(alpha: 0.7),
                      blurRadius: 14,
                    ),
                  ]
                : null,
          ),
        ),

        const SizedBox(width: 11),

        Text(
          'CYBERPULSE',
          style: TextStyle(
            color: _text,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.5,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // VERIFICATION CARD
  // ------------------------------------------------------------

  Widget _buildVerificationCard(String email) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: _border,
        ),
        boxShadow: _isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 35,
                  offset: const Offset(0, 18),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 25,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Column(
        children: [
          // Email icon
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _accent.withValues(alpha: 0.08),
              border: Border.all(
                color: _accent.withValues(alpha: 0.25),
              ),
              boxShadow: _isDark
                  ? [
                      BoxShadow(
                        color: _accent.withValues(alpha: 0.08),
                        blurRadius: 25,
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              Icons.mark_email_unread_outlined,
              color: _accent,
              size: 38,
            ),
          ),

          const SizedBox(height: 25),

          Text(
            'Verify Your Email',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _text,
              fontSize: 27,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            'We sent a verification link to:',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted.withValues(alpha: 0.9),
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 8),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: _field,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _border,
              ),
            ),
            child: Text(
              email.isEmpty
                  ? 'Your email address'
                  : email,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _accent,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(height: 18),

          Text(
            'Open your email and click the '
            'verification link. Once verified, '
            'return here and tap the button below.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted.withValues(alpha: 0.85),
              fontSize: 12.5,
              height: 1.55,
            ),
          ),

          const SizedBox(height: 25),

          // Check verification button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _isChecking
                  ? null
                  : _checkVerification,
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                disabledBackgroundColor:
                    _accent.withValues(alpha: 0.35),
                foregroundColor:
                    _isDark ? Colors.black : Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isChecking
                  ? SizedBox(
                      width: 21,
                      height: 21,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: _isDark
                            ? Colors.black
                            : Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.verified_outlined,
                          size: 20,
                        ),
                        const SizedBox(width: 9),
                        const Text(
                          'I\'ve Verified My Email',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 13),

          // Resend button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton(
              onPressed: _isResending
                  ? null
                  : _resendVerification,
              style: OutlinedButton.styleFrom(
                foregroundColor: _text,
                disabledForegroundColor:
                    _muted,
                side: BorderSide(
                  color: _accent.withValues(alpha: 0.35),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isResending
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _accent,
                      ),
                    )
                  : Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.refresh_rounded,
                          size: 19,
                          color: _accent,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Resend Verification Email',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // SECURITY NOTE
  // ------------------------------------------------------------

  Widget _buildSecurityNote() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _secondary.withValues(
          alpha: _isDark ? 0.06 : 0.08,
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: _secondary.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            color: _accent,
            size: 20,
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Text(
              'Email verification helps protect your '
              'CyberPulse account and ensures that '
              'only verified accounts can access '
              'the application.',
              style: TextStyle(
                color: _muted.withValues(alpha: 0.9),
                fontSize: 11.5,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // LOGOUT / CHANGE ACCOUNT
  // ------------------------------------------------------------

  Widget _buildLogoutButton() {
    return TextButton(
      onPressed: _logout,
      child: Text(
        'Use a different account',
        style: TextStyle(
          color: _muted,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}