import 'package:flutter/material.dart';
import 'package:flutter_application_3/login.dart';
import 'package:flutter_application_3/Providers/timer_provider.dart';
import 'package:flutter_application_3/timerSetting.dart';
import 'package:get/get_navigation/get_navigation.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:provider/provider.dart';

class Timer extends StatelessWidget {
  const Timer({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Opacity(
            opacity: 0.5,
            child: Container(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage("image/camp.png"),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          Positioned(
            //bottom: 260,
            //left: 48,
            child: Center(
              child: Container(
                width: 300,
                height: 270,
                decoration: BoxDecoration(
                  color: const Color.fromRGBO(21, 27, 59, 1), 
                  shape: BoxShape.circle, 
                ),
              ),
            ),
          ),
          Center(
            child: Consumer<TimerProvider>(
              builder:
                  (context, timer, child) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(timer.phase, style: TextStyle(color: Colors.white, fontSize: 30 ,fontWeight: FontWeight.bold)),
                      SizedBox(height: 20),
                      CircularPercentIndicator(
                        radius: 150,
                        circularStrokeCap: CircularStrokeCap.round,
                        lineWidth: 25,
                        percent: timer.progress,
                        center: Text(
                          timer.formattedTime,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 70,
                            height: 1,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        progressColor: const Color.fromARGB(255, 208, 153, 42),
                      ),
                      SizedBox(height: 20),
                      
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center ,
                        children: [
                          IconButton(
                            onPressed:timer.toggleTimer,
                            icon: Icon(timer.isRunning ? Icons.pause : Icons.play_arrow, size: 50, 
                            color:const Color.fromARGB(255, 255, 255, 255)),
                          ),
                          IconButton(onPressed: () {
                            Navigator.of(context).push(MaterialPageRoute(builder: (context) => Timersetting()));
                          }, icon: Icon(Icons.settings ,size: 40, 
                            color:const Color.fromARGB(255, 255, 255, 255)),)
                        ],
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
