import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keyapp/common_widgets/custom_text.dart';
import 'package:keyapp/common_widgets/custom_textformfield.dart';
import 'package:keyapp/constants/gap.dart';
import 'package:keyapp/features/home/home.dart';
import 'package:keyapp/features/providers.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool loading = false;

  String? nameError;
  String? emailError;
  String? passwordError;
  String? confirmPasswordError;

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

  void validateFields() {
    setState(() {
      nameError = nameController.text.trim().isEmpty
          ? "Full name is required"
          : null;
      emailError = emailController.text.trim().isEmpty
          ? "Email is required"
          : (!isValidEmail(emailController.text.trim())
                ? "Enter a valid email address"
                : null);
      passwordError = passwordController.text.trim().isEmpty
          ? "Password is required"
          : (!isValidPassword(passwordController.text.trim())
                ? "Password must be 8+ chars, include capital, number & special char"
                : null);
      confirmPasswordError =
          confirmPasswordController.text.trim() !=
              passwordController.text.trim()
          ? "Passwords do not match"
          : null;
    });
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
              const Icon(Icons.vpn_key, size: 80, color: Colors.blue),
              gapH16,
              CustomText(
                txt: "Create Account",
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
              gapH8,
              CustomText(
                txt: "Join TechKey to manage your keys",
                fontSize: 14,
                color: Colors.grey,
              ),
              gapH32,

              // Full Name
              CustomTextFormField(
                controller: nameController,
                hintText: "Full Name",
                prefixIcon: const Icon(Icons.person_outline),
                validator: (_) => nameError,
                onChanged: (_) => validateFields(),
                errorMessage: nameError,
              ),
              gapH16,

              // Email
              CustomTextFormField(
                controller: emailController,
                hintText: "Email",
                prefixIcon: const Icon(Icons.email_outlined),
                keyboardType: TextInputType.emailAddress,
                validator: (_) => emailError,
                onChanged: (_) => validateFields(),
                errorMessage: emailError,
              ),
              gapH16,

              // Password Field with Instructions
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomTextFormField(
                    controller: passwordController,
                    hintText: "Password",
                    obscureText: _obscurePassword,
                    prefixIcon: const Icon(Icons.lock_outline),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                    validator: (_) => passwordError,
                    onChanged: (_) => validateFields(),
                    errorMessage: passwordError,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "Password must be at least 8 characters,\ninclude 1 uppercase, 1 number & 1 special character.",
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              gapH16,

              // Confirm Password
              CustomTextFormField(
                controller: confirmPasswordController,
                hintText: "Confirm Password",
                obscureText: _obscureConfirmPassword,
                prefixIcon: const Icon(Icons.lock_outline),
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_off
                      : Icons.visibility,
                  color: Colors.grey,
                ),
                onPressed: () {
                  setState(() {
                    _obscureConfirmPassword = !_obscureConfirmPassword;
                  });
                },
                validator: (_) => confirmPasswordError,
                onChanged: (_) => validateFields(),
                errorMessage: confirmPasswordError,
              ),
              gapH24,

              // ✅ Create Account Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: loading
                      ? null
                      : () async {
                          validateFields();

                          if (nameError != null ||
                              emailError != null ||
                              passwordError != null ||
                              confirmPasswordError != null) {
                            return;
                          }

                          try {
                            setState(() => loading = true);

                            // 🔹 Create new user
                            await ref
                                .read(authRepoProvider)
                                .signUp(
                                  fullName: nameController.text.trim(),
                                  email: emailController.text.trim(),
                                  password: passwordController.text.trim(),
                                );

                            // 🟢 Beautiful success SnackBar
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                elevation: 8,
                                backgroundColor: Colors.transparent,
                                behavior: SnackBarBehavior.floating,
                                margin: const EdgeInsets.only(
                                  top: 20,
                                  left: 16,
                                  right: 16,
                                ),
                                duration: const Duration(seconds: 2),
                                content: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.green.shade600,
                                        Colors.green.shade400,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.green.withOpacity(0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: const [
                                      Icon(
                                        Icons.check_circle,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                      SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          "Account created successfully 🎉",
                                          style: TextStyle(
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

                            // ⏳ Wait a bit then go home
                            await Future.delayed(const Duration(seconds: 2));

                            if (mounted) {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const HomeScreen(),
                                ),
                              );
                            }
                          } on FirebaseAuthException catch (e) {
                            if (e.code == 'email-already-in-use') {
                              // 🔴 Styled error SnackBar
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  elevation: 8,
                                  backgroundColor: Colors.transparent,
                                  behavior: SnackBarBehavior.floating,
                                  margin: const EdgeInsets.only(
                                    top: 20,
                                    left: 16,
                                    right: 16,
                                  ),
                                  duration: const Duration(seconds: 2),
                                  content: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.redAccent.shade200,
                                          Colors.red.shade400,
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.redAccent.withOpacity(
                                            0.3,
                                          ),
                                          blurRadius: 8,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: const [
                                        Icon(
                                          Icons.error_outline,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                        SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            "This email is already registered!",
                                            style: TextStyle(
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
                            } else {
                              // ⚠️ Generic error
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Error: ${e.message}"),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            }
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Unexpected error: $e"),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          } finally {
                            setState(() => loading = false);
                          }
                        },
                  icon: loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.person_add_alt_1, color: Colors.white),
                  label: CustomText(
                    txt: loading ? "Creating..." : "Create Account",
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),

              // SizedBox(
              //   width: double.infinity,
              //   height: 48,
              //   child: ElevatedButton.icon(
              //     style: ElevatedButton.styleFrom(
              //       backgroundColor: Colors.blue,
              //       shape: RoundedRectangleBorder(
              //         borderRadius: BorderRadius.circular(8),
              //       ),
              //     ),
              //     onPressed: loading
              //         ? null
              //         : () async {
              //             validateFields();

              //             if (nameError != null ||
              //                 emailError != null ||
              //                 passwordError != null ||
              //                 confirmPasswordError != null) {
              //               return;
              //             }

              //             try {
              //               setState(() => loading = true);
              //               await ref.read(authRepoProvider).signUp(
              //                     fullName: nameController.text.trim(),
              //                     email: emailController.text.trim(),
              //                     password: passwordController.text.trim(),
              //                   );

              //               ScaffoldMessenger.of(context).showSnackBar(
              //                 const SnackBar(
              //                   content: Text("Account created successfully 🎉"),
              //                 ),
              //               );
              //             } catch (e) {
              //               ScaffoldMessenger.of(context).showSnackBar(
              //                 SnackBar(content: Text(e.toString())),
              //               );
              //             } finally {
              //               setState(() => loading = false);
              //             }
              //           },
              //     icon: loading
              //         ? const SizedBox(
              //             width: 18,
              //             height: 18,
              //             child: CircularProgressIndicator(
              //               color: Colors.white,
              //               strokeWidth: 2,
              //             ),
              //           )
              //         : const Icon(Icons.person_add_alt_1, color: Colors.white),
              //     label: CustomText(
              //       txt: loading ? "Creating..." : "Create Account",
              //       fontSize: 16,
              //       color: Colors.white,
              //     ),
              //   ),
              // ),
              gapH16,

              CustomText(
                txt:
                    "By creating an account, you agree to our Terms of Service and Privacy Policy",
                align: TextAlign.center,
                fontSize: 12,
                color: Colors.grey,
              ),
              gapH20,

              Row(
                children: const [
                  Expanded(child: Divider(thickness: 1)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text("Already have an account?"),
                  ),
                  Expanded(child: Divider(thickness: 1)),
                ],
              ),
              gapH16,

              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.login, color: Colors.blue),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.blue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  label: CustomText(
                    txt: "Sign In",
                    color: Colors.blue,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showSuccessSnackbar(BuildContext context, String message) {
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
          color: Colors.green.shade600,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.green.withOpacity(0.4),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: const [
            Icon(Icons.check_circle, color: Colors.white, size: 26),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                "Account created successfully 🎉",
                style: TextStyle(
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

void showErrorSnackbar(BuildContext context, String message) {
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
          color: Colors.redAccent.shade200,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.redAccent.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: const [
            Icon(Icons.error_outline, color: Colors.white, size: 26),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                "This email is already registered!",
                style: TextStyle(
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

// class SignUpScreen extends ConsumerStatefulWidget {
//   const SignUpScreen({super.key});

//   @override
//   ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
// }

// class _SignUpScreenState extends ConsumerState<SignUpScreen> {
//   final TextEditingController nameController = TextEditingController();
//   final TextEditingController emailController = TextEditingController();
//   final TextEditingController passwordController = TextEditingController();
//   final TextEditingController confirmPasswordController =
//       TextEditingController();

//   bool _obscurePassword = true;
//   bool _obscureConfirmPassword = true;
//   bool loading = false;
//   String? nameError;
//   String? emailError;
//   String? passwordError;
//   String? confirmPasswordError;
//   bool isValidEmail(String email) {
//     final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
//     return regex.hasMatch(email);
//   }

//   bool isValidPassword(String password) {
//     final regex = RegExp(
//       r'^(?=.*[A-Z])(?=.*\d)(?=.*[!@#$%^&*(),.?":{}|<>]).{8,}$',
//     );
//     return regex.hasMatch(password);
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: Center(
//         child: SingleChildScrollView(
//           padding: const EdgeInsets.symmetric(horizontal: 28),
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               // Logo
//               const Icon(Icons.vpn_key, size: 80, color: Colors.blue),
//               gapH16,

//               // Title
//               CustomText(
//                 txt: "Create Account",
//                 fontSize: 22,
//                 fontWeight: FontWeight.bold,
//                 color: Colors.blue,
//               ),
//               gapH8,

//               // Subtitle
//               CustomText(
//                 txt: "Join TechKey to manage your keys",
//                 fontSize: 14,
//                 color: Colors.grey,
//               ),
//               gapH32,

//               // Full Name
//               CustomTextFormField(
//                 controller: nameController,
//                 hintText: "Full Name",
//                 prefixIcon: const Icon(Icons.person_outline),
//               ),
//               gapH16,

//               Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   CustomTextFormField(
//                     controller: emailController,
//                     hintText: "Email",
//                     prefixIcon: const Icon(Icons.email_outlined),
//                   ),
//                   if (emailError != null)
//                     Padding(
//                       padding: const EdgeInsets.only(top: 4, left: 8),
//                       child: Text(
//                         emailError!,
//                         style: const TextStyle(color: Colors.red, fontSize: 12),
//                       ),
//                     ),
//                 ],
//               ),

//               gapH16,

//               // Password
//               TextField(
//                 controller: passwordController,
//                 obscureText: _obscurePassword,
//                 decoration: InputDecoration(
//                   hintText: "Password",
//                   prefixIcon: const Icon(Icons.lock_outline),
//                   suffixIcon: IconButton(
//                     icon: Icon(
//                       _obscurePassword
//                           ? Icons.visibility_off
//                           : Icons.visibility,
//                     ),
//                     onPressed: () {
//                       setState(() {
//                         _obscurePassword = !_obscurePassword;
//                       });
//                     },
//                   ),
//                   border: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 16),

//               // Confirm Password
//               TextField(
//                 controller: confirmPasswordController,
//                 obscureText: _obscureConfirmPassword,
//                 decoration: InputDecoration(
//                   hintText: "Confirm Password",
//                   prefixIcon: const Icon(Icons.lock_outline),
//                   suffixIcon: IconButton(
//                     icon: Icon(
//                       _obscureConfirmPassword
//                           ? Icons.visibility_off
//                           : Icons.visibility,
//                     ),
//                     onPressed: () {
//                       setState(() {
//                         _obscureConfirmPassword = !_obscureConfirmPassword;
//                       });
//                     },
//                   ),
//                   border: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                 ),
//               ),
//               gapH24,

//               // Create Account Button
//               SizedBox(
//                 width: double.infinity,
//                 height: 48,
//                 child: ElevatedButton.icon(
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.blue,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(6),
//                     ),
//                   ),
//                   onPressed: loading
//                       ? null
//                       : () async {
//                           setState(() {
//                             nameError = null;
//                             emailError = null;
//                             passwordError = null;
//                             confirmPasswordError = null;
//                           });

//                           final name = nameController.text.trim();
//                           final email = emailController.text.trim();
//                           final password = passwordController.text.trim();
//                           final confirmPassword = confirmPasswordController.text
//                               .trim();

//                           // --- Validation ---
//                           if (name.isEmpty) {
//                             setState(() => nameError = "Full name is required");
//                             return;
//                           }
//                           if (email.isEmpty) {
//                             setState(() => emailError = "Email is required");
//                             return;
//                           }
//                           if (!isValidEmail(email)) {
//                             setState(
//                               () => emailError = "Enter a valid email address",
//                             );
//                             return;
//                           }
//                           if (password.isEmpty) {
//                             setState(
//                               () => passwordError = "Password is required",
//                             );
//                             return;
//                           }
//                           if (!isValidPassword(password)) {
//                             setState(
//                               () => passwordError =
//                                   "Password must be 8+ chars, include capital, number & special char",
//                             );
//                             return;
//                           }
//                           if (confirmPassword != password) {
//                             setState(
//                               () => confirmPasswordError =
//                                   "Passwords do not match",
//                             );
//                             return;
//                           }

//                           // --- Firebase signup ---
//                           try {
//                             setState(() => loading = true);
//                             await ref
//                                 .read(authRepoProvider)
//                                 .signUp(
//                                   fullName: name,
//                                   email: email,
//                                   password: password,
//                                 );

//                             ScaffoldMessenger.of(context).showSnackBar(
//                               const SnackBar(
//                                 content: Text("Account created successfully"),
//                               ),
//                             );
//                           } on Exception catch (e) {
//                             ScaffoldMessenger.of(context).showSnackBar(
//                               SnackBar(content: Text(e.toString())),
//                             );
//                           } finally {
//                             setState(() => loading = false);
//                           }
//                         },

//                   icon: loading
//                       ? const SizedBox(
//                           width: 18,
//                           height: 18,
//                           child: CircularProgressIndicator(
//                             color: Colors.white,
//                             strokeWidth: 2,
//                           ),
//                         )
//                       : const Icon(Icons.person_add_alt_1, color: Colors.white),
//                   label: CustomText(
//                     txt: loading ? "Creating..." : "Create Account",
//                     fontSize: 16,
//                     color: Colors.white,
//                   ),
//                 ),
//               ),
//               gapH12,

//               // Terms & Privacy
//               CustomText(
//                 txt:
//                     "By creating an account, you agree to our Terms of Service and Privacy Policy",
//                 align: TextAlign.center,
//                 fontSize: 12,
//                 color: Colors.grey,
//               ),
//               gapH20,

//               // Divider
//               Row(
//                 children: const [
//                   Expanded(child: Divider(thickness: 1)),
//                   Padding(
//                     padding: EdgeInsets.symmetric(horizontal: 8),
//                     child: Text("Already have an account?"),
//                   ),
//                   Expanded(child: Divider(thickness: 1)),
//                 ],
//               ),
//               gapH16,

//               // Sign In Button
//               SizedBox(
//                 width: double.infinity,
//                 height: 46,
//                 child: OutlinedButton.icon(
//                   icon: const Icon(Icons.login, color: Colors.blue),
//                   style: OutlinedButton.styleFrom(
//                     side: const BorderSide(color: Colors.blue),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(10),
//                     ),
//                   ),
//                   onPressed: () {
//                     Navigator.pop(context); // 👈 back to login screen
//                   },
//                   label: CustomText(
//                     txt: "Sign In",
//                     color: Colors.blue,
//                     fontSize: 16,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
