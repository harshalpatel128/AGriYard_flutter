import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../resources/resources.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../services/app_state.dart';
import 'login_screen.dart';

// User registration screen
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignup() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.validPasswordMatch),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final fullName = '$firstName $lastName'.trim();
    final email = _emailController.text.trim().toLowerCase();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    setState(() => _isLoading = true);

    try {
      UserCredential? credential;
      try {
        credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (authError) {
        if (authError.code == 'email-already-in-use') {
          // If email is already registered, redirect directly to Login Screen!
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Account already exists! Please login with your password.'),
                backgroundColor: AppColors.primaryGreen,
                duration: Duration(seconds: 3),
              ),
            );
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => LoginScreen(prefilledEmail: email),
              ),
              (route) => false,
            );
          }
          return;
        }
        rethrow;
      }

      final uid = credential.user?.uid;

      // 1. Update display name in Firebase Auth
      try {
        await credential.user?.updateDisplayName(fullName);
      } catch (_) {}

      // 2. Save user in Firestore users collection
      try {
        if (uid != null) {
          await FirebaseFirestore.instance.collection('users').doc(uid).set({
            'uid': uid,
            'id': uid,
            'name': fullName,
            'firstName': firstName,
            'lastName': lastName,
            'phone': phone,
            'phoneNumber': phone,
            'email': email,
            'createdAt': FieldValue.serverTimestamp(),
            'role': 'farmer',
            'isActive': true,
            'isBlocked': false,
          }, SetOptions(merge: true));
        }
      } catch (_) {}

      // 3. Save password & profile locally in SharedPreferences
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_password_$email', password);
        if (phone.isNotEmpty) {
          await prefs.setString('user_password_$phone', password);
        }
      } catch (_) {}

      // 4. Update AppState real users list
      AppState().recordRegisteredUser(
        name: fullName,
        phone: phone,
        email: email,
        uid: uid,
      );

      // 5. Sign out Firebase Auth so user starts a fresh login session
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
      AppState().logout();

      // 6. Direct navigation to LoginScreen
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account created successfully! Please login.'),
            backgroundColor: AppColors.primaryGreen,
            duration: Duration(seconds: 3),
          ),
        );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => LoginScreen(prefilledEmail: email),
          ),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      String msg = 'Signup failed. Please try again.';
      if (e.code == 'weak-password') {
        msg = 'Password is too weak. Use at least 6 characters.';
      } else if (e.code == 'invalid-email') {
        msg = 'Invalid email format.';
      } else if (e.code == 'network-request-failed') {
        msg = 'Network error. Please check your internet connection.';
      } else if (e.message != null && e.message!.isNotEmpty) {
        msg = e.message!;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColors.error),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: AppDimensions.iconM,
            color: AppColors.textDark,
          ),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            }
          },
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.screenPaddingHLarge,
            vertical: AppDimensions.paddingS,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  AppAssets.appLogo,
                  height: AppDimensions.avatarMedium,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.eco,
                    size: AppDimensions.avatarMedium,
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 16),

                const Text(
                  AppStrings.signupTitle,
                  style: TextStyle(
                    fontSize: AppDimensions.textDisplay,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  AppStrings.signupSubtitle,
                  style: TextStyle(
                    fontSize: AppDimensions.textBase,
                    color: AppColors.textLight,
                  ),
                ),
                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: CustomInputField(
                        label: 'First Name',
                        hintText: 'e.g. Ramesh',
                        controller: _firstNameController,
                        prefixIcon: Icons.person_outline_rounded,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter first name'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomInputField(
                        label: 'Last Name',
                        hintText: 'e.g. Patel',
                        controller: _lastNameController,
                        prefixIcon: Icons.person_outline_rounded,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter last name'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                CustomInputField(
                  label: AppStrings.labelMobile,
                  hintText: AppStrings.hintMobile,
                  controller: _phoneController,
                  prefixIcon: Icons.phone_iphone_rounded,
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().length < AppConstants.mobileMinLength)
                      ? AppStrings.validMobile
                      : null,
                ),
                const SizedBox(height: 14),

                CustomInputField(
                  label: AppStrings.labelEmail,
                  hintText: AppStrings.hintEmail,
                  controller: _emailController,
                  prefixIcon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => (v == null || !v.contains('@'))
                      ? AppStrings.validInvalidEmail
                      : null,
                ),
                const SizedBox(height: 14),

                CustomInputField(
                  label: AppStrings.labelPassword,
                  hintText: AppStrings.hintPassword,
                  controller: _passwordController,
                  prefixIcon: Icons.lock_outline_rounded,
                  isPassword: true,
                  validator: (v) => (v == null || v.length < AppConstants.passwordMinLength)
                      ? AppStrings.validPasswordLength
                      : null,
                ),
                const SizedBox(height: 14),

                CustomInputField(
                  label: AppStrings.labelConfirmPassword,
                  hintText: AppStrings.hintConfirmPassword,
                  controller: _confirmPasswordController,
                  prefixIcon: Icons.lock_outline_rounded,
                  isPassword: true,
                  validator: (v) => (v == null || v.isEmpty)
                      ? AppStrings.validConfirmPassword
                      : null,
                ),
                const SizedBox(height: 24),

                CustomPrimaryButton(
                  text: AppStrings.signupBtn,
                  isLoading: _isLoading,
                  onPressed: _handleSignup,
                ),
                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      AppStrings.alreadyAccountText,
                      style: TextStyle(
                        fontSize: AppDimensions.textBase,
                        color: AppColors.textMedium,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Text(
                        AppStrings.loginLink,
                        style: TextStyle(
                          fontSize: AppDimensions.textBase,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
