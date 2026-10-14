import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';
import 'package:chess_battle/core/screen size/screen_size.dart';
import 'package:chess_battle/core/theme/app_shapes.dart';
import 'package:chess_battle/screens/home/authenticated_home_page.dart';
import '../login_screen/components/login_loading_overlay.dart';

import 'components/register_header.dart';
import 'components/register_progress.dart';
import 'components/register_text_field.dart';
import 'components/profile_image_picker.dart';
import 'components/rating_field.dart';
import 'components/register_button.dart';
import 'components/registration_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
  });

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final GlobalKey<FormState> _formKey =
  GlobalKey<FormState>();

  // ============================================================
  // Controllers
  // ============================================================

  final TextEditingController _usernameController =
  TextEditingController();

  final TextEditingController _passwordController =
  TextEditingController();

  final TextEditingController _confirmPasswordController =
  TextEditingController();

  final TextEditingController _displayNameController =
  TextEditingController();

  final TextEditingController _blitzController =
  TextEditingController();

  final TextEditingController _bulletController =
      TextEditingController();

  final TextEditingController _rapidController =
      TextEditingController();

  final TextEditingController _classicController =
  TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  // ============================================================
  // State
  // ============================================================

  int _step = 1;

  File? _profileImage;

  bool _loading = false;

  // ============================================================
  // Dispose
  // ============================================================

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _displayNameController.dispose();
    _blitzController.dispose();
    _bulletController.dispose();
    _rapidController.dispose();
    _classicController.dispose();

    super.dispose();
  }

  // ============================================================
  // Username validation
  // ============================================================

  bool _isValidUsername(String username) {
    final regex = RegExp(
      r'^[A-Za-z0-9]{6,20}$',
    );

    return regex.hasMatch(
      username.trim(),
    );
  }

  // ============================================================
  // Password validation
  // ============================================================

  bool _isStrongPassword(String password) {
    if (password.length < 12) {
      return false;
    }

    final hasUpper = RegExp(
      r'[A-Z]',
    ).hasMatch(password);

    final hasLower = RegExp(
      r'[a-z]',
    ).hasMatch(password);

    final hasNumber = RegExp(
      r'[0-9]',
    ).hasMatch(password);

    final hasSpecial = RegExp(
      r'[^A-Za-z0-9]',
    ).hasMatch(password);

    return hasUpper &&
        hasLower &&
        hasNumber &&
        hasSpecial;
  }

  // ============================================================
  // Step 1 → Step 2
  // ============================================================

  void _goToStepTwo() {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_isStrongPassword(
      _passwordController.text,
    )) {
      _showError(
        'كلمة المرور يجب أن تحتوي على 12 حرفًا على الأقل، وحرف كبير وصغير ورقم ورمز خاص.',
      );

      return;
    }

    if (_passwordController.text !=
        _confirmPasswordController.text) {
      _showError(
        'كلمتا المرور غير متطابقتين.',
      );

      return;
    }

    setState(() {
      _step = 2;
    });
  }

  // ============================================================
  // Pick Profile Image
  // ============================================================

  Future<void> _pickProfileImage() async {
    if (_loading) {
      return;
    }

    try {
      final XFile? picked =
      await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (picked == null) {
        return;
      }

      final file = File(
        picked.path,
      );

      final size = await file.length();

      // Maximum 5 MB
      if (size > 5 * 1024 * 1024) {
        _showError(
          'حجم الصورة يجب ألا يتجاوز 5 ميجابايت.',
        );

        return;
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _profileImage = file;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      _showError(
        'تعذر اختيار الصورة.',
      );
    }
  }

  // ============================================================
  // Create Account
  // ============================================================

  Future<void> _createAccount() async {
    if (_loading) {
      return;
    }

    FocusScope.of(context).unfocus();

    // ----------------------------------------------------------
    // Profile image
    // ----------------------------------------------------------

    if (_profileImage == null) {
      _showError(
        'الصورة الشخصية مطلوبة لإكمال إنشاء الحساب.',
      );

      return;
    }

    // ----------------------------------------------------------
    // Validate form
    // ----------------------------------------------------------

    if (!_formKey.currentState!.validate()) {
      return;
    }

    // ----------------------------------------------------------
    // Display name
    // ----------------------------------------------------------

    final displayName =
    _displayNameController.text.trim();

    if (displayName.isEmpty) {
      _showError(
        'اكتب اسم اللاعب.',
      );

      return;
    }

    // ----------------------------------------------------------
    // Ratings
    // ----------------------------------------------------------

    final blitz = int.tryParse(
      _blitzController.text.trim(),
    );

    final bullet = int.tryParse(_bulletController.text.trim());
    final rapid = int.tryParse(_rapidController.text.trim());
    final classic = int.tryParse(_classicController.text.trim());

    if (blitz == null || bullet == null || rapid == null || classic == null) {
      _showError(
        'أدخل تقييمات صحيحة.',
      );

      return;
    }

    // ----------------------------------------------------------
    // Start Loading
    // ----------------------------------------------------------

    setState(() {
      _loading = true;
    });

    try {
      await RegistrationService.instance.registerUser(
        username:
        _usernameController.text.trim(),
        password:
        _passwordController.text,
        displayName:
        displayName,
        blitzRating: blitz,
        bulletRating: bullet,
        rapidRating: rapid,
        classicRating: classic,
        profileImage:
        _profileImage!,
      );

      if (!mounted) {
        return;
      }

      _showSuccess('تم إنشاء الحساب بنجاح 🎉');
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthenticatedHomePage()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      String message = e.toString();

      if (message.startsWith('Exception:')) {
        message = message.replaceFirst(
          'Exception:',
          '',
        ).trim();
      }

      _showError(
        message,
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  // ============================================================
  // Error
  // ============================================================

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
          AppColors.danger,
          behavior:
          SnackBarBehavior.floating,
          content: Text(
            message,
            textAlign: TextAlign.right,
            style: AppTextStyles.bodyMedium.copyWith(
              color: Colors.white,
            ),
          ),
        ),
      );
  }

  // ============================================================
  // Success
  // ============================================================

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
          AppColors.success,
          behavior:
          SnackBarBehavior.floating,
          content: Text(
            message,
            textAlign: TextAlign.right,
            style: AppTextStyles.bodyMedium.copyWith(
              color: Colors.black,
            ),
          ),
        ),
      );
  }

  // ============================================================
  // Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection:
      TextDirection.rtl,
      child: Scaffold(
        backgroundColor:
        AppColors.background,
        body: Stack(
          children: [
            SafeArea(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              physics:
              const BouncingScrollPhysics(),
              padding:
              EdgeInsets.symmetric(
                horizontal:
                width(context) * 0.06,
                vertical:
                height(context) * 0.018,
              ),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.stretch,
                children: [
                  // ==================================================
                  // Back
                  // ==================================================

                  Align(
                    alignment:
                    Alignment.centerLeft,
                    child:
                    TextButton.icon(
                      onPressed: _loading
                          ? null
                          : () {
                        if (_step == 2) {
                          setState(() {
                            _step = 1;
                          });
                        } else {
                          Navigator.pop(
                            context,
                          );
                        }
                      },
                      icon: const Icon(
                        Icons
                            .chevron_left_rounded,
                      ),
                      label: Text(
                        'رجوع',
                        style: AppTextStyles
                            .small
                            .copyWith(
                          color: AppColors
                              .textSecondary,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(
                    height:
                    height(context) * 0.012,
                  ),

                  // ==================================================
                  // Progress
                  // ==================================================

                  RegisterProgress(
                    step: _step,
                  ),

                  SizedBox(
                    height:
                    height(context) * 0.03,
                  ),

                  // ==================================================
                  // Header
                  // ==================================================

                  RegisterHeader(
                    step: _step,
                  ),

                  SizedBox(
                    height:
                    height(context) * 0.032,
                  ),

                  // ==================================================
                  // Content
                  // ==================================================

                  AnimatedSwitcher(
                    duration:
                    const Duration(
                      milliseconds: 250,
                    ),
                    child: _step == 1
                        ? _buildStepOne()
                        : _buildStepTwo(),
                  ),
                ],
              ),
            ),
          ),
            ),
            if (_loading)
              const LoginLoadingOverlay(
                key: ValueKey('register_loading'),
                message: 'جاري إنشاء الحساب...',
                subtitle: 'نجهّز ملفك الشطرنجي',
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Step One
  // ============================================================

  Widget _buildStepOne() {
    return Column(
      key: const ValueKey(
        'register_step_1',
      ),
      crossAxisAlignment:
      CrossAxisAlignment.stretch,
      children: [
        // --------------------------------------------------------
        // Username
        // --------------------------------------------------------

        RegisterTextField(
          label: 'اختر اسم تعريفي ID',
          hint: 'مثال: Ahmed123',
          controller:
          _usernameController,
          icon:
          Icons.person_outline_rounded,
          textInputAction:
          TextInputAction.next,
          validator: (value) {
            final username =
                value?.trim() ?? '';

            if (username.isEmpty) {
              return 'اسم المستخدم مطلوب';
            }

            if (!_isValidUsername(
              username,
            )) {
              return 'يجب أن يكون من 6 إلى 20 حرفًا أو رقمًا فقط';
            }

            return null;
          },
        ),

        SizedBox(
          height:
          height(context) * 0.022,
        ),

        // --------------------------------------------------------
        // Password
        // --------------------------------------------------------

        RegisterTextField(
          label: 'كلمة السر',
          hint: '12 حرفًا على الأقل',
          controller:
          _passwordController,
          icon:
          Icons.lock_outline_rounded,
          obscureText: true,
          textInputAction:
          TextInputAction.next,
          validator: (value) {
            final password =
                value ?? '';

            if (password.isEmpty) {
              return 'كلمة السر مطلوبة';
            }

            if (!_isStrongPassword(
              password,
            )) {
              return 'كلمة السر لا تحقق شروط الأمان';
            }

            return null;
          },
        ),

        SizedBox(
          height:
          height(context) * 0.022,
        ),

        // --------------------------------------------------------
        // Confirm Password
        // --------------------------------------------------------

        RegisterTextField(
          label: 'تأكيد كلمة السر',
          hint: 'أعد كتابة كلمة السر',
          controller:
          _confirmPasswordController,
          icon:
          Icons.check_rounded,
          obscureText: true,
          textInputAction:
          TextInputAction.done,
          validator: (value) {
            if (value == null ||
                value.isEmpty) {
              return 'أكد كلمة السر';
            }

            if (value !=
                _passwordController.text) {
              return 'كلمتا المرور غير متطابقتين';
            }

            return null;
          },
        ),

        SizedBox(
          height:
          height(context) * 0.022,
        ),

        // --------------------------------------------------------
        // Password Requirements
        // --------------------------------------------------------

        _buildPasswordRequirements(),

        SizedBox(
          height:
          height(context) * 0.03,
        ),

        // --------------------------------------------------------
        // Next Button
        // --------------------------------------------------------

        RegisterButton(
          text: 'التالي: الملف الشطرنجي',
          isLoading: _loading,
          onPressed:
          _goToStepTwo,
        ),
      ],
    );
  }

  // ============================================================
  // Password Requirements
  // ============================================================

  Widget _buildPasswordRequirements() {
    return Container(
      padding: EdgeInsets.all(
        width(context) * 0.035,
      ),
      decoration:
      BoxDecoration(
        color:
        AppColors.surfacePurple,
        borderRadius:
        BorderRadius.circular(
          AppShapes.smallRadius,
        ),
        border:
        Border.all(
          color:
          AppColors.border,
        ),
      ),
      child: Text(
        'كلمة المرور القوية يجب أن تحتوي على 12 حرفًا على الأقل، حرف كبير، حرف صغير، رقم ورمز خاص.',
        textAlign:
        TextAlign.right,
        style:
        AppTextStyles.small.copyWith(
          color:
          AppColors.textSecondary,
        ),
      ),
    );
  }

  // ============================================================
  // Step Two
  // ============================================================

  Widget _buildStepTwo() {
    return Column(
      key: const ValueKey(
        'register_step_2',
      ),
      crossAxisAlignment:
      CrossAxisAlignment.stretch,
      children: [
        // --------------------------------------------------------
        // Profile Image
        // --------------------------------------------------------

        ProfileImagePicker(
          image:
          _profileImage,
          onPick:
          _pickProfileImage,
        ),

        SizedBox(
          height:
          height(context) * 0.022,
        ),

        // --------------------------------------------------------
        // Display Name
        // --------------------------------------------------------

        RegisterTextField(
          label: 'اسمك في اللعبة',
          hint: 'مثال: محمد شوقي',
          controller:
          _displayNameController,
          icon:
          Icons.badge_outlined,
          textInputAction:
          TextInputAction.next,
          validator: (value) {
            if (value == null ||
                value.trim().isEmpty) {
              return 'اسم اللاعب مطلوب';
            }

            return null;
          },
        ),

        SizedBox(
          height:
          height(context) * 0.022,
        ),

        // --------------------------------------------------------
        // Blitz + Bullet ratings
        // --------------------------------------------------------

        Row(
          children: [
            Expanded(
              child: RatingField(
                label: 'تصنيف Blitz',
                controller: _blitzController,
              ),
            ),
            SizedBox(width: width(context) * 0.03),
            Expanded(
              child: RatingField(
                label: 'تصنيف Bullet',
                controller: _bulletController,
              ),
            ),
          ],
        ),
        SizedBox(height: height(context) * 0.018),
        // --------------------------------------------------------
        // Rapid + Classic ratings
        // --------------------------------------------------------
        Row(
          children: [
            Expanded(
              child: RatingField(
                label: 'تصنيف Rapid',
                controller: _rapidController,
              ),
            ),
            SizedBox(width: width(context) * 0.03),
            Expanded(
              child: RatingField(
                label: 'تصنيف Classic',
                controller: _classicController,
              ),
            ),
          ],
        ),
        SizedBox(height: height(context) * 0.022),

        // --------------------------------------------------------
        // Username Preview
        // --------------------------------------------------------

        _buildUsernamePreview(),

        SizedBox(
          height:
          height(context) * 0.03,
        ),

        // --------------------------------------------------------
        // Create Account
        // --------------------------------------------------------

        RegisterButton(
          text: 'إنشاء الحساب',
          isLoading: false,
          onPressed:
          _loading
              ? null
              : _createAccount,
        ),
      ],
    );
  }

  // ============================================================
  // Username Preview
  // ============================================================

  Widget _buildUsernamePreview() {
    final username =
    _usernameController.text.trim();

    return Container(
      padding:
      EdgeInsets.symmetric(
        horizontal:
        width(context) * 0.035,
        vertical:
        height(context) * 0.016,
      ),
      decoration:
      BoxDecoration(
        color:
        AppColors.surfacePurple,
        borderRadius:
        BorderRadius.circular(
          AppShapes.inputRadius,
        ),
        border:
        Border.all(
          color:
          AppColors.borderFocused,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons
                .alternate_email_rounded,
            color:
            AppColors.primaryLight,
          ),

          SizedBox(
            width:
            width(context) * 0.025,
          ),

          Expanded(
            child: Text(
              username.isEmpty
                  ? 'اسم المستخدم'
                  : username,
              textAlign:
              TextAlign.right,
              style:
              AppTextStyles.bodyMedium
                  .copyWith(
                color:
                AppColors.primaryLighter,
              ),
            ),
          ),
        ],
      ),
    );
  }
}