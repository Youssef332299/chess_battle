import 'package:chess_battle/screens/start%20screen/widgets/login_screen/login_screen.dart';
import 'package:chess_battle/screens/start%20screen/widgets/register/register_page.dart';
import 'package:chess_battle/screens/tournaments/offline_tournament_page.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:chess_battle/screens/home/authenticated_home_page.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/screen size/screen_size.dart';
import 'components/start_footer.dart';
import 'components/start_header.dart';
import 'components/start_option_card.dart';

class StartPage extends StatelessWidget {
  const StartPage({
    super.key,
  });

  @override
  Widget build(
      BuildContext context,
      ) {
    return Directionality(
      textDirection:
      TextDirection.rtl,

      child: Scaffold(
        backgroundColor:
        Theme.of(context)
            .scaffoldBackgroundColor,

        body: SafeArea(
          child: SingleChildScrollView(
            child: SizedBox(
              width:
              width(context),

              height:
              height(context),

              child: Padding(
                padding:
                EdgeInsets.symmetric(
                  horizontal:
                  width(context) *
                      0.085,
                ),

                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.stretch,

                  children: [

                    // ==================================================
                    // Top Space
                    // ==================================================

                    SizedBox(
                      height:
                      height(context) *
                          0.29,
                    ),

                    // ==================================================
                    // Header
                    // ==================================================

                    const StartHeader(),

                    SizedBox(
                      height:
                      height(context) *
                          0.038,
                    ),

                    // ==================================================
                    // Login
                    // ==================================================

                    if (FirebaseAuth.instance.currentUser != null) ...[
                      StartOptionCard(
                        icon: Icons.account_circle_rounded,
                        title: 'متابعة إلى حسابي',
                        subtitle: 'فتح حسابك المحفوظ على هذا الجهاز',
                        isSelected: true,
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AuthenticatedHomePage(),
                            ),
                          );
                        },
                      ),
                      SizedBox(height: height(context) * 0.018),
                    ],

                    StartOptionCard(
                      icon:
                      Icons.login_rounded,

                      title:
                      'لدي حساب بالفعل',

                      subtitle:
                      'تسجيل الدخول باسم المستخدم وكلمة السر',

                      isSelected:
                      true,

                      onTap: () {
                        navigateWithScale(
                          context,
                          LoginPage(),
                        );
                      },
                    ),

                    SizedBox(
                      height:
                      height(context) *
                          0.018,
                    ),

                    // ==================================================
                    // Register
                    // ==================================================

                    StartOptionCard(
                      icon:
                      Icons.add_rounded,

                      title:
                      'إنشاء حساب جديد',

                      subtitle:
                      'ابدأ عالمك وابدأ الآن!',

                      isSelected:
                      false,

                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (_) =>
                            const RegisterPage(),
                          ),
                        );
                      },
                    ),


                    SizedBox(
                      height: height(context) * 0.018,
                    ),

                    StartOptionCard(
                      icon: Icons.wifi_off_rounded,
                      title: 'تنظيم بطولة بدون إنترنت',
                      subtitle: 'أنشئ بطولة محلية وأدخل اللاعبين والنتائج والترتيب على هذا الجهاز',
                      isSelected: false,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const OfflineTournamentPage(),
                          ),
                        );
                      },
                    ),

                    // ==================================================
                    // Push Footer Down
                    // ==================================================

                    const Spacer(),

                    // ==================================================
                    // Footer
                    // ==================================================

                    const StartFooter(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}