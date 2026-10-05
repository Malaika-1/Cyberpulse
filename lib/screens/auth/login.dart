import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();

  final GlobalKey<FormState> _formKey =
      GlobalKey<FormState>();

  final TextEditingController _emailController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  // ------------------------------------------------------------
  // COLORS
  // ------------------------------------------------------------

  static const Color bg = Color(0xFF070B14);
  static const Color card = Color(0xFF101827);
  static const Color field = Color(0xFF151E31);

  static const Color cyan = Color(0xFF00FFD1);
  static const Color blue = Color(0xFF0057FF);

  static const Color white = Colors.white;
  static const Color muted = Color(0xFF8A9BB5);

  // ------------------------------------------------------------
  // DISPOSE
  // ------------------------------------------------------------

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  // ------------------------------------------------------------
  // LOGIN
  // ------------------------------------------------------------

  Future<void> _login() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final error = await _authService.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    if (error != null) {
      if (error ==
          'Please verify your email before signing in.') {
        _showMessage(
          'Please verify your email before signing in.',
          isError: true,
        );

        await Future.delayed(
          const Duration(milliseconds: 700),
        );

        if (!mounted) return;

        Navigator.pushReplacementNamed(
          context,
          '/email-verification',
        );

        return;
      }

      _showMessage(
        error,
        isError: true,
      );

      return;
    }

    Navigator.pushNamedAndRemoveUntil(
      context,
      '/dashboard',
      (route) => false,
    );
  }

  // ------------------------------------------------------------
  // GOOGLE LOGIN
  // ------------------------------------------------------------

  Future<void> _googleLogin() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    final error =
        await _authService.signInWithGoogle();

    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    if (error != null) {
      if (error == 'PROFILE_SETUP_REQUIRED') {
        _showMessage(
          'Please complete your CyberPulse profile first.',
          isError: true,
        );

        return;
      }

      _showMessage(
        error,
        isError: true,
      );

      return;
    }

    Navigator.pushNamedAndRemoveUntil(
      context,
      '/dashboard',
      (route) => false,
    );
  }

  // ------------------------------------------------------------
  // FORGOT PASSWORD
  // ------------------------------------------------------------

  Future<void> _forgotPassword() async {
    FocusScope.of(context).unfocus();

    final email =
        _emailController.text.trim();

    if (email.isEmpty) {
      _showMessage(
        'Please enter your email address first.',
        isError: true,
      );

      return;
    }

    final emailError =
        _validateEmail(email);

    if (emailError != null) {
      _showMessage(
        emailError,
        isError: true,
      );

      return;
    }

    setState(() {
      _isLoading = true;
    });

    final error =
        await _authService.resetPassword(email);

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
      'Password reset email sent. Please check your inbox.',
      isError: false,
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
                color:
                    isError ? Colors.redAccent : cyan,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: white,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: card,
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
      return 'Please enter your password.';
    }

    return null;
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          _buildBackgroundGlow(),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics:
                    const BouncingScrollPhysics(),

                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 24,
                ),

                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(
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

                        const SizedBox(height: 26),

                        _buildCyberPulseIntro(),

                        const SizedBox(height: 22),

                        _buildLoginCard(),

                        const SizedBox(height: 22),

                        _buildSignupButton(),

                        const SizedBox(height: 8),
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
  // SAME STYLE AS SIGNUP
  // ------------------------------------------------------------

  Widget _buildBackgroundGlow() {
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
                  color: blue.withValues(alpha: 0.13),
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
                  color: cyan.withValues(alpha: 0.08),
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
        
        Row(
          children: [
            Container(
              width: 9,
              height: 9,

              decoration: BoxDecoration(
                color: cyan,
                shape: BoxShape.circle,

                boxShadow: [
                  BoxShadow(
                    color:
                        cyan.withValues(alpha: 0.7),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),

            const SizedBox(width: 9),

            const Text(
              'CYBERPULSE',
              style: TextStyle(
                color: white,
                fontSize: 28,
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
        const Text(
          'Welcome Back',
          style: TextStyle(
            color: white,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),

        const SizedBox(height: 8),

        const Text(
          'Smart Signal Intelligence',
          style: TextStyle(
            color: cyan,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          'Sign in to continue to your CyberPulse workspace.',
          style: TextStyle(
            color: muted.withValues(alpha: 0.9),
            fontSize: 13,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // CYBERPULSE INTRO
  // ------------------------------------------------------------

  Widget _buildCyberPulseIntro() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),

      decoration: BoxDecoration(
        color: card.withValues(alpha: 0.72),

        borderRadius:
            BorderRadius.circular(18),

        border: Border.all(
          color:
              Colors.white.withValues(alpha: 0.06),
        ),
      ),

      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,

            decoration: BoxDecoration(
              gradient:
                  const LinearGradient(
                colors: [
                  cyan,
                  blue,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),

              borderRadius:
                  BorderRadius.circular(13),

              boxShadow: [
                BoxShadow(
                  color:
                      cyan.withValues(alpha: 0.18),
                  blurRadius: 18,
                ),
              ],
            ),

            child: const Icon(
              Icons.bolt_rounded,
              color: white,
              size: 22,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                const Text(
                  'Your signals. Your devices. Your control.',
                  style: TextStyle(
                    color: white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'A unified platform to monitor, learn, '
                  'and interact with authorized devices.',
                  style: TextStyle(
                    color:
                        muted.withValues(alpha: 0.8),
                    fontSize: 10.5,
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

  // ------------------------------------------------------------
  // LOGIN CARD
  // ------------------------------------------------------------

  Widget _buildLoginCard() {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: card.withValues(alpha: 0.96),

        borderRadius:
            BorderRadius.circular(24),

        border: Border.all(
          color:
              Colors.white.withValues(alpha: 0.07),
        ),

        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(alpha: 0.25),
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
            icon: Icons.lock_person_outlined,
            title: 'Account Login',
          ),

          const SizedBox(height: 18),

          _buildTextField(
            controller: _emailController,
            label: 'Email Address',
            hint: 'you@example.com',
            icon: Icons.email_outlined,
            textInputType:
                TextInputType.emailAddress,
            validator: _validateEmail,
          ),

          const SizedBox(height: 15),

          _buildPasswordField(),

          const SizedBox(height: 5),

          Align(
            alignment:
                Alignment.centerRight,

            child: TextButton(
              onPressed: _isLoading
                  ? null
                  : _forgotPassword,

              style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 2,
                  vertical: 5,
                ),
              ),

              child: const Text(
                'Forgot Password?',
                style: TextStyle(
                  color: cyan,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          _buildLoginButton(),

          const SizedBox(height: 20),

          _buildOrDivider(),

          const SizedBox(height: 18),

          _buildGoogleButton(),

          const SizedBox(height: 20),

          _buildSecurityNote(),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // SECTION TITLE
  // SAME STYLE AS SIGNUP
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
            color:
                cyan.withValues(alpha: 0.08),

            borderRadius:
                BorderRadius.circular(10),

            border: Border.all(
              color:
                  cyan.withValues(alpha: 0.15),
            ),
          ),

          child: Icon(
            icon,
            color: cyan,
            size: 18,
          ),
        ),

        const SizedBox(width: 11),

        Text(
          title,
          style: const TextStyle(
            color: white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // TEXT FIELD
  // SAME AS SIGNUP
  // ------------------------------------------------------------

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required TextInputType textInputType,
    required String? Function(String?)
        validator,
  }) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Text(
          label,
          style: const TextStyle(
            color: white,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,

          keyboardType: textInputType,

          enabled: !_isLoading,

          style: const TextStyle(
            color: white,
            fontSize: 14,
          ),

          validator: validator,

          cursorColor: cyan,

          autovalidateMode:
              AutovalidateMode
                  .onUserInteraction,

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

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        const Text(
          'Password',
          style: TextStyle(
            color: white,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller:
              _passwordController,

          obscureText:
              _obscurePassword,

          enabled: !_isLoading,

          style: const TextStyle(
            color: white,
            fontSize: 14,
          ),

          validator:
              _validatePassword,

          cursorColor: cyan,

          autovalidateMode:
              AutovalidateMode
                  .onUserInteraction,

          onFieldSubmitted:
              (_) => _login(),

          decoration:
              _inputDecoration(
            hint: 'Enter your password',
            icon:
                Icons.lock_outline_rounded,

            suffixIcon: IconButton(
              onPressed: _isLoading
                  ? null
                  : () {
                      setState(() {
                        _obscurePassword =
                            !_obscurePassword;
                      });
                    },

              icon: Icon(
                _obscurePassword
                    ? Icons
                        .visibility_off_outlined
                    : Icons
                        .visibility_outlined,

                color: muted,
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
  // EXACT SAME STYLE AS SIGNUP
  // ------------------------------------------------------------

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,

      hintStyle: TextStyle(
        color:
            muted.withValues(alpha: 0.55),
        fontSize: 13,
      ),

      prefixIcon: Icon(
        icon,
        color: muted,
        size: 20,
      ),

      suffixIcon: suffixIcon,

      filled: true,

      fillColor: field,

      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),

      border: OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(14),

        borderSide: BorderSide(
          color:
              Colors.white.withValues(alpha: 0.06),
        ),
      ),

      enabledBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(14),

        borderSide: BorderSide(
          color:
              Colors.white.withValues(alpha: 0.06),
        ),
      ),

      focusedBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(14),

        borderSide:
            const BorderSide(
          color: cyan,
          width: 1.2,
        ),
      ),

      errorBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(14),

        borderSide:
            const BorderSide(
          color: Colors.redAccent,
        ),
      ),

      focusedErrorBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(14),

        borderSide:
            const BorderSide(
          color: Colors.redAccent,
        ),
      ),

      errorStyle:
          const TextStyle(
        fontSize: 11,
        color: Colors.redAccent,
      ),
    );
  }

  // ------------------------------------------------------------
  // LOGIN BUTTON
  // NO ARROW
  // ------------------------------------------------------------

  Widget _buildLoginButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,

      child: ElevatedButton(
        onPressed:
            _isLoading ? null : _login,

        style:
            ElevatedButton.styleFrom(
          backgroundColor: cyan,

          disabledBackgroundColor:
              cyan.withValues(alpha: 0.35),

          foregroundColor: bg,

          elevation: 0,

          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(15),
          ),
        ),

        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,

                child:
                    CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: bg,
                ),
              )
            : const Text(
                'Login',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      FontWeight.w800,
                ),
              ),
      ),
    );
  }

  // ------------------------------------------------------------
  // OR DIVIDER
  // ------------------------------------------------------------

  Widget _buildOrDivider() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            color:
                Colors.white.withValues(alpha: 0.07),
          ),
        ),

        const Padding(
          padding:
              EdgeInsets.symmetric(
            horizontal: 12,
          ),

          child: Text(
            'OR',
            style: TextStyle(
              color: muted,
              fontSize: 11,
              fontWeight:
                  FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ),

        Expanded(
          child: Container(
            height: 1,
            color:
                Colors.white.withValues(alpha: 0.07),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // GOOGLE BUTTON
  // ------------------------------------------------------------

  Widget _buildGoogleButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,

      child: OutlinedButton(
        onPressed:
            _isLoading
                ? null
                : _googleLogin,

        style:
            OutlinedButton.styleFrom(
          backgroundColor:
              field.withValues(alpha: 0.75),

          foregroundColor: white,

          elevation: 0,

          side: BorderSide(
            color:
                Colors.white.withValues(alpha: 0.07),
          ),

          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(15),
          ),
        ),

        child: Row(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [
            Container(
              width: 27,
              height: 27,

              decoration: BoxDecoration(
                color: white,
                borderRadius:
                    BorderRadius.circular(7),
              ),

              alignment:
                  Alignment.center,

              child: const Text(
                'G',
                style: TextStyle(
                  color:
                      Color(0xFF4285F4),
                  fontSize: 17,
                  fontWeight:
                      FontWeight.w800,
                ),
              ),
            ),

            const SizedBox(width: 10),

            const Text(
              'Continue with Google',
              style: TextStyle(
                color: white,
                fontSize: 13.5,
                fontWeight:
                    FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // SECURITY NOTE
  // ------------------------------------------------------------

  Widget _buildSecurityNote() {
    return Container(
      width: double.infinity,

      padding:
          const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 11,
      ),

      decoration: BoxDecoration(
        color:
            cyan.withValues(alpha: 0.035),

        borderRadius:
            BorderRadius.circular(12),

        border: Border.all(
          color:
              cyan.withValues(alpha: 0.08),
        ),
      ),

      child: Row(
        children: [
          const Icon(
            Icons.verified_user_outlined,
            color: cyan,
            size: 17,
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Text(
              'Secure access for authorized '
              'CyberPulse use.',
              style: TextStyle(
                color:
                    muted.withValues(alpha: 0.85),
                fontSize: 10.5,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // CREATE ACCOUNT
  // ------------------------------------------------------------

  Widget _buildSignupButton() {
    return Center(
      child: TextButton(
        onPressed: _isLoading
            ? null
            : () {
                Navigator.pushReplacementNamed(
                  context,
                  '/signup',
                );
              },

        child: RichText(
          text: TextSpan(
            style: TextStyle(
              color:
                  muted.withValues(alpha: 0.9),
              fontSize: 13,
            ),

            children: const [
              TextSpan(
                text:
                    "Don't have an account? ",
              ),

              TextSpan(
                text: 'Create Account',
                style: TextStyle(
                  color: cyan,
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

