import 'package:flutter/material.dart';

class AddButton extends StatelessWidget {
  final String lable;
  final Function()? onTap;

  const AddButton({Key? Key ,  required this.lable , required this.onTap}) : super(key: Key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        height: 30,
       decoration:  BoxDecoration
        (
          borderRadius: BorderRadius.circular(5),
          color: const Color.fromARGB(255, 250, 180, 51),
        ),
        child: Center(
          child: Text(
            lable,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ),
      ),
    );
  }
}