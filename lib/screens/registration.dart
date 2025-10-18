import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:mobile_app/components/department.dart';
import 'package:mobile_app/components/reusableCard.dart';
import 'package:mobile_app/components/roles.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_app/screens/login.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:mobile_app/utils/fcm_service.dart';

class Registration extends HookWidget {
  const Registration({super.key});

  @override
  Widget build(BuildContext context) {
    final loading = useState(false);
    final nameController = useTextEditingController();
    final passwordController = useTextEditingController();
    final confirmPasswordController = useTextEditingController();
    final obscurePassword = useState(true);
    final obscureConfirmPassword = useState(true);
    final selectedDepartment = useState<String?>(null);
    final selectedRole = useState<String?>(null);
    String capitalizeWords(String name) {
      return name
          .toLowerCase() // Step 1
          .replaceAll(RegExp(r'[_.]'), ' ') // Step 2
          .split(' ') // Step 3
          .where((word) => word.isNotEmpty) // optional: remove empty words
          .map((word) => word[0].toUpperCase() + word.substring(1)) // Step 4
          .join(' '); // Step 5
    }









    Future<bool> registerUser(String password) async {
      final rawName = nameController.text.trim();
      final cleanedName = capitalizeWords(rawName); // For display name
      final emailUsername = rawName.replaceAll(RegExp(r'\s+'), '').toLowerCase(); // for email
      final fakeEmail = '$emailUsername@lagosstate.gov.ng';

      final department = selectedDepartment.value;
      final role = selectedRole.value;

      if (rawName.isEmpty || password.isEmpty || department == null || role == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please fill all fields')),
        );
        return false;
      }


      try {
        UserCredential userCredential =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(email: fakeEmail, password: password);
        final uid = userCredential.user!.uid;
        await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
          'uid': userCredential.user!.uid,
          'name': cleanedName,
          'email': fakeEmail,
          'department': department,
          'role': role,
          'createdAt': FieldValue.serverTimestamp(),
          'isOnline': true,
          'isTypingTo': null,
        });
        await saveFcmToken(uid);

        return true;
      } on FirebaseAuthException catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'An unknown error occurred')),
        );
        return false;
      } catch (e) {
        print('Registration failed: $e');
        return false;
      }
    }

    // Common input decoration
    InputDecoration buildInputDecoration(String label) {
      return InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.blue),
        ),
      );
    }

    // Common Theme wrapper
    Widget themedWidget({required Widget child}) {
      return Theme(
        data: Theme.of(context).copyWith(
          inputDecorationTheme: const InputDecorationTheme(
            labelStyle: TextStyle(color: Colors.black),
            floatingLabelStyle: TextStyle(color: Colors.blue),
          ),
        ),
        child: child,
      );
    }

    return Stack(
    children: [
      Scaffold(
      body: Padding(
        padding: const EdgeInsets.symmetric(vertical: 100, horizontal: 30),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back Icon
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.arrow_back),
              ),
              const SizedBox(height: 20),

              // Logo
              Image.asset(
                'assets/Lagoslogo.png',
                width: 150,
                height: 200,
                fit: BoxFit.cover,
              ),
              const SizedBox(height: 20),

              // Title
              const Text(
                'Register to your portal',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
              ),
              const SizedBox(height: 5),
              const Text('Create an account'),
              const SizedBox(height: 30),

              // Email
              const Text('Mail'),
              const SizedBox(height: 6),
              themedWidget(
                child: TextField(
                  controller: nameController,
                  decoration: buildInputDecoration('Email'),
                ),
              ),
              const SizedBox(height: 20),

              // Department Dropdown
              const Text('Department'),
              const SizedBox(height: 6),
              themedWidget(
                child: DropdownButtonFormField2<String>(
                  isExpanded: true,
                  decoration: buildInputDecoration('Select Department'),
                  dropdownStyleData: const DropdownStyleData(
                    width: 220, // controls the popup width
                    padding: EdgeInsets.symmetric(horizontal: 8),
                  ),
                  value: selectedDepartment.value,
                  items: departmentList.map((dept) {
                    return DropdownMenuItem<String>(
                      value: dept,
                      child: Text(dept),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) selectedDepartment.value = value;
                  },
                ),
              ),
              const SizedBox(height: 20),

              // Role Dropdown
              const Text('Role'),
              const SizedBox(height: 6),
              themedWidget(
                child: DropdownButtonFormField2<String>(
                  isExpanded: true,
                  decoration: buildInputDecoration('Select Role'),
                  dropdownStyleData: const DropdownStyleData(
                    width: 220, // controls the popup width
                    padding: EdgeInsets.symmetric(horizontal: 8),
                  ),
                  value: selectedRole.value,
                  items: rolesList.map((role) {
                    return DropdownMenuItem<String>(
                      value: role,
                      child: Text(role),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) selectedRole.value = value;
                  },
                ),
              ),
              const SizedBox(height: 20),
              // Password
              const Text('Password'),
              SizedBox(height: 6),
              themedWidget(
                child: TextFormField(
                  controller: passwordController,
                  obscureText: obscurePassword.value,
                  decoration: buildInputDecoration('Password').copyWith(
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscurePassword.value
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        obscurePassword.value = !obscurePassword.value;
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Confirm Password
              const Text('Confirm Password'),
              SizedBox(height: 6),
              themedWidget(
                child: TextFormField(
                  controller: confirmPasswordController,
                  obscureText: obscureConfirmPassword.value,
                  decoration: buildInputDecoration('Confirm Password').copyWith(
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureConfirmPassword.value
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        obscureConfirmPassword.value =
                        !obscureConfirmPassword.value;
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              // Register Button
              Reusablecard(
                text: 'Register',
                onPressed: () async {
                  final password = passwordController.text;
                  final confirmPassword = confirmPasswordController.text;

                  if (password != confirmPassword) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Passwords do not match!')),
                    );
                    return;
                  }

                  loading.value = true;

                  final success = await registerUser(password);

                  loading.value = false;

                  if (success) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const Login()),
                    );
                  }
                },

              ),
            ],
          ),
        ),
      ),
    ),
    if (loading.value)
    Container(
    color: Colors.black.withOpacity(0.3),
    child: const Center(
    child: CircularProgressIndicator(),

    ))]


    );
  }
}
