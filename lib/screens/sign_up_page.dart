import 'package:ecohealth/widgets/footer.dart';
import 'package:ecohealth/widgets/sign_up_page_widgets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:http/http.dart' as http;
import 'package:ecohealth/core/theme/app_theme.dart';

class SignUpPage extends StatelessWidget {
  const SignUpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width * 0.07,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  //back button
                  IconButton(
                    onPressed: () {
                      context.pop();
                    },
                    icon: Icon(
                      Icons.close,
                      color: context.signUpTextHeader,
                      size: 28,
                    ),
                  ),

                  const Spacer(),

                  SignUpText(),

                  const Spacer(),
                  SizedBox(
                    width: MediaQuery.of(context).size.width * 0.13,
                  ), // Balance the close button
                ],
              ),
              SizedBox(height: MediaQuery.of(context).size.width * 0.06),
              // const SizedBox(height: 30),
              JoinUsText(),
              const SizedBox(height: 20),
              DescriptionText(),
              const SizedBox(height: 60),
              ContinueWithGoogleButton(),
              // const SizedBox(height: 16),
              // ContinueWithFacebookButton(),
              const SizedBox(height: 16),
              SignUpWithEmailButton(),
              const SizedBox(height: 16),
              SignInWithEmailButton(),
              const Spacer(),
              FooterCustom(),
            ],
          ),
        ),
      ),
    );
  }
}

