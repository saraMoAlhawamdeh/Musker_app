import 'package:date_picker_timeline/date_picker_widget.dart';
import 'package:flutter/material.dart';

class Datepicker extends StatefulWidget {
  final Function(DateTime) onDateChange;

  const Datepicker({super.key, required this.onDateChange});
  @override
  State<Datepicker> createState() => _DatepickerState();
}

class _DatepickerState extends State<Datepicker> {
  @override
  DateTime _selectedDate = DateTime.now();

  Widget build(BuildContext context) {
    return
    /// Date Picker
    Container(
      height: 80,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 253, 186, 53),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DatePicker(
        DateTime.now(),
        initialSelectedDate: DateTime.now(),
        selectionColor: const Color.fromARGB(255, 253, 147, 26),
        dateTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        dayTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
        monthTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
        onDateChange: (date) {
          setState(() {
            _selectedDate = date;
          });
          widget.onDateChange(date);
        },
      ),
    );
  }
}
