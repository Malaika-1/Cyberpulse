import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  late User? _user;

  bool _editingName = false;
  bool _saving = false;

  late TextEditingController _nameController;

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

  Color get _danger => _isDark
      ? const Color(0xFFFF6B6B)
      : const Color(0xFFD32F2F);

  Color get _warning => _isDark
      ? const Color(0xFFFFB74D)
      : const Color(0xFFEF6C00);

  @override
  void initState() {
    super.initState();

    _user = _auth.currentUser;

    _nameController = TextEditingController(
      text: _user?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _showMessage(
        'Please enter your name.',
        isError: true,
      );
      return;
    }

    try {
      setState(() {
        _saving = true;
      });

      await _auth.currentUser?.updateDisplayName(name);
      await _auth.currentUser?.reload();

      final updatedUser = _auth.currentUser;

      if (!mounted) return;

      setState(() {
        _user = updatedUser;
        _editingName = false;
        _saving = false;
      });

      _showMessage('Profile updated successfully.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showMessage(
        'Unable to update your profile.',
        isError: true,
      );
    }
  }

  void _cancelEditing() {
    _nameController.text =
        _user?.displayName ?? '';

    setState(() {
      _editingName = false;
    });
  }

  String _providerName() {
    final providers =
        _user?.providerData ?? [];

    if (providers.any(
      (provider) =>
          provider.providerId == 'google.com',
    )) {
      return 'Google';
    }

    if (providers.any(
      (provider) =>
          provider.providerId == 'password',
    )) {
      return 'Email & Password';
    }

    return 'Firebase Account';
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
    final user = _user;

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
                    child: _profileCard(user),
                  ),
                ),

                SliverToBoxAdapter(
                  child: _section(
                    title: 'ACCOUNT INFORMATION',
                    child: Column(
                      children: [
                        _infoTile(
                          icon: Icons.email_outlined,
                          title: 'Email',
                          value:
                              user?.email ??
                              'Not available',
                        ),
                        _divider(),
                        _infoTile(
                          icon:
                              Icons.verified_user_outlined,
                          title: 'Email Status',
                          value:
                              user?.emailVerified == true
                                  ? 'Verified'
                                  : 'Not verified',
                          valueColor:
                              user?.emailVerified == true
                                  ? _accent
                                  : _warning,
                        ),
                        _divider(),
                        _infoTile(
                          icon: Icons.login_outlined,
                          title: 'Sign-in Method',
                          value: _providerName(),
                        ),
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: _section(
                    title: 'DISPLAY NAME',
                    child: Padding(
                      padding:
                          const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          TextField(
                            controller:
                                _nameController,
                            enabled:
                                _editingName &&
                                    !_saving,
                            style: TextStyle(
                              color: _text,
                              fontSize: 14,
                            ),
                            decoration:
                                _inputDecoration(
                              'Your name',
                              Icons.person_outline,
                            ),
                          ),

                          const SizedBox(height: 12),

                          if (!_editingName)
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child:
                                  OutlinedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _editingName = true;
                                  });
                                },
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Edit Name',
                                  style: TextStyle(
                                    fontWeight:
                                        FontWeight.w700,
                                  ),
                                ),
                                style:
                                    OutlinedButton.styleFrom(
                                  foregroundColor:
                                      _accent,
                                  side: BorderSide(
                                    color: _accent
                                        .withValues(
                                      alpha: .30,
                                    ),
                                  ),
                                  shape:
                                      RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      14,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 48,
                                    child:
                                        OutlinedButton(
                                      onPressed: _saving
                                          ? null
                                          : _cancelEditing,
                                      style:
                                          OutlinedButton
                                              .styleFrom(
                                        foregroundColor:
                                            _muted,
                                        side:
                                            BorderSide(
                                          color: _border,
                                        ),
                                        shape:
                                            RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius
                                                  .circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                      child:
                                          const Text(
                                        'Cancel',
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: SizedBox(
                                    height: 48,
                                    child:
                                        ElevatedButton(
                                      onPressed: _saving
                                          ? null
                                          : _saveName,
                                      style:
                                          ElevatedButton
                                              .styleFrom(
                                        backgroundColor:
                                            _accent,
                                        foregroundColor:
                                            _isDark
                                                ? Colors
                                                    .black
                                                : Colors
                                                    .white,
                                        disabledBackgroundColor:
                                            _accent
                                                .withValues(
                                              alpha: .45,
                                            ),
                                        elevation: 0,
                                        shape:
                                            RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius
                                                  .circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                      child: _saving
                                          ? SizedBox(
                                              width: 19,
                                              height: 19,
                                              child:
                                                  CircularProgressIndicator(
                                                strokeWidth:
                                                    2,
                                                color:
                                                    _isDark
                                                        ? Colors
                                                            .black
                                                        : Colors
                                                            .white,
                                              ),
                                            )
                                          : const Text(
                                              'Save',
                                              style:
                                                  TextStyle(
                                                fontWeight:
                                                    FontWeight
                                                        .w800,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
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
                    child: _accountIdCard(user),
                  ),
                ),
              ],
            ),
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
                  'Profile',
                  style: TextStyle(
                    color: _text,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage your CyberPulse account',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileCard(User? user) {
    final name =
        user?.displayName?.trim().isNotEmpty == true
            ? user!.displayName!
            : 'CyberPulse User';

    final initial = name.isNotEmpty
        ? name[0].toUpperCase()
        : 'C';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius:
            BorderRadius.circular(22),
        border: Border.all(
          color: _border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  _accent,
                  _secondary,
                ],
              ),
              boxShadow: _isDark
                  ? [
                      BoxShadow(
                        color: _accent
                            .withValues(alpha: .12),
                        blurRadius: 20,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                initial,
                style: TextStyle(
                  color: _isDark
                      ? Colors.black
                      : Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _text,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  user?.email ??
                      'No email available',
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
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

  Widget _infoTile({
    required IconData icon,
    required String title,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 14,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _field,
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: _accent,
              size: 20,
            ),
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
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style: TextStyle(
                    color:
                        valueColor ?? _text,
                    fontSize: 13,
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

  Widget _accountIdCard(User? user) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _field,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color: _border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.fingerprint,
            color: _muted,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Account ID: ${user?.uid ?? 'Unavailable'}',
              maxLines: 1,
              overflow:
                  TextOverflow.ellipsis,
              style: TextStyle(
                color: _muted,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(
    String hint,
    IconData icon,
  ) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: _muted,
        fontSize: 13,
      ),
      prefixIcon: Icon(
        icon,
        color: _muted,
        size: 20,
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
    );
  }

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 70,
      endIndent: 15,
      color: _dividerColor,
    );
  }

  Widget _backButton(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.pop(context),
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