import 'package:flutter/material.dart';
import 'package:flutter_application_3/Providers/timer_provider.dart';
import 'package:get/get_connect/http/src/utils/utils.dart';
import 'package:provider/provider.dart';

class Timersetting extends StatelessWidget {
  const Timersetting({super.key});

  Widget buildSlider(
    String lable,
    double value,
    ValueChanged<double> onChanged,{
      double max = 60,
      String unit = 'min'
    }
  ){
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding:  const EdgeInsets.symmetric(horizontal: 16),
          child:Text('$lable: ${value.toInt()} ${unit}', style: TextStyle(color: Colors.white, fontSize: 18),),
        ),
        Slider(value: value, onChanged: onChanged, 
               min: 1 , max: max,
               divisions: (max - 1).toInt(),
               label:'${value.toInt()}',
               thumbColor:  Color.fromRGBO(68, 157, 161, 1),
               activeColor:   Color.fromRGBO(28, 130, 137, 1),
               
               )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final timer = Provider.of<TimerProvider>(context);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(color: Colors.white,),
        backgroundColor: const Color.fromARGB(0, 255, 193, 7),
        title: Text("Setting" , style:TextStyle(color: Colors.white, fontWeight: FontWeight.bold),),
        centerTitle: false,
      ),
      body: Column(
        children: [
          SizedBox(
            height: 20,
          ),
          buildSlider('Focus Time', (timer.focusTime ~/ 60).toDouble(), (val)
          {
           timer.setFocusTimer(val.toInt() * 60);
          },),
          buildSlider('Short Break', (timer.shortBreak ~/ 60).toDouble(), (val)
          {
           timer.setShortBreak(val.toInt() * 60);
          },),
          buildSlider('Long Break', (timer.longBreak ~/ 60).toDouble(), (val)
          {
           timer.setLongBreak(val.toInt() * 60);
          }),
          buildSlider('Intervals', (timer.intervals).toDouble(), (val)
          {
           timer.setIntervals(val.toInt());
          }, max: 6 , unit: "")
        ],
      ),
    );
  }
}