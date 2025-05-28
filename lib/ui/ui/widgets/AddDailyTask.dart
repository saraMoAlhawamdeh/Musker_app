import 'package:flutter/material.dart';
import 'package:flutter_application_3/ui/ui/widgets/input_fild.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class AddtaskpageNew extends StatefulWidget {
  AddtaskpageNew({Key? key}) : super(key: key);

  @override
  State<AddtaskpageNew> createState() => _AddtaskpageNewState();
}

class _AddtaskpageNewState extends State<AddtaskpageNew> {
  DateTime? dueDate;
  TimeOfDay time = TimeOfDay(hour: 00, minute: 00);

  TextEditingController title = TextEditingController();
  TextEditingController note = TextEditingController();
  TextEditingController date = TextEditingController();
  TextEditingController start_time = TextEditingController();
  TextEditingController end_time = TextEditingController();

  TimeOfDay _parseTime(String timeString) {
    final format = DateFormat.jm(); //  مثل 5:08 PM
    final dateTime = format.parse(timeString);
    return TimeOfDay.fromDateTime(dateTime);
  }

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
        date.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  void _selecttime(
    BuildContext context,
    TextEditingController controller,
  ) async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: 00, minute: 00),
    );
    if (picked != null) {
      setState(() {
        controller.text = picked.format(context);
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
                "Add Task",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 20),
              InputField(
                controller: title,
                title: "Title",
                hint: "Enter your task title",
              ),
              InputField(
                controller: note,
                title: "Note",
                hint: "Enter your task notes",
              ),
              InputField(
                controller: date,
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
              Row(
                children: [
                  Expanded(
                    child: InputField(
                      controller: start_time,
                      title: "Start Time",
                      hint: "start time",
                      widget: IconButton(
                        icon: Icon(
                          Icons.timelapse_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () => _selecttime(context, start_time),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: InputField(
                      controller: end_time,
                      title: "End Time",
                      hint: "end time",
                      widget: IconButton(
                        icon: Icon(
                          Icons.timelapse_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () => _selecttime(context, end_time),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 35),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context, {
                      "title": title.text,
                      "note": note.text,
                      "date": date.text,
                      "stime": start_time.text,
                      "etime": end_time.text,
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF1B797E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 20),
                  ),
                  child: Text("Add Task", style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
