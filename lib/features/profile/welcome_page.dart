import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api_client.dart';
import 'auth_art.dart';
import 'auth_widgets.dart';
import 'login_page.dart';
import 'register_page.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key, required this.api});
  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: sirkulaCream,
        body: LayoutBuilder(
          builder: (context, c) {
            final w = math.min(c.maxWidth, kAuthMaxWidth);
            return Stack(
              children: [
                const Positioned.fill(child: CustomPaint(painter: WelcomeArtPainter())),
                Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: w,
                    height: c.maxHeight,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: authFlow(0, [
                          AuthItem(94, 30.2, Center(child: sirkulaLogo(gradient: true))),
                          const AuthItem(
                            138,
                            25.9,
                            Center(
                              child: SizedBox(
                                width: 121.7,
                                height: 25.9,
                                child: CustomPaint(painter: WelcomeWordmarkPainter()),
                              ),
                            ),
                          ),
                          AuthItem(
                            237.8,
                            24,
                            Text(
                              'Hi, Welcome:)',
                              textAlign: TextAlign.center,
                              style: authStyle(size: 24, weight: FontWeight.w600, color: sirkulaInk),
                            ),
                          ),
                          AuthItem(
                            273.9,
                            12,
                            Text(
                              'Choose how to continue',
                              textAlign: TextAlign.center,
                              style: authStyle(size: 12, color: sirkulaBody),
                            ),
                          ),
                          AuthItem(
                            323.9,
                            12,
                            Text(
                              'Langkah kecil, dampak besar.',
                              textAlign: TextAlign.center,
                              style: authStyle(size: 12, color: sirkulaMuted),
                            ),
                          ),
                          AuthItem(
                            370.2,
                            40,
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: primaryAuthButton(
                                label: 'Login',
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => LoginPage(api: api)),
                                ),
                              ),
                            ),
                          ),
                          AuthItem(
                            421,
                            42,
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 19),
                              child: outlineAuthButton(
                                label: 'Register',
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => RegisterPage(api: api)),
                                ),
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
