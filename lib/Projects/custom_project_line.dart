import 'package:flutter/material.dart';
import 'package:flutter_application_3/models/projecttask.dart';

class subTask extends StatefulWidget {

  final ProjectTask sub_task;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  const subTask({required this.sub_task, required this.onToggle, super.key, required this.onDelete});



  @override
  State<subTask> createState() => _subTaskState();
}

class _subTaskState extends State<subTask> {
  @override
   Widget build(BuildContext context) {
    return Container(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                icon:
                    widget.sub_task.done
                        ? Icon(Icons.circle, color: Color(0xFFF3B312))
                        : Icon(Icons.circle_outlined, color: Color(0xFFF3B312)),
                iconSize: 35,
                onPressed: () {
                  setState(() {
                    widget.sub_task.done = !widget.sub_task.done;
                  });
                  widget.onToggle();
                },
              ),
              Container(
                color:
                    widget.sub_task.done
                        ? Color(0xFFF3B312)
                        : const Color.fromARGB(174, 255, 255, 255),
                height: 20,
                width: 3,
              ),
            ],
          ),
         
          SizedBox(width: 5),
          Flexible(
            child: Container(
              height: 53,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color.fromARGB(30, 255, 255, 255),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 15, right: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            "${widget.sub_task.name}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.white,
                            size: 16,
                          ),
                         onPressed: widget.onDelete,
                          padding: EdgeInsets.only(top: 3),
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),

                    const SizedBox(height: 5),
    
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}