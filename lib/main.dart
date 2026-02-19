import 'dart:io';
import 'package:flutter/material.dart'; // This provides the REAL UI Border
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

// This is the magic line. We tell Excel to keep its 'Border' away from us.
import 'package:excel/excel.dart' hide Border;

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

void main() async {
  // 1. Initialize the Flutter Engine
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Start Firebase (Must have 'await')
  await Firebase.initializeApp();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.blueAccent,
        scaffoldBackgroundColor: const Color(0xFF0A0E21),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueAccent,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      home: const LandingPage(),
    );
  }
}

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.bolt, size: 80, color: Colors.blueAccent),
            const SizedBox(height: 10),
            const Text("SYSTUM ATTENDANCE",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 2)),
            const SizedBox(height: 60),
            SizedBox(
              width: 250,
              child: ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const TeacherScreen())),
                child: const Text("TEACHER PORTAL"),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 250,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.blueAccent),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const StudentScreen())),
                child: const Text("STUDENT BEACON", style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- TEACHER SCREEN ---
class TeacherScreen extends StatefulWidget {
  const TeacherScreen({super.key});

  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  // Database Reference
  // Connecting directly to your Singapore Server
  final DatabaseReference _dbRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: 'https://attendanceapp-a72d9-default-rtdb.asia-southeast1.firebasedatabase.app'
  ).ref("attendance");
  final TextEditingController _controller = TextEditingController();

  List<String> detectedStudents = [];
  String status = "Idle";
  bool isScanning = false;

  // --- 1. BLE AUTO-SCANNING LOGIC ---
  void startAutoScan() async {
    if (await FlutterBluePlus.adapterState.first != BluetoothAdapterState.on) {
      setState(() => status = "Please turn on Bluetooth!");
      return;
    }

    setState(() {
      isScanning = true;
      status = "Scanning for Students...";
    });

    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));

    FlutterBluePlus.scanResults.listen((results) {
      for (ScanResult r in results) {
        // Look at the raw UUIDs instead of the blocked names
        for (var uuid in r.advertisementData.serviceUuids) {
          String uuidString = uuid.toString().toLowerCase();

          // If the UUID matches our school's secret prefix
          if (uuidString.startsWith("bf27730d-860a-4e09-889c-")) {

            // Slice off the last 12 characters (the padded roll number)
            String rollPart = uuidString.split('-').last;

            // Convert "000000000105" back into "105"
            String rollNo = int.parse(rollPart).toString();

            // Add it to the list and sync it!
            if (!detectedStudents.contains(rollNo)) {
              setState(() {
                detectedStudents = List.from(detectedStudents)..add(rollNo);
              });
              autoLogToFirebase(rollNo);
            }
          }
        }
      }
    });

    await FlutterBluePlus.isScanning.where((val) => val == false).first;
    setState(() {
      isScanning = false;
      status = "Scan Complete";
    });
  }

  // --- 2. FIREBASE LOGGING LOGIC ---
  void autoLogToFirebase(String roll) async {
    try {
      String date = DateTime.now().toString().split(' ')[0];
      await _dbRef.child(date).child(roll).set(true);
      setState(() => status = "✅ Cloud Synced: $roll");
    } catch (e) {
      setState(() => status = "❌ Firebase Error: $e");
    }
  }

  // --- 3. MANUAL ADD LOGIC ---
  void manualAdd() {
    String roll = _controller.text.trim();
    if (roll.isEmpty) return;

    if (!detectedStudents.contains(roll)) {
      setState(() {
        detectedStudents = List.from(detectedStudents)..add(roll);
        status = "Adding $roll to Cloud...";
      });
      autoLogToFirebase(roll);
    } else {
      setState(() => status = "Roll $roll is already logged!");
    }

    _controller.clear();
  }

  // --- 4. EXCEL EXPORT LOGIC ---
  void exportExcel() async {
    setState(() => status = "Generating Excel...");
    try {
      var excel = Excel.createExcel();
      Sheet sheet = excel['Sheet1'];
      sheet.appendRow([TextCellValue('Roll No'), TextCellValue('Date')]);

      DataSnapshot snap = await _dbRef.get();
      if (snap.exists) {
        // "Safe Cast" to prevent Firebase formatting crashes
        final data = Map<Object?, Object?>.from(snap.value as Map);

        data.forEach((dateKey, studentsVal) {
          final studentMap = Map<Object?, Object?>.from(studentsVal as Map);
          studentMap.forEach((rollKey, val) {
            sheet.appendRow([
              TextCellValue(rollKey.toString()),
              TextCellValue(dateKey.toString())
            ]);
          });
        });
      } else {
        setState(() => status = "⚠️ Database is empty!");
        return;
      }

      var bytes = excel.save();
      if (bytes == null) throw Exception("Excel generation returned null.");

      var dir = await getTemporaryDirectory();
      File f = File("${dir.path}/attendance.xlsx");
      await f.writeAsBytes(bytes);

      await Share.shareXFiles([XFile(f.path)], text: 'Systum Attendance Report');
      setState(() => status = "✅ Exported to Excel");
    } catch (e) {
      setState(() => status = "❌ Export Error: $e");
    }
  }

  // --- 5. UI BUILDER ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        title: const Text("TEACHER DASHBOARD", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded, color: Colors.greenAccent, size: 28),
            onPressed: exportExcel,
            tooltip: "Export to Excel",
          )
        ],
      ),
      body: Column(
        children: [
          // Glass-morphism Status Card
          Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Status:", style: TextStyle(color: Colors.grey)),
                Expanded(
                  child: Text(
                    status,
                    textAlign: TextAlign.right,
                    style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis, // Prevents long errors from breaking UI
                  ),
                ),
              ],
            ),
          ),

          // Manual Entry Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: "Manual Roll No",
                      labelStyle: const TextStyle(color: Colors.blueAccent),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.05),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15.0),
                          borderSide: BorderSide.none
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: manualAdd,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Auto-Scan Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ElevatedButton.icon(
              icon: Icon(isScanning ? Icons.sync : Icons.bluetooth_audio, color: Colors.white),
              label: Text(
                  isScanning ? "LISTENING..." : "START AUTO-SCAN",
                  style: const TextStyle(letterSpacing: 1.5, color: Colors.white)
              ),
              onPressed: isScanning ? null : startAutoScan,
              style: ElevatedButton.styleFrom(
                backgroundColor: isScanning ? Colors.blueGrey : Colors.indigoAccent,
                minimumSize: const Size(double.infinity, 60),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
          ),

          const Divider(color: Colors.white10, height: 40),

          // Live Detected List
          Expanded(
            child: detectedStudents.isEmpty
                ? const Center(child: Text("No students logged yet", style: TextStyle(color: Colors.white24)))
                : ListView.builder(
              itemCount: detectedStudents.length,
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.person, color: Colors.blueAccent),
                    title: Text("Roll Number: ${detectedStudents[index]}", style: const TextStyle(color: Colors.white)),
                    trailing: const Icon(Icons.check_circle, color: Colors.greenAccent),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// --- STUDENT SCREEN ---
class StudentScreen extends StatefulWidget {
  const StudentScreen({super.key});
  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  final TextEditingController _rollController = TextEditingController();
  bool isBroadcasting = false;

  // You will need to add flutter_ble_peripheral to your pubspec.yaml


  final FlutterBlePeripheral blePeripheral = FlutterBlePeripheral();

  void toggleBroadcast() async {
    // ... [keep your permission request code here] ...

    if (isBroadcasting) {
      await blePeripheral.stop();
      setState(() => isBroadcasting = false);
    } else {
      if (_rollController.text.isEmpty) return;

      // We pad the roll number with zeros so it perfectly fits the 12-character UUID requirement.
      // E.g., Roll "105" becomes "000000000105"
      String paddedRoll = _rollController.text.padLeft(12, '0');

      // The secret school UUID combined with the roll number!
      String customUuid = 'bf27730d-860a-4e09-889c-$paddedRoll';

      AdvertiseData advertiseData = AdvertiseData(
        serviceUuid: customUuid,
        // We completely delete localName. Android can't block what isn't there!
      );

      await blePeripheral.start(advertiseData: advertiseData);

      bool isAdvertising = await blePeripheral.isAdvertising;
      if (isAdvertising) {
        print("SYSTUM LIVE: Broadcasting hidden Roll Number!");
        setState(() => isBroadcasting = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("STUDENT BEACON"), backgroundColor: Colors.transparent),
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Pulsing Animation Logic
            Container(
              height: 180,
              width: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isBroadcasting ? Colors.blueAccent.withOpacity(0.1) : Colors.white.withOpacity(0.05),
                border: Border.all(
                  color: isBroadcasting ? Colors.blueAccent : Colors.white10,
                  width: 3,
                ),
                boxShadow: isBroadcasting
                    ? [BoxShadow(color: Colors.blueAccent.withOpacity(0.4), blurRadius: 30, spreadRadius: 5)]
                    : [],
              ),
              child: Icon(
                isBroadcasting ? Icons.sensors : Icons.sensors_off,
                size: 80,
                color: isBroadcasting ? Colors.blueAccent : Colors.grey,
              ),
            ),
            const SizedBox(height: 40),

            // Roll Number Input
            TextField(
              controller: _rollController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white, fontSize: 18),
              textAlign: TextAlign.center,
              enabled: !isBroadcasting, // Lock input while broadcasting
              decoration: InputDecoration(
                hintText: "Enter Your Roll No",
                hintStyle: const TextStyle(color: Colors.grey),
                filled: true,
                fillColor: Colors.white.withOpacity(0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 25),

            // Broadcast Button
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: toggleBroadcast,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isBroadcasting ? Colors.redAccent : Colors.blueAccent,
                ),
                child: Text(
                  isBroadcasting ? "STOP BROADCASTING" : "START BROADCASTING",
                  style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isBroadcasting ? "Signal Active: Roll ${_rollController.text}" : "Signal Offline",
              style: TextStyle(color: isBroadcasting ? Colors.greenAccent : Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}