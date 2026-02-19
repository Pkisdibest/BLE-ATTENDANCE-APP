import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:excel/excel.dart' as ex;

class TeacherScreen extends StatefulWidget {
  const TeacherScreen({super.key});
  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  // YOUR WORKING SYSTUM ENGINE
  final DatabaseReference _dbRef = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: "https://attendanceapp-a72d9-default-rtdb.asia-southeast1.firebasedatabase.app/",
  ).ref("attendance");

  final TextEditingController _controller = TextEditingController();
  String status = "Ready";

  void uploadData() async {
    if (_controller.text.isEmpty) return;
    setState(() => status = "Syncing...");
    try {
      String date = DateTime.now().toString().split(' ')[0];
      await _dbRef.child(date).child(_controller.text).set(true);
      setState(() => status = "✅ Roll ${_controller.text} Logged");
      _controller.clear();
    } catch (e) {
      setState(() => status = "❌ Error: $e");
    }
  }

  void exportExcel() async {
    setState(() => status = "Generating...");
    try {
      // 1. Add 'ex.' before Excel
      var excel = ex.Excel.createExcel();

      // 2. Add 'ex.' before Sheet
      ex.Sheet sheet = excel['Sheet1'];

      // 3. Add 'ex.' before TextCellValue
      sheet.appendRow([ex.TextCellValue('Roll No'), ex.TextCellValue('Date')]);

      DataSnapshot snap = await _dbRef.get();
      if (snap.exists) {
        Map data = snap.value as Map;
        data.forEach((date, students) {
          (students as Map).forEach((roll, val) {
            // 4. Add 'ex.' here too
            sheet.appendRow([ex.TextCellValue(roll.toString()), ex.TextCellValue(date.toString())]);
          });
        });
      }

      var bytes = excel.save();
      var dir = await getTemporaryDirectory();
      File f = File("${dir.path}/attendance.xlsx");
      await f.writeAsBytes(bytes!);
      await Share.shareXFiles([XFile(f.path)], text: 'Attendance Report');
      setState(() => status = "✅ Exported");
    } catch (e) {
      setState(() => status = "❌ Export Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("TEACHER CONSOLE", style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.ios_share, color: Colors.blueAccent), onPressed: exportExcel),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Glass-morphism Status Card
            // Remove 'const' from the start of this Container if it's there!
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(15),
                // Change 'Border.all' to 'Border.fromBorderSide' to force the UI library
                border: BoxBorder.all(color: Colors.white10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Status:", style: TextStyle(color: Colors.grey)),
                  Text(
                      status,
                      style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            TextField(
              controller: _controller,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white.withOpacity(0.05),
                hintText: "Enter Student Roll No",
                hintStyle: const TextStyle(color: Colors.grey),
                prefixIcon: const Icon(Icons.person_add, color: Colors.blueAccent),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: uploadData,
                child: const Text("LOG TO CLOUD", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}