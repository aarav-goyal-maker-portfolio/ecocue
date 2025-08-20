import 'package:ecohealth/constants/AppColors.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

class InfoFAB extends StatelessWidget {
  const InfoFAB({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: () {
        context.push('/about-us');
      },
      backgroundColor: AppColors.signUpWithEmailButtonColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      child: Icon(FontAwesomeIcons.info, color: Colors.white),
    );
  }
}
