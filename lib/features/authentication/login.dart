import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:keyapp/common_widgets/custom_text.dart';
import 'package:keyapp/common_widgets/custom_textformfield.dart';
import 'package:keyapp/constants/gap.dart';
import 'package:keyapp/features/authentication/register.dart';
import 'package:keyapp/features/home/home.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool loading = false;

  String? emailError;
  String? passwordError;

  bool isValidEmail(String email) {
    final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return regex.hasMatch(email);
  }

  bool isValidPassword(String password) {
    final regex = RegExp(
      r'^(?=.*[A-Z])(?=.*\d)(?=.*[!@#$%^&*(),.?":{}|<>]).{8,}$',
    );
    return regex.hasMatch(password);
  }

  // 🔹 Custom Top Snackbar
  void showTopSnackBar({
    required String message,
    required Color startColor,
    required Color endColor,
    required IconData icon,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        elevation: 8,
        backgroundColor: Colors.transparent,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(top: 20, left: 16, right: 16),
        duration: const Duration(seconds: 2),
        content: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [startColor, endColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: startColor.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 🔹 Login Logic
  Future<void> handleLogin() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    setState(() {
      emailError = null;
      passwordError = null;
    });

    // Email Validation
    if (email.isEmpty) {
      setState(() => emailError = "Email is required");
      return;
    }
    if (!isValidEmail(email)) {
      setState(() => emailError = "Enter a valid email address");
      return;
    }

    // Password Validation
    if (password.isEmpty) {
      setState(() => passwordError = "Password is required");
      return;
    }
    if (!isValidPassword(password)) {
      setState(
        () => passwordError =
            "Password must include uppercase, number & special char",
      );
      return;
    }

    try {
      setState(() => loading = true);

      // 🔑 Firebase Login
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // ✅ Success popup
      showTopSnackBar(
        message: "Welcome back! Logged in successfully 🎉",
        startColor: Colors.green.shade600,
        endColor: Colors.green.shade400,
        icon: Icons.check_circle_outline,
      );

      await Future.delayed(const Duration(seconds: 2));

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        showTopSnackBar(
          message: "No account found with this email.",
          startColor: Colors.redAccent.shade200,
          endColor: Colors.red.shade400,
          icon: Icons.error_outline,
        );
      } else if (e.code == 'wrong-password') {
        showTopSnackBar(
          message: "Incorrect password, please try again.",
          startColor: Colors.orange.shade400,
          endColor: Colors.deepOrange.shade400,
          icon: Icons.lock_outline,
        );
      } else {
        showTopSnackBar(
          message: "Login failed: ${e.message}",
          startColor: Colors.redAccent.shade200,
          endColor: Colors.red.shade400,
          icon: Icons.error_outline,
        );
      }
    } catch (e) {
      showTopSnackBar(
        message: "Unexpected error: $e",
        startColor: Colors.redAccent.shade200,
        endColor: Colors.red.shade400,
        icon: Icons.error_outline,
      );
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 🔑 Logo
              const Icon(Icons.vpn_key, size: 80, color: Colors.blue),
              gapH16,

              // Title
              CustomText(
                txt: "Welcome Back",
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
              gapH8,

              CustomText(
                txt: "Login to manage your keys securely",
                fontSize: 14,
                color: Colors.grey,
              ),
              gapH32,

              // 📧 Email Field
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomTextFormField(
                    controller: emailController,
                    hintText: "Email",
                    prefixIcon: const Icon(Icons.email_outlined),
                  ),
                  if (emailError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 8),
                      child: Text(
                        emailError!,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                ],
              ),
              gapH16,

              // 🔒 Password Field
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      hintText: "Password",
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  if (passwordError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 8),
                      child: Text(
                        passwordError!,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                ],
              ),

              gapH24,

              // 🔘 Login Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  onPressed: loading ? null : handleLogin,
                  icon: loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.login, color: Colors.white),
                  label: CustomText(
                    txt: loading ? "Logging in..." : "Log In",
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
              gapH16,

              // 🔹 Forgot Password
              TextButton(
                onPressed: () {},
                child: CustomText(
                  txt: "Forgot Password?",
                  color: Colors.blue,
                  fontWeight: FontWeight.w600,
                ),
              ),
              gapH16,

              // 🔹 Register Option
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CustomText(txt: "Don’t have an account? "),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SignUpScreen(),
                        ),
                      );
                    },
                    child: CustomText(
                      txt: "Sign Up",
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
