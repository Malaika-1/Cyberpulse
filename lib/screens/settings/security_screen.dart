import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() =>
      _SecurityScreenState();
}

class _SecurityScreenState
    extends State<SecurityScreen> {
  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  final _formKey = GlobalKey<FormState>();

  final _currentPasswordController =
      TextEditingController();

  final _newPasswordController =
      TextEditingController();

  final _confirmPasswordController =
      TextEditingController();

  bool _currentVisible = false;
  bool _newVisible = false;
  bool _confirmVisible = false;

  bool _changingPassword = false;
  bool _sendingVerification = false;

  ThemeData get _theme => Theme.of(context);

  ColorScheme get _colors => _theme.colorScheme;

  bool get _isDark =>
      _theme.brightness == Brightness.dark;

  Color get _background =>
      _theme.scaffoldBackgroundColor;

  Color get _card => _colors.surface;

  Color get _field => _isDark
      ? const Color(0xFF151E31)
      : const Color(0xFFF0F4F5);

  Color get _accent => _colors.primary;

  Color get _secondary => _colors.secondary;

  Color get _text => _colors.onSurface;

  Color get _muted =>
      _colors.onSurface.withValues(alpha: .62);

  Color get _border =>
      _colors.onSurface.withValues(
        alpha: _isDark ? .055 : .10,
      );

  Color get _dividerColor =>
      _colors.onSurface.withValues(
        alpha: _isDark ? .045 : .08,
      );

  Color get _warning => _isDark
      ? const Color(0xFFFFB74D)
      : const Color(0xFFEF6C00);

  Color get _danger => _isDark
      ? const Color(0xFFFF6B6B)
      : const Color(0xFFD32F2F);

  User? get user => _auth.currentUser;

  bool get isEmailPasswordUser {
    return user?.providerData.any(
          (provider) =>
              provider.providerId == 'password',
        ) ??
        false;
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final currentPassword =
        _currentPasswordController.text.trim();

    final newPassword =
        _newPasswordController.text.trim();

    try {
      setState(() {
        _changingPassword = true;
      });

      final currentUser = _auth.currentUser;

      if (currentUser == null ||
          currentUser.email == null) {
        throw Exception(
          'No authenticated user.',
        );
      }

      final credential =
          EmailAuthProvider.credential(
        email: currentUser.email!,
        password: currentPassword,
      );

      await currentUser
          .reauthenticateWithCredential(
        credential,
      );

      await currentUser.updatePassword(
        newPassword,
      );

      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();

      if (!mounted) return;

      setState(() {
        _changingPassword = false;
      });

      _showMessage(
        'Password changed successfully.',
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _changingPassword = false;
      });

      String message;

      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          message =
              'Current password is incorrect.';
          break;

        case 'weak-password':
          message =
              'The new password is too weak.';
          break;

        case 'requires-recent-login':
          message =
              'Please sign in again before changing your password.';
          break;

        default:
          message =
              'Unable to change password.';
      }

      _showMessage(
        message,
        isError: true,
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _changingPassword = false;
      });

      _showMessage(
        'Unable to change password.',
        isError: true,
      );
    }
  }

  Future<void> _sendVerificationEmail() async {
    final currentUser = _auth.currentUser;

    if (currentUser == null ||
        currentUser.email == null) {
      return;
    }

    try {
      setState(() {
        _sendingVerification = true;
      });

      await currentUser.sendEmailVerification();

      if (!mounted) return;

      setState(() {
        _sendingVerification = false;
      });

      _showMessage(
        'Verification email sent.',
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _sendingVerification = false;
      });

      _showMessage(
        e.message ??
            'Unable to send verification email.',
        isError: true,
      );
    }
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isError ? _danger : _card,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = user;

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          if (_isDark)
            Positioned(
              top: -100,
              right: -100,
              child: _glow(
                const Color(0xFF0057FF)
                    .withValues(alpha: .12),
                280,
              ),
            ),

          if (_isDark)
            Positioned(
              bottom: -120,
              left: -120,
              child: _glow(
                _accent.withValues(alpha: .07),
                300,
              ),
            ),

          SafeArea(
            child: CustomScrollView(
              physics:
                  const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _header(context),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(
                      22,
                      10,
                      22,
                      0,
                    ),
                    child: _securityStatus(
                      currentUser,
                    ),
                  ),
                ),

                if (!isEmailPasswordUser)
                  SliverToBoxAdapter(
                    child: _section(
                      title: 'SIGN-IN PROVIDER',
                      child: _providerCard(
                        currentUser,
                      ),
                    ),
                  ),

                if (isEmailPasswordUser)
                  SliverToBoxAdapter(
                    child: _section(
                      title: 'PASSWORD',
                      child: _passwordSection(),
                    ),
                  ),

                SliverToBoxAdapter(
                  child: _section(
                    title: 'EMAIL SECURITY',
                    child: _emailSecurity(
                      currentUser,
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: _section(
                    title: 'ACCOUNT PROTECTION',
                    child: _protectionInfo(),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(
                      22,
                      24,
                      22,
                      35,
                    ),
                    child: Text(
                      'CyberPulse requires recent authentication for sensitive account operations.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                        height: 1.5,
                      ),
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

  Widget _securityStatus(User? currentUser) {
    final verified =
        currentUser?.emailVerified ?? false;

    final statusColor =
        verified ? _accent : _warning;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius:
            BorderRadius.circular(22),
        border: Border.all(
          color: statusColor.withValues(
            alpha: .15,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: statusColor.withValues(
                alpha: .08,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              verified
                  ? Icons.verified_user_outlined
                  : Icons.warning_amber_outlined,
              color: statusColor,
              size: 25,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  verified
                      ? 'Account is protected'
                      : 'Email verification required',
                  style: TextStyle(
                    color: _text,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  verified
                      ? 'Your email address has been verified.'
                      : 'Verify your email to improve account security.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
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

  Widget _providerCard(User? currentUser) {
    final provider =
        currentUser?.providerData.isNotEmpty == true
            ? currentUser!
                .providerData
                .first
                .providerId
            : 'unknown';

    final isGoogle =
        provider == 'google.com';

    return Padding(
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: _field,
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: Icon(
              isGoogle
                  ? Icons.g_mobiledata
                  : Icons.lock_outline,
              color: _accent,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  isGoogle
                      ? 'Google Sign-In'
                      : 'External Provider',
                  style: TextStyle(
                    color: _text,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Password changes are managed by your sign-in provider.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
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

  Widget _passwordSection() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            _passwordField(
              controller:
                  _currentPasswordController,
              label: 'Current Password',
              visible: _currentVisible,
              onVisibilityChanged: () {
                setState(() {
                  _currentVisible =
                      !_currentVisible;
                });
              },
              validator: (value) {
                if (value == null ||
                    value.isEmpty) {
                  return 'Enter your current password';
                }

                return null;
              },
            ),

            const SizedBox(height: 13),

            _passwordField(
              controller:
                  _newPasswordController,
              label: 'New Password',
              visible: _newVisible,
              onVisibilityChanged: () {
                setState(() {
                  _newVisible =
                      !_newVisible;
                });
              },
              validator: (value) {
                if (value == null ||
                    value.isEmpty) {
                  return 'Enter a new password';
                }

                if (value.length < 8) {
                  return 'Password must contain at least 8 characters';
                }

                return null;
              },
            ),

            const SizedBox(height: 13),

            _passwordField(
              controller:
                  _confirmPasswordController,
              label: 'Confirm New Password',
              visible: _confirmVisible,
              onVisibilityChanged: () {
                setState(() {
                  _confirmVisible =
                      !_confirmVisible;
                });
              },
              validator: (value) {
                if (value == null ||
                    value.isEmpty) {
                  return 'Confirm your new password';
                }

                if (value !=
                    _newPasswordController.text) {
                  return 'Passwords do not match';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _changingPassword
                    ? null
                    : _changePassword,
                style:
                    ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: _isDark
                      ? Colors.black
                      : Colors.white,
                  disabledBackgroundColor:
                      _accent.withValues(
                    alpha: .35,
                  ),
                  elevation: 0,
                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(14),
                  ),
                ),
                child: _changingPassword
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child:
                            CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _isDark
                              ? Colors.black
                              : Colors.white,
                        ),
                      )
                    : const Text(
                        'Change Password',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.w800,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emailSecurity(User? currentUser) {
    final verified =
        currentUser?.emailVerified ?? false;

    final statusColor =
        verified ? _accent : _warning;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: _field,
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: Icon(
              verified
                  ? Icons.mark_email_read_outlined
                  : Icons.mark_email_unread_outlined,
              color: statusColor,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  verified
                      ? 'Email Verified'
                      : 'Email Not Verified',
                  style: TextStyle(
                    color: _text,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  currentUser?.email ??
                      'No email available',
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          if (!verified)
            TextButton(
              onPressed: _sendingVerification
                  ? null
                  : _sendVerificationEmail,
              child: _sendingVerification
                  ? SizedBox(
                      width: 17,
                      height: 17,
                      child:
                          CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _accent,
                      ),
                    )
                  : Text(
                      'Verify',
                      style: TextStyle(
                        color: _accent,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),
            ),
        ],
      ),
    );
  }

  Widget _protectionInfo() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _securityInfoRow(
            Icons.key_outlined,
            'Password Protection',
            'Sensitive password operations require re-authentication.',
          ),

          const SizedBox(height: 15),

          _securityInfoRow(
            Icons.verified_user_outlined,
            'Email Verification',
            'Verified email helps protect account recovery.',
          ),

          const SizedBox(height: 15),

          _securityInfoRow(
            Icons.security_outlined,
            'Sensitive Actions',
            'Critical device and account actions can require recent authentication.',
          ),
        ],
      ),
    );
  }

  Widget _securityInfoRow(
    IconData icon,
    String title,
    String description,
  ) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _field,
            borderRadius:
                BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: _accent,
            size: 20,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: _text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                description,
                style: TextStyle(
                  color: _muted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required bool visible,
    required VoidCallback onVisibilityChanged,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: !visible,
      validator: validator,
      style: TextStyle(
        color: _text,
        fontSize: 13,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: _muted,
          fontSize: 12,
        ),
        prefixIcon: Icon(
          Icons.lock_outline,
          color: _muted,
          size: 20,
        ),
        suffixIcon: IconButton(
          onPressed: onVisibilityChanged,
          icon: Icon(
            visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: _muted,
            size: 20,
          ),
        ),
        filled: true,
        fillColor: _field,
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
          borderSide: BorderSide(
            color: _border,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
          borderSide: BorderSide(
            color: _accent,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
          borderSide: BorderSide(
            color: _danger,
          ),
        ),
        focusedErrorBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
          borderSide: BorderSide(
            color: _danger,
          ),
        ),
      ),
    );
  }

  Widget _section({
    required String title,
    required Widget child,
  }) {
    return Padding(
      padding:
          const EdgeInsets.fromLTRB(
        22,
        24,
        22,
        0,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                const EdgeInsets.only(left: 4),
            child: Text(
              title,
              style: TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ),

          const SizedBox(height: 9),

          Container(
            decoration: BoxDecoration(
              color: _card,
              borderRadius:
                  BorderRadius.circular(19),
              border: Border.all(
                color: _border,
              ),
            ),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.fromLTRB(
        22,
        20,
        22,
        10,
      ),
      child: Row(
        children: [
          _backButton(context),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Security',
                  style: TextStyle(
                    color: _text,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Protect your CyberPulse account',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding:
                const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: _field,
              borderRadius:
                  BorderRadius.circular(14),
              border: Border.all(
                color: _border,
              ),
            ),
            child: Icon(
              Icons.security_outlined,
              color: _accent,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }

  Widget _backButton(BuildContext context) {
    return InkWell(
      onTap: () =>
          Navigator.pop(context),
      borderRadius:
          BorderRadius.circular(13),
      child: Container(
        width: 43,
        height: 43,
        decoration: BoxDecoration(
          color: _field,
          borderRadius:
              BorderRadius.circular(13),
          border: Border.all(
            color: _border,
          ),
        ),
        child: Icon(
          Icons.arrow_back_ios_new,
          color: _text,
          size: 17,
        ),
      ),
    );
  }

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
            blurRadius: size * .45,
            spreadRadius: size * .08,
          ),
        ],
      ),
    );
  }
}