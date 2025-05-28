import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/models/task.dart';

class TimeLine extends StatefulWidget {
  final Task task;
  final VoidCallback? onDelete;

  const TimeLine(this.task, {super.key, this.onDelete});

  @override
  State<TimeLine> createState() => _TimeLineState();
}

class _TimeLineState extends State<TimeLine> {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  void _toggleDone() async {
    setState(() {
      widget.task.done = !widget.task.done;
    });
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tasks')
          .doc(widget.task.id)
          .update({'done': widget.task.done == true});
;
      print("Task updated successfully");
    } catch (e) {
      print("Error updating task: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            IconButton(
              padding: EdgeInsets.zero,
              icon:
                  widget.task.done
                      ? Icon(Icons.circle, color: Colors.amber)
                      : Icon(Icons.circle_outlined, color: Colors.amber),
              iconSize: 35,
              onPressed: _toggleDone,
            ),
            Container(
              color:
                  widget.task.done
                      ? Colors.amber
                      : const Color.fromARGB(174, 255, 255, 255),
              height: 25,
              width: 3,
            ),
          ],
        ),
        Container(
          width: 45,
          child: Padding(
            padding: const EdgeInsets.only(top:5.0),
            child: Column(
              children: [
                Text(
                  widget.task.sTime?.format(context) ?? '--',
                  style: TextStyle(
                    color: const Color.fromARGB(158, 255, 255, 255),
                    fontSize: 9,
                  ),
                ),
                Text(
                  "--",
                  style: TextStyle(
                    color: const Color.fromARGB(158, 255, 255, 255),
                    fontSize: 9,
                  ),
                ),
                Text(
                  widget.task.eTime?.format(context) ?? '--',
                  style: TextStyle(
                    color: const Color.fromARGB(158, 255, 255, 255),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 5),
        Flexible(
          child: Container(
            width: double.infinity,
            height: 50,
            decoration: BoxDecoration(
              color:
                  widget.task.done
                      ? const Color.fromARGB(100, 255, 213, 79)
                      : Color.fromARGB(201, 54, 69, 109),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: const EdgeInsets.only(left: 15, right: 3,top: 5,bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "${widget.task.title}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        "${widget.task.note}",
                        style: TextStyle(color: Colors.white, fontSize: 8),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.cancel_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: widget.onDelete,
                    padding: EdgeInsets.only(),
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
