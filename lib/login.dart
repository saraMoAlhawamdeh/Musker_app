import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/main.dart';
import 'package:flutter_application_3/mainNav.dart';
import 'package:flutter_application_3/signup.dart';

class Login extends StatefulWidget {
  Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  String? username;
  String? pass;
  String mass = 'Na';
  GlobalKey<FormState> formKey = GlobalKey();

  bool obscurePassword = true;
  Future<void> signIn() async {
    try {
      final userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: username!.trim(),
            password: pass!.trim(),
          );
      if (mounted) {
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (context) => Nav()));
      }
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message ?? "An error occurred")));
    }
  }

  Future<void> resetPassword() async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: username!.trim(),
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Check your Email")));
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message ?? "An error occurred")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromRGBO(21, 27, 59, 1),
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: Stack(
        children: [
          Container(
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.fromARGB(255, 21, 27, 59),
                  Color.fromARGB(255, 21, 27, 59),
                  Color.fromARGB(255, 21, 27, 59),
                  Color.fromARGB(255, 13, 78, 82),
                ],
              ),
            ),
          ),
          // المحتوى الذي يمكن التمرير
          SingleChildScrollView(
            child: Container(
              padding: EdgeInsets.all(20), // يمكنك تعديل الهوامش حسب الحاجة
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image(image: AssetImage("image/musker.png"), width: 200),
                  SizedBox(height: 30),
                  Text(
                    "Welcome Back!",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "please sign in",
                    style: TextStyle(
                      color: const Color.fromARGB(129, 255, 255, 255),
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 30),
                  Form(
                    key: formKey,
                    child: Column(
                      children: [
                        Center(
                          child: Container(
                            width: 250,
                            child: TextFormField(
                              style: TextStyle(color: Colors.white),
                              autovalidateMode: AutovalidateMode.always,
                              validator: (value) {
                                if (value!.isEmpty)
                                  return "Username can't be empty";
                                if (value.length < 4)
                                  return "username must be at least 8 chars";
                              },
                              onSaved: (newValue) {
                                username = newValue;
                              },
                              decoration: InputDecoration(
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: Colors.white,
                                    width: 1.5,
                                  ),
                                ),
                                labelStyle: TextStyle(color: Colors.white),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.grey),
                                ),
                                labelText: "Username",
                                prefixIcon: Icon(
                                  Icons.person,
                                  color: Colors.white,
                                ),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 15),
                        Center(
                          child: Container(
                            width: 250,
                            child: TextFormField(
                              style: TextStyle(color: Colors.white),
                              autovalidateMode: AutovalidateMode.always,
                              validator: (value) {
                                if (value!.isEmpty)
                                  return "Password can't be empty";
                                if (value.length < 8) {
                                  return "Password must be at least 8 characters";
                                }
                                if (!RegExp(r'[A-Z]').hasMatch(value)) {
                                  return "Include at least one uppercase letter";
                                }
                                if (!RegExp(r'[0-9]').hasMatch(value)) {
                                  return "Include at least one number";
                                }
                                if (!RegExp(r'[!@#\$&*~]').hasMatch(value)) {
                                  return "Include at least one special character (!@#\$&*~)";
                                }
                                return null;
                              },
                              onSaved: (newValue) {
                                pass = newValue;
                              },
                              decoration: InputDecoration(
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: Colors.white,
                                    width: 1.5,
                                  ),
                                ),
                                labelStyle: TextStyle(color: Colors.white),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.grey),
                                ),
                                labelText: "Password",
                                prefixIcon: Icon(
                                  Icons.password,
                                  color: Colors.white,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    obscurePassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      obscurePassword = !obscurePassword;
                                    });
                                  },
                                ),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 10),
                      ],
                    ),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        formKey.currentState!.save(); 
                        resetPassword();
                      },
                      child: Text(
                        "forget password? ",
                        style: TextStyle(
                          color: const Color.fromARGB(130, 255, 255, 255),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 30),
                  Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        if (formKey.currentState!.validate()) {
                          formKey.currentState!.save();
                          await signIn(); // ننتقل فقط إذا تم بنجاح
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF1B797E),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 100,
                          vertical: 20,
                        ),
                      ),
                      child: Text("LOG IN"),
                    ),
                  ),
                  SizedBox(height: 30),
                  Text(
                    "Dont have an account?",
                    style: TextStyle(
                      color: const Color.fromARGB(116, 255, 255, 255),
                    ),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => Signup()),
                        );
                      },
                      child: Text(
                        "sign up ",
                        style: TextStyle(
                          color: const Color.fromARGB(255, 255, 255, 255),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
