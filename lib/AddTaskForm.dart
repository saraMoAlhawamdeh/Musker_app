import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AddTaskForm extends StatefulWidget {
  final Function(String, DateTime) onAdd;
  const AddTaskForm({super.key, required this.onAdd});

  @override
  State<AddTaskForm> createState() => _AddTaskFormState();
}

class _AddTaskFormState extends State<AddTaskForm> {
  final TextEditingController _titleController = TextEditingController();
  DateTime? _selectedDate;

  void _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _titleController,
          style: TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: 'Task Title',
            labelStyle: TextStyle(color: Colors.white70),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.white30),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Color.fromRGBO(28, 130, 137, 1),),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Text(
              _selectedDate != null
                  ? "Start: ${DateFormat('dd/MM/yyyy').format(_selectedDate!)}"
                  : "No Start Date",
              style: TextStyle(color: Colors.white),
            ),
            Spacer(),
            IconButton(
              onPressed: _pickDate,
              icon: Icon(Icons.calendar_month, color: Colors.white,),
            )
          ],
        ),
        const SizedBox(height: 15),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Color.fromRGBO(28, 130, 137, 1),),
          onPressed: () {
            if (_titleController.text.trim().isNotEmpty && _selectedDate != null) {
              widget.onAdd(_titleController.text.trim(), _selectedDate!);
            }
          },
          child: const Text('Add Task',style: TextStyle(color: Colors.white),),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}
