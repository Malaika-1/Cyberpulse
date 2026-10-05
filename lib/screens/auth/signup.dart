import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final AuthService _authService = AuthService();

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController =
      TextEditingController();

  final TextEditingController _emailController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final TextEditingController _institutionController =
      TextEditingController();

  final TextEditingController _researchPurposeController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _termsAccepted = false;
  bool _isLoading = false;

  String _selectedRole = 'common_user';

  // ------------------------------------------------------------
  // THEME COLORS
  // ------------------------------------------------------------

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
      _colors.onSurface.withValues(alpha: 0.62);

  Color get _border =>
      _colors.onSurface.withValues(
        alpha: _isDark ? 0.055 : 0.10,
      );

  Color get _danger =>
      _isDark
          ? const Color(0xFFFF6B6B)
          : const Color(0xFFD32F2F);

  // ------------------------------------------------------------
  // DISPOSE
  // ------------------------------------------------------------

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _institutionController.dispose();
    _researchPurposeController.dispose();

    super.dispose();
  }

  // ------------------------------------------------------------
  // SIGNUP
  // ------------------------------------------------------------

  Future<void> _signUp() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_termsAccepted) {
      _showMessage(
        'Please accept the authorized-use agreement.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final error = await _authService.signUp(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      role: _selectedRole,
      institution: _institutionController.text.trim(),
      researchPurpose:
          _researchPurposeController.text.trim(),
      termsAccepted: _termsAccepted,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    if (error != null) {
      _showMessage(
        error,
        isError: true,
      );
      return;
    }

    _showMessage(
      'Account created successfully. Please verify your email.',
      isError: false,
    );

    await Future.delayed(
      const Duration(milliseconds: 700),
    );

    if (!mounted) return;

    Navigator.pushReplacementNamed(
      context,
      '/email-verification',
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
                color: isError ? _danger : _accent,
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
  // VALIDATORS
  // ------------------------------------------------------------

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty) {
      return 'Please enter your full name.';
    }

    if (name.length < 3) {
      return 'Name must be at least 3 characters.';
    }

    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Please enter your email.';
    }

    final emailRegex = RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    );

    if (!emailRegex.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';

    if (password.isEmpty) {
      return 'Please enter a password.';
    }

    if (password.length < 8) {
      return 'Password must be at least 8 characters.';
    }

    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return 'Include at least one uppercase letter.';
    }

    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return 'Include at least one lowercase letter.';
    }

    if (!RegExp(r'\d').hasMatch(password)) {
      return 'Include at least one number.';
    }

    if (!RegExp(r'[@$!%*?&]').hasMatch(password)) {
      return 'Include at least one special character.';
    }

    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }

    if (value != _passwordController.text) {
      return 'Passwords do not match.';
    }

    return null;
  }

  String? _validateInstitution(String? value) {
    if (_selectedRole != 'student_researcher') {
      return null;
    }

    if (value == null || value.trim().isEmpty) {
      return 'Please enter your institution.';
    }

    return null;
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          _buildBackgroundGlow(),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 520,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        _buildTopBar(),

                        const SizedBox(height: 30),

                        _buildHeader(),

                        const SizedBox(height: 28),

                        _buildSignupCard(),

                        const SizedBox(height: 24),

                        _buildLoginButton(),

                        const SizedBox(height: 12),
                      ],
                    ),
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
          top: -140,
          right: -100,
          child: Container(
            width: 300,
            height: 300,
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
          bottom: -160,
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
  // TOP BAR
  // ------------------------------------------------------------

  Widget _buildTopBar() {
    return Row(
      children: [
        GestureDetector(
          onTap: _isLoading
              ? null
              : () => Navigator.pop(context),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: _border,
              ),
            ),
            child: Icon(
              Icons.arrow_back_rounded,
              color: _text,
              size: 20,
            ),
          ),
        ),

        const Spacer(),

        Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: _accent,
                shape: BoxShape.circle,
                boxShadow: _isDark
                    ? [
                        BoxShadow(
                          color: _accent.withValues(alpha: 0.7),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
            ),

            const SizedBox(width: 9),

            Text(
              'CYBERPULSE',
              style: TextStyle(
                color: _text,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.2,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // HEADER
  // ------------------------------------------------------------

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          'Create Your Account',
          style: TextStyle(
            color: _text,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          'Set up your CyberPulse profile to get started.',
          style: TextStyle(
            color: _muted.withValues(alpha: 0.9),
            fontSize: 14,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // SIGNUP CARD
  // ------------------------------------------------------------

  Widget _buildSignupCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: _isDark ? 0.25 : 0.08,
            ),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            icon: Icons.person_outline_rounded,
            title: 'Account Information',
          ),

          const SizedBox(height: 18),

          _buildTextField(
            controller: _nameController,
            label: 'Full Name',
            hint: 'Enter your full name',
            icon: Icons.badge_outlined,
            textInputType: TextInputType.name,
            validator: _validateName,
          ),

          const SizedBox(height: 15),

          _buildTextField(
            controller: _emailController,
            label: 'Email Address',
            hint: 'you@example.com',
            icon: Icons.email_outlined,
            textInputType: TextInputType.emailAddress,
            validator: _validateEmail,
          ),

          const SizedBox(height: 15),

          _buildPasswordField(
            controller: _passwordController,
            label: 'Password',
            hint: 'Create a strong password',
            obscure: _obscurePassword,
            onToggle: () {
              setState(() {
                _obscurePassword =
                    !_obscurePassword;
              });
            },
            validator: _validatePassword,
          ),

          const SizedBox(height: 15),

          _buildPasswordField(
            controller: _confirmPasswordController,
            label: 'Confirm Password',
            hint: 'Re-enter your password',
            obscure: _obscureConfirmPassword,
            onToggle: () {
              setState(() {
                _obscureConfirmPassword =
                    !_obscureConfirmPassword;
              });
            },
            validator: _validateConfirmPassword,
          ),

          const SizedBox(height: 28),

          _sectionTitle(
            icon: Icons.account_circle_outlined,
            title: 'How will you use CyberPulse?',
          ),

          const SizedBox(height: 14),

          _buildRoleCard(
            role: 'common_user',
            icon: Icons.devices_other_rounded,
            title: 'Everyday Utility User',
            description:
                'For personal devices, monitoring, authorized controls, and everyday utility.',
          ),

          const SizedBox(height: 12),

          _buildRoleCard(
            role: 'student_researcher',
            icon: Icons.school_outlined,
            title: 'Student / Researcher',
            description:
                'For learning, experiments, protocol education, and cybersecurity research.',
          ),

          if (_selectedRole == 'student_researcher') ...[
            const SizedBox(height: 20),

            _buildInfoBanner(),

            const SizedBox(height: 18),

            _buildTextField(
              controller: _institutionController,
              label: 'Institution / University',
              hint: 'e.g. COMSATS University Islamabad',
              icon: Icons.account_balance_outlined,
              textInputType: TextInputType.text,
              validator: _validateInstitution,
            ),

            const SizedBox(height: 15),

            _buildTextField(
              controller: _researchPurposeController,
              label: 'Research / Learning Purpose',
              hint:
                  'Briefly describe your area of interest',
              icon: Icons.science_outlined,
              textInputType: TextInputType.multiline,
              maxLines: 3,
              validator: (_) => null,
            ),
          ],

          const SizedBox(height: 26),

          _buildAgreement(),

          const SizedBox(height: 22),

          _buildCreateButton(),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // SECTION TITLE
  // ------------------------------------------------------------

  Widget _sectionTitle({
    required IconData icon,
    required String title,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: _accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _accent.withValues(alpha: 0.15),
            ),
          ),
          child: Icon(
            icon,
            color: _accent,
            size: 18,
          ),
        ),

        const SizedBox(width: 11),

        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: _text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // TEXT FIELD
  // ------------------------------------------------------------

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required TextInputType textInputType,
    required String? Function(String?) validator,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _text,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,
          keyboardType: textInputType,
          maxLines: maxLines,
          style: TextStyle(
            color: _text,
            fontSize: 14,
          ),
          validator: validator,
          cursorColor: _accent,
          autovalidateMode:
              AutovalidateMode.onUserInteraction,
          decoration: _inputDecoration(
            hint: hint,
            icon: icon,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // PASSWORD FIELD
  // ------------------------------------------------------------

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
    required String? Function(String?) validator,
  }) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _text,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,
          obscureText: obscure,
          style: TextStyle(
            color: _text,
            fontSize: 14,
          ),
          validator: validator,
          cursorColor: _accent,
          autovalidateMode:
              AutovalidateMode.onUserInteraction,
          decoration: _inputDecoration(
            hint: hint,
            icon: Icons.lock_outline_rounded,
            suffixIcon: IconButton(
              onPressed: onToggle,
              icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: _muted,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // INPUT DECORATION
  // ------------------------------------------------------------

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: _border,
      ),
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: _muted.withValues(alpha: 0.55),
        fontSize: 13,
      ),
      prefixIcon: Icon(
        icon,
        color: _muted,
        size: 20,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _field,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: _accent,
          width: 1.2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: _danger,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: _danger,
        ),
      ),
      errorStyle: TextStyle(
        fontSize: 11,
        color: _danger,
      ),
    );
  }

  // ------------------------------------------------------------
  // ROLE CARD
  // ------------------------------------------------------------

  Widget _buildRoleCard({
    required String role,
    required IconData icon,
    required String title,
    required String description,
  }) {
    final bool selected =
        _selectedRole == role;

    return GestureDetector(
      onTap: _isLoading
          ? null
          : () {
              setState(() {
                _selectedRole = role;
              });
            },
      child: AnimatedContainer(
        duration:
            const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? _accent.withValues(alpha: 0.07)
              : _field,
          borderRadius:
              BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? _accent.withValues(alpha: 0.7)
                : _border,
            width: selected ? 1.2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration:
                  const Duration(milliseconds: 220),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected
                    ? _accent.withValues(alpha: 0.12)
                    : _colors.onSurface
                        .withValues(alpha: 0.04),
                borderRadius:
                    BorderRadius.circular(13),
              ),
              child: Icon(
                icon,
                color:
                    selected ? _accent : _muted,
                size: 22,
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
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: _text,
                            fontSize: 14,
                            fontWeight:
                                FontWeight.w700,
                          ),
                        ),
                      ),

                      Container(
                        width: 20,
                        height: 20,
                        decoration:
                            BoxDecoration(
                          shape:
                              BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? _accent
                                : _muted.withValues(
                                    alpha: 0.4,
                                  ),
                            width: 1.5,
                          ),
                        ),
                        child: selected
                            ? Center(
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration:
                                      BoxDecoration(
                                    shape:
                                        BoxShape.circle,
                                    color: _accent,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  Text(
                    description,
                    style: TextStyle(
                      color: _muted
                          .withValues(alpha: 0.85),
                      fontSize: 11.5,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // INFO BANNER
  // ------------------------------------------------------------

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _secondary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: _secondary.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: _accent,
            size: 19,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              'Student / Researcher accounts include '
              'educational content, guided experiments, '
              'and detailed protocol information.',
              style: TextStyle(
                color: _muted.withValues(alpha: 0.95),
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
  // AGREEMENT
  // ------------------------------------------------------------

  Widget _buildAgreement() {
    return GestureDetector(
      onTap: _isLoading
          ? null
          : () {
              setState(() {
                _termsAccepted =
                    !_termsAccepted;
              });
            },
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration:
                const Duration(milliseconds: 180),
            width: 22,
            height: 22,
            margin:
                const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: _termsAccepted
                  ? _accent
                  : Colors.transparent,
              borderRadius:
                  BorderRadius.circular(6),
              border: Border.all(
                color: _termsAccepted
                    ? _accent
                    : _muted.withValues(alpha: 0.45),
                width: 1.3,
              ),
            ),
            child: _termsAccepted
                ? Icon(
                    Icons.check_rounded,
                    color: _isDark
                        ? Colors.black
                        : Colors.white,
                    size: 16,
                  )
                : null,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  color: _muted.withValues(alpha: 0.9),
                  fontSize: 11.5,
                  height: 1.5,
                ),
                children: [
                  const TextSpan(
                    text:
                        'I agree to use CyberPulse only for ',
                  ),
                  TextSpan(
                    text:
                        'authorized educational, '
                        'research, and personal-device purposes.',
                    style: TextStyle(
                      color: _text,
                      fontWeight:
                          FontWeight.w600,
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
  // CREATE BUTTON
  // ------------------------------------------------------------

  Widget _buildCreateButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed:
            _isLoading ? null : _signUp,
        style: ElevatedButton.styleFrom(
          backgroundColor: _accent,
          disabledBackgroundColor:
              _accent.withValues(alpha: 0.35),
          foregroundColor:
              _isDark ? Colors.black : Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(15),
          ),
        ),
        child: _isLoading
            ? SizedBox(
                width: 22,
                height: 22,
                child:
                    CircularProgressIndicator(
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
                  const Text(
                    'Create Account',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 19,
                  ),
                ],
              ),
      ),
    );
  }

  // ------------------------------------------------------------
  // LOGIN
  // ------------------------------------------------------------

  Widget _buildLoginButton() {
    return Center(
      child: TextButton(
        onPressed: _isLoading
            ? null
            : () {
                Navigator.pop(context);
              },
        child: RichText(
          text: TextSpan(
            style: TextStyle(
              color: _muted.withValues(alpha: 0.9),
              fontSize: 13,
            ),
            children: [
              const TextSpan(
                text: 'Already have an account? ',
              ),
              TextSpan(
                text: 'Login',
                style: TextStyle(
                  color: _accent,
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
}