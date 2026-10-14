import 'package:flutter/material.dart';
import 'package:chess_battle/core/auth/auth_service.dart';
import 'package:chess_battle/screens/home/authenticated_home_page.dart';

import '../../../../core/screen size/screen_size.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../register/register_page.dart';
import 'components/login_back_button.dart';
import 'components/login_button.dart';
import 'components/login_header.dart';
import 'components/login_loading_overlay.dart';
import 'components/login_register_link.dart';
import 'components/login_remember_row.dart';
import 'components/login_text_field.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  // ============================================================
  // Controllers
  // ============================================================

  final TextEditingController usernameController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  final FocusNode usernameFocusNode = FocusNode();

  final FocusNode passwordFocusNode = FocusNode();

  // ============================================================
  // State
  // ============================================================

  bool isPasswordVisible = false;

  bool rememberMe = false;

  bool isLoading = false;

  bool usernameFocused = false;

  bool passwordFocused = false;

  // ============================================================
  // Button Animation
  // ============================================================

  late AnimationController _buttonAnimationController;

  late Animation<double> _buttonScaleAnimation;

  // ============================================================
  // Init
  // ============================================================

  @override
  void initState() {
    super.initState();

    usernameFocusNode.addListener(_usernameFocusChanged);

    passwordFocusNode.addListener(_passwordFocusChanged);

    _buttonAnimationController = AnimationController(
      vsync: this,

      duration: const Duration(milliseconds: 180),

      lowerBound: 0,

      upperBound: 1,
    );

    _buttonScaleAnimation = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(
        parent: _buttonAnimationController,

        curve: Curves.easeOut,
      ),
    );
  }

  // ============================================================
  // Username Focus
  // ============================================================

  void _usernameFocusChanged() {
    if (!mounted) return;

    setState(() {
      usernameFocused = usernameFocusNode.hasFocus;
    });
  }

  // ============================================================
  // Password Focus
  // ============================================================

  void _passwordFocusChanged() {
    if (!mounted) return;

    setState(() {
      passwordFocused = passwordFocusNode.hasFocus;
    });
  }

  // ============================================================
  // Dispose
  // ============================================================

  @override
  void dispose() {
    usernameController.dispose();

    passwordController.dispose();

    usernameFocusNode.dispose();

    passwordFocusNode.dispose();

    _buttonAnimationController.dispose();

    super.dispose();
  }

  // ============================================================
  // Login
  // ============================================================

  Future<void> _login() async {
    if (isLoading) return;
    FocusScope.of(context).unfocus();

    final username = usernameController.text.trim();
    final password = passwordController.text;

    if (username.isEmpty) {
      _showMessage('من فضلك أدخل اسم المستخدم');
      usernameFocusNode.requestFocus();
      return;
    }
    if (password.isEmpty) {
      _showMessage('من فضلك أدخل كلمة السر');
      passwordFocusNode.requestFocus();
      return;
    }

    setState(() => isLoading = true);
    try {
      await AuthService.instance.signInWithUsername(
        username: username,
        password: password,
      );
      if (!mounted) return;
      setState(() => isLoading = false);
      _showMessage('تم تسجيل الدخول بنجاح');
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthenticatedHomePage()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      final message = e.toString().replaceFirst('AuthServiceException: ', '');
      _showMessage(message);
    }
  }

  // ============================================================
  // Message
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message,
          textAlign: TextAlign.right,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textPrimary,
          ),
        ),

        backgroundColor: AppColors.primaryDeep,

        behavior: SnackBarBehavior.floating,

        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,

      child: Scaffold(
        backgroundColor: AppColors.background,

        resizeToAvoidBottomInset: true,

        body: Stack(
          children: [
            // ==================================================
            // Main Page
            // ==================================================
            _buildContent(context),

            // ==================================================
            // Loading
            // ==================================================
            if (isLoading)
              LoginLoadingOverlay(key: const ValueKey('login_loading')),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Main Content
  // ============================================================

  Widget _buildContent(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),

            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),

              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: width(context) * 0.09,
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,

                  children: [
                    // ==================================================
                    // Top Space
                    // ==================================================
                    SizedBox(height: height(context) * 0.22),

                    // ==================================================
                    // Back
                    // ==================================================
                    LoginBackButton(
                      enabled: !isLoading,

                      onTap: () {
                        Navigator.pop(context);
                      },
                    ),

                    SizedBox(height: height(context) * 0.055),

                    // ==================================================
                    // Header
                    // ==================================================
                    LoginHeader(active: usernameFocused || passwordFocused),

                    SizedBox(height: height(context) * 0.035),

                    // ==================================================
                    // Username
                    // ==================================================
                    LoginTextField(
                      label: 'الاسم أو معرف المستخدم',

                      hint: 'مثال : MKA829F1',

                      controller: usernameController,

                      focusNode: usernameFocusNode,

                      type: LoginFieldType.username,

                      focused: usernameFocused,

                      enabled: !isLoading,

                      onChanged: (_) {
                        setState(() {});
                      },
                    ),

                    SizedBox(height: height(context) * 0.018),

                    // ==================================================
                    // Password
                    // ==================================================
                    LoginTextField(
                      label: 'كلمة السر',

                      hint: 'أدخل كلمة السر',

                      controller: passwordController,

                      focusNode: passwordFocusNode,

                      type: LoginFieldType.password,

                      focused: passwordFocused,

                      enabled: !isLoading,

                      obscureText: !isPasswordVisible,

                      onTogglePassword: () {
                        if (isLoading) {
                          return;
                        }

                        setState(() {
                          isPasswordVisible = !isPasswordVisible;
                        });
                      },

                      onSubmitted: (_) {
                        if (!isLoading) {
                          _login();
                        }
                      },

                      onChanged: (_) {
                        setState(() {});
                      },
                    ),

                    SizedBox(height: height(context) * 0.014),

                    // ==================================================
                    // Remember
                    // ==================================================
                    LoginRememberRow(
                      rememberMe: rememberMe,

                      enabled: !isLoading,

                      onRememberChanged: (value) {
                        setState(() {
                          rememberMe = value;
                        });
                      },

                      onForgotPassword: () {
                        _showMessage('سيتم فتح صفحة استعادة كلمة السر');
                      },
                    ),

                    SizedBox(height: height(context) * 0.022),

                    // ==================================================
                    // Login Button
                    // ==================================================
                    LoginButton(
                      isLoading: isLoading,

                      animation: _buttonScaleAnimation,

                      onTap: _login,

                      onTapDown: () {
                        if (!isLoading) {
                          _buttonAnimationController.forward();
                        }
                      },

                      onTapUp: () {
                        if (!isLoading) {
                          _buttonAnimationController.reverse();
                        }
                      },

                      onTapCancel: () {
                        if (!isLoading) {
                          _buttonAnimationController.reverse();
                        }
                      },
                    ),

                    SizedBox(height: height(context) * 0.022),

                    // ==================================================
                    // Register
                    // ==================================================
                    LoginRegisterLink(
                      enabled: !isLoading,

                      onTap: () {
                        Navigator.push(
                          context,

                          MaterialPageRoute(
                            builder: (_) => const RegisterPage(),
                          ),
                        );
                      },
                    ),

                    SizedBox(height: height(context) * 0.035),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
