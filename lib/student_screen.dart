import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class StudentScreen extends StatefulWidget {
  const StudentScreen({super.key});
  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  // For now, let's set a hardcoded roll number
  String myRollNo = "101";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("STUDENT BEACON"), centerTitle: true, backgroundColor: Colors.transparent, elevation: 0),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Pulsing Radar UI
            Container(
              height: 220,
              width: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.blueAccent.withOpacity(0.2), blurRadius: 40, spreadRadius: 10)
                ],
                border: Border.all(color: Colors.blueAccent.withOpacity(0.5), width: 2),
              ),
              child: const Icon(Icons.sensors, size: 80, color: Colors.blueAccent),
            ),
            const SizedBox(height: 50),
            const Text("CURRENTLY BROADCASTING", style: TextStyle(color: Colors.grey, letterSpacing: 2)),
            Text(myRollNo, style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 20),
            const Text("Status: Active", style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40, vertical: 30),
              child: Text(
                "Keep this screen open and your Bluetooth ON for the teacher to record your attendance.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}