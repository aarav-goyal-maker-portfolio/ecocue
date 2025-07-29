import 'package:ecohealth/constants/AppColors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/theme_provider.dart';
import '../core/theme/app_theme.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  // bool _obscureNewPassword = true;
  // bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: context.signUpTextHeader),
          onPressed: () => context.pop(),
        ),
        centerTitle: true,
        title: Text(
          'EcoHealth',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: context.signUpTextHeader,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Text(
              'Reset Your Password',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter your new password below.',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 16,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 40),

            // New Password Field
            PasswordField(
              controller: _newPasswordController,
              hintText: 'New Password',
            ),
            const SizedBox(height: 20),

            // Confirm Password Field
            PasswordField(
              controller: _confirmPasswordController,
              hintText: 'Confirm Password',
            ),
            const SizedBox(height: 40),

            // Reset Password Button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () {
                  // Handle reset password logic here
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.signUpWithEmailButtonColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Reset Password',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final TextStyle? textStyle;
  final TextStyle? hintStyle;
  final Color? fillColor;
  final Color? iconColor;
  final EdgeInsetsGeometry? contentPadding;
  final double borderRadius;
  final bool initialObscureText;

  const PasswordField({
    super.key,
    required this.controller,
    required this.hintText,
    this.textStyle,
    this.hintStyle,
    this.fillColor,
    this.iconColor,
    this.contentPadding,
    this.borderRadius = 12,
    this.initialObscureText = true,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.initialObscureText;
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: _obscureText,
      style:
          widget.textStyle ??
          TextStyle(
            fontFamily: 'Lexend',
            fontSize: 16,
            color: Colors.black,
          ),
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle:
            widget.hintStyle ??
            TextStyle(
              fontFamily: 'Lexend',
              fontSize: 16,
              color: AppColors.hintTextFieldsColor,
            ),
        filled: true,
        fillColor: widget.fillColor ?? context.fieldFillColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            widget.contentPadding ??
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        suffixIcon: IconButton(
          icon: Icon(
            _obscureText ? Icons.visibility_off : Icons.visibility,
            color: widget.iconColor ?? AppColors.hintTextFieldsColor,
          ),
          onPressed: () {
            setState(() {
              _obscureText = !_obscureText;
            });
          },
        ),
      ),
    );
  }
}
