import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/ui/ui/widgets/input_fild.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'models/project.dart';
import 'models/projecttask.dart';

class AddProjectPage extends StatefulWidget {
  @override
  _AddProjectPageState createState() => _AddProjectPageState();
}

class _AddProjectPageState extends State<AddProjectPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  DateTime? dueDate;

  int progress = 0;

  void _selectDate(BuildContext context) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        dueDate = picked;
        _dateController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: GestureDetector(
          onTap: () {
            Get.back();
          },
          child: Icon(Icons.arrow_back, color: Colors.white),
        ),
      ),
      body: Container(
        padding: EdgeInsets.only(left: 30, right: 30),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Add Project",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 10),
              InputField(
                controller: _titleController,
                title: "Title",
                hint: "Enter your project title",
              ),
              InputField(
                controller: _noteController,
                title: "Note",
                hint: "Enter your project notes",
              ),
              InputField(
                controller: _dateController,
                title: "Date",
                hint: DateFormat.yMd().format(_selectedDate),
                widget: IconButton(
                  icon: Icon(
                    Icons.calendar_today,
                    color: const Color.fromRGBO(255, 255, 255, 0.667),
                  ),
                  onPressed: () => _selectDate(context),
                ),
              ),
              SizedBox(height: 35),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (_titleController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Please enter a project title")),
                      );
                      return;
                    }
                    if (dueDate == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Please select a due date")),
                      );
                      return;
                    }

                    Project newProject = Project(
                      id: '', // أو null إذا معرف في الـclass
                      title: _titleController.text,
                      description: _noteController.text,
                      tasks: [],
                      dueDate: dueDate!,
                    );

                    final uid = FirebaseAuth.instance.currentUser!.uid;
                    final docRef = await FirebaseFirestore.instance
                        .collection('users')
                        .doc(uid)
                        .collection('projects')
                        .add(newProject.toMap());
                    newProject.id = docRef.id;

                    Navigator.pop(context, newProject);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF1B797E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 20),
                  ),
                  child: Text("Add Project", style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
