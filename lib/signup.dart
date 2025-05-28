import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/login.dart';
import 'package:flutter_application_3/mainNav.dart';

class Signup extends StatefulWidget {
  Signup({super.key});

  State<Signup> createState() => _SignupState();
}

GlobalKey<FormState> formKey = GlobalKey();

class _SignupState extends State<Signup> {
  String? username;
  String? useremail;
  String? password;
  bool obscurePassword = true;
  String mass = "Hi";

  Future<void> signUp() async {
    try {
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: useremail!.trim(),
            password: password!.trim(),
          );
      await userCredential.user!.updateDisplayName(username);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({'username': username, 'email': useremail});
      await FirebaseFirestore.instance.collection('users').add({
        'name': username,
        'email': useremail,
        });
      setState(() {
        mass = "success ${userCredential.user?.email}";
      });
    } catch (e) {
      setState(() {
        mass = 'Error in SignUp $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: Container(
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
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Image(image: AssetImage("image/musker.png"), width: 200),
                Text(
                  "Create an account",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 30),
                Form(
                  key: formKey,
                  child: Column(
                    children: [
                      // Username field
                      SizedBox(
                        width: 250,
                        child: TextFormField(
                          style: TextStyle(color: Colors.white),
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: (value) {
                            if (value!.isEmpty)
                              return "Username can't be empty";
                            if (value.length < 4)
                              return "Username must be at least 4 characters";
                            return null;
                          },
                          onSaved: (newValue) {
                            username = newValue;
                          },
                          decoration: InputDecoration(
                            labelText: "Username",
                            prefixIcon: Icon(Icons.person, color: Colors.white),
                            labelStyle: TextStyle(color: Colors.white),
                            border: OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.grey),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 15),

                      // Email
                      SizedBox(
                        width: 250,
                        child: TextFormField(
                          style: TextStyle(color: Colors.white),
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: (value) {
                            if (value!.isEmpty) return "Email can't be empty";
                            if (!RegExp(
                              r"^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$",
                            ).hasMatch(value)) {
                              return "Please enter a valid email";
                            }
                            return null;
                          },
                          onSaved: (newValue) => useremail = newValue,
                          decoration: InputDecoration(
                            labelText: "Email",
                            prefixIcon: Icon(Icons.email, color: Colors.white),
                            labelStyle: TextStyle(color: Colors.white),
                            border: OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.grey),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 15),

                      // Password
                      SizedBox(
                        width: 250,
                        child: TextFormField(
                          obscureText: obscurePassword,
                          style: TextStyle(color: Colors.white),
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: (value) {
                            if (value!.isEmpty)
                              return "Password can't be empty";
                            if (value.length < 8)
                              return "Password must be at least 8 characters";
                            if (!RegExp(r'[A-Z]').hasMatch(value))
                              return "Include at least one uppercase letter";
                            if (!RegExp(r'[0-9]').hasMatch(value))
                              return "Include at least one number";
                            if (!RegExp(r'[!@#\$&*~]').hasMatch(value))
                              return "Include at least one special character";
                            return null;
                          },
                          onSaved: (newValue) => password = newValue,
                          decoration: InputDecoration(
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
                                color: Colors.white,
                              ),
                              onPressed: () {
                                setState(() {
                                  obscurePassword = !obscurePassword;
                                });
                              },
                            ),
                            labelStyle: TextStyle(color: Colors.white),
                            border: OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.grey),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      formKey.currentState!.save();
                      await signUp();
                      if (mounted && mass.startsWith("success")) {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (context) => Nav()),
                        );
                      } else {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(mass)));
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF1B797E),
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 80, vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text("Create account"),
                ),
                SizedBox(height: 30),
                Text(
                  "Have an account?",
                  style: TextStyle(color: Colors.white70),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (context) => Login()),
                    );
                  },
                  child: Text("Sign in", style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
