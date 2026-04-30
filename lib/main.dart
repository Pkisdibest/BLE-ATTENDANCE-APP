import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:convert';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Axis',
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.blueAccent,
        scaffoldBackgroundColor: const Color(0xFF0A0E21),
        appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white10,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          labelStyle: const TextStyle(color: Colors.white70),
        ),
      ),
      home: const LoginScreen(),
    );
  }
}

// ==========================================
// 1. LOGIN SCREEN
// ==========================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  String _selectedRole = 'Student';

  final DatabaseReference _dbRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: 'https://attendanceapp-a72d9-default-rtdb.asia-southeast1.firebasedatabase.app'
  ).ref("users");

  void _login() async {
    String user = _userController.text.trim();
    String pass = _passController.text.trim();

    if (user.isEmpty || pass.isEmpty) {
      _showSnack("❌ Enter Username & Password", Colors.orange);
      return;
    }

    // MASTER ADMIN
    if (_selectedRole == 'Admin' && user == 'admin' && pass == 'systum') {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const AdminScreen()));
      return;
    }

    _showSnack("🔄 Verifying Credentials...", Colors.blueAccent);

    try {
      final snapshot = await _dbRef.child(_selectedRole).child(user).get();

      if (snapshot.exists) {
        final data = Map<String, dynamic>.from(snapshot.value as Map);
        if (data['password'] == pass) {
          _showSnack("✅ Access Granted!", Colors.green);
          if (_selectedRole == 'Teacher') {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => TeacherScreen(teacherId: user)));
          } else if (_selectedRole == 'Student') {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => StudentScreen(rollNo: user)));
          }
        } else {
          _showSnack("❌ Access Denied: Invalid Password", Colors.redAccent);
        }
      } else {
        _showSnack("❌ Agent '$user' not found in database", Colors.redAccent);
      }
    } catch (e) {
      _showSnack("❌ System Error: $e", Colors.red);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
        )
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Deep tactical slate
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 50),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // --- LOGO WITH GLOW EFFECT ---
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF1E293B),
                  boxShadow: [
                    BoxShadow(color: Colors.cyanAccent.withOpacity(0.2), blurRadius: 40, spreadRadius: 10),
                  ],
                  border: Border.all(color: Colors.cyanAccent.withOpacity(0.5), width: 2),
                ),
                child: Image.asset(
                  'assets/German_Cross.svg.png',
                  height: 90,
                ),
              ),
              const SizedBox(height: 30),

              // --- TITLE ---
              const Text(
                  "AXIS",
                  style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold, letterSpacing: 4)
              ),
              const SizedBox(height: 5),
              const Text(
                  "SECURE LOGIN PORTAL",
                  style: TextStyle(color: Colors.cyanAccent, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2)
              ),
              const SizedBox(height: 40),

              // --- ROLE SELECTOR ---
              DropdownButtonFormField<String>(
                value: _selectedRole,
                dropdownColor: const Color(0xFF1E293B),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                items: ['Admin', 'Teacher', 'Student'].map((role) => DropdownMenuItem(value: role, child: Text(role))).toList(),
                onChanged: (val) => setState(() => _selectedRole = val!),
                decoration: InputDecoration(
                  labelText: "Authorization Level",
                  labelStyle: const TextStyle(color: Colors.cyanAccent),
                  prefixIcon: const Icon(Icons.shield_outlined, color: Colors.cyanAccent),
                  filled: true,
                  fillColor: const Color(0xFF1E293B),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.cyanAccent)),
                ),
              ),
              const SizedBox(height: 20),

              // --- USERNAME INPUT ---
              TextField(
                  controller: _userController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Agent ID / Roll No",
                    labelStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon: const Icon(Icons.person_outline, color: Colors.grey),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.cyanAccent)),
                  )
              ),
              const SizedBox(height: 20),

              // --- PASSWORD INPUT ---
              TextField(
                  controller: _passController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Security Passcode",
                    labelStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon: const Icon(Icons.lock_outline, color: Colors.grey),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.cyanAccent)),
                  )
              ),
              const SizedBox(height: 40),

              // --- SYSTUM BUTTON ---
              SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.cyanAccent.withOpacity(0.1),
                      foregroundColor: Colors.cyanAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Colors.cyanAccent, width: 2),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      "INITIALIZE SYSTUM",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 2),
                    ),
                  )
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 2. ADMIN SCREEN (Create Users & Assign Schedules)
// ==========================================
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Provisioning Controllers
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  String _roleToCreate = "Teacher";

  // Directive Controllers
  final _schedTeacherIdController = TextEditingController();
  final _schedSubjectController = TextEditingController();
  final _schedRoomController = TextEditingController();
  final _schedTimeController = TextEditingController();
  String _schedDay = "Monday";

  final DatabaseReference _dbRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: 'https://attendanceapp-a72d9-default-rtdb.asia-southeast1.firebasedatabase.app'
  ).ref();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: color,
            behavior: SnackBarBehavior.floating
        )
    );
  }

  void _createUser() async {
    String user = _usernameController.text.trim();
    String pass = _passwordController.text.trim();

    if (user.isEmpty || pass.isEmpty) {
      _showSnack("❌ Fill all fields", Colors.orange);
      return;
    }

    await _dbRef.child("users").child(_roleToCreate).child(user).set({
      "password": pass,
      "created_at": DateTime.now().toString()
    });

    _showSnack("✅ Agent Provisioned", Colors.green);
    _usernameController.clear();
    _passwordController.clear();
    FocusScope.of(context).unfocus();
  }

  void _assignSchedule() async {
    String teacherId = _schedTeacherIdController.text.trim();
    String subject = _schedSubjectController.text.trim();
    String room = _schedRoomController.text.trim();
    String time = _schedTimeController.text.trim();

    if (teacherId.isEmpty || subject.isEmpty || room.isEmpty || time.isEmpty) {
      _showSnack("❌ Incomplete directive parameters", Colors.orange);
      return;
    }

    await _dbRef.child("schedules").child(teacherId).push().set({
      "subject": subject,
      "room": room,
      "day": _schedDay,
      "time": time,
    });

    _showSnack("✅ Schedule Deployed for $teacherId", Colors.green);
    _schedSubjectController.clear();
    _schedRoomController.clear();
    _schedTimeController.clear();
    FocusScope.of(context).unfocus();
  }

  void _deleteUser(String userId, String role) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text("PURGE AGENT?", style: TextStyle(color: Colors.redAccent)),
        content: Text("Permanently remove $userId ($role)?", style: const TextStyle(color: Colors.white)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("CANCEL", style: TextStyle(color: Colors.grey))
          ),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("PURGE", style: TextStyle(color: Colors.redAccent))
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      await _dbRef.child("users").child(role).child(userId).remove();
      // Cascade delete: wipe their schedule if they are a teacher
      if (role == "Teacher") {
        await _dbRef.child("schedules").child(userId).remove();
      }
      _showSnack("Agent $userId purged", Colors.orange);
    }
  }

  InputDecoration _tacticalDecoration(String label, IconData icon, Color glowColor) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[400]),
      prefixIcon: Icon(icon, color: glowColor.withOpacity(0.7)),
      filled: true,
      fillColor: const Color(0xFF1E293B),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none
      ),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: glowColor)
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 10,
        title: const Text(
            "MASTER CONTROL",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 2)
        ),
        actions: [
          IconButton(
              icon: const Icon(Icons.power_settings_new, color: Colors.redAccent),
              onPressed: () => Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (c) => const LoginScreen()),
                      (r) => false
              )
          )
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.cyanAccent,
          labelColor: Colors.cyanAccent,
          unselectedLabelColor: Colors.grey,
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          tabs: const [
            Tab(icon: Icon(Icons.person_add), text: "PROVISION"),
            Tab(icon: Icon(Icons.route), text: "DIRECTIVES"),
            Tab(icon: Icon(Icons.group_remove), text: "ROSTER")
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ==========================================
          // TAB 1: PROVISION
          // ==========================================
          SingleChildScrollView(
            padding: const EdgeInsets.all(30),
            child: Column(
              children: [
                const Icon(Icons.admin_panel_settings, size: 60, color: Colors.cyanAccent),
                const SizedBox(height: 20),

                TextField(
                    controller: _usernameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _tacticalDecoration("Agent ID", Icons.badge, Colors.cyanAccent)
                ),
                const SizedBox(height: 20),

                TextField(
                    controller: _passwordController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _tacticalDecoration("Passcode", Icons.key, Colors.cyanAccent)
                ),
                const SizedBox(height: 20),

                DropdownButtonFormField<String>(
                  value: _roleToCreate,
                  dropdownColor: const Color(0xFF1E293B),
                  style: const TextStyle(color: Colors.white),
                  items: ['Teacher', 'Student'].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                  onChanged: (val) => setState(() => _roleToCreate = val!),
                  decoration: _tacticalDecoration("Role", Icons.security, Colors.cyanAccent),
                ),
                const SizedBox(height: 40),

                SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                        onPressed: _createUser,
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.cyanAccent.withOpacity(0.1),
                            foregroundColor: Colors.cyanAccent,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: Colors.cyanAccent, width: 2)
                            )
                        ),
                        child: const Text("AUTHORIZE AGENT", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2))
                    )
                ),
              ],
            ),
          ),

          // ==========================================
          // TAB 2: DIRECTIVES
          // ==========================================
          SingleChildScrollView(
            padding: const EdgeInsets.all(30),
            child: Column(
              children: [
                const Icon(Icons.route, size: 60, color: Colors.orangeAccent),
                const SizedBox(height: 20),

                TextField(
                    controller: _schedTeacherIdController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _tacticalDecoration("Teacher ID", Icons.person_search, Colors.orangeAccent)
                ),
                const SizedBox(height: 15),

                TextField(
                    controller: _schedSubjectController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _tacticalDecoration("Subject Designation", Icons.menu_book, Colors.orangeAccent)
                ),
                const SizedBox(height: 15),

                TextField(
                    controller: _schedRoomController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _tacticalDecoration("Class / Room (e.g. CSCE-1)", Icons.meeting_room, Colors.orangeAccent)
                ),
                const SizedBox(height: 15),

                DropdownButtonFormField<String>(
                  value: _schedDay,
                  dropdownColor: const Color(0xFF1E293B),
                  style: const TextStyle(color: Colors.white),
                  items: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'].map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                  onChanged: (val) => setState(() => _schedDay = val!),
                  decoration: _tacticalDecoration("Day", Icons.today, Colors.orangeAccent),
                ),
                const SizedBox(height: 15),

                TextField(
                    controller: _schedTimeController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _tacticalDecoration("Time Slot (10:00 AM)", Icons.access_time, Colors.orangeAccent)
                ),
                const SizedBox(height: 30),

                SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                        onPressed: _assignSchedule,
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orangeAccent.withOpacity(0.1),
                            foregroundColor: Colors.orangeAccent,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: Colors.orangeAccent, width: 2)
                            )
                        ),
                        child: const Text("DEPLOY SCHEDULE", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2))
                    )
                ),
              ],
            ),
          ),

          // ==========================================
          // TAB 3: ROSTER
          // ==========================================
          StreamBuilder(
            // The Broadcast fix to prevent tab crashing
            stream: _dbRef.child("users").onValue.asBroadcastStream(),
            builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
              if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                return const Center(child: Text("NO AGENTS", style: TextStyle(color: Colors.grey)));
              }

              Map data = snapshot.data!.snapshot.value as Map;
              List<Map<String, String>> allUsers = [];

              data.forEach((role, users) {
                if (users is Map) {
                  users.forEach((uid, details) {
                    allUsers.add({"uid": uid.toString(), "role": role.toString()});
                  });
                }
              });

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: allUsers.length,
                itemBuilder: (c, i) {
                  String uid = allUsers[i]['uid']!;
                  String role = allUsers[i]['role']!;
                  bool isT = role == "Teacher";

                  return Card(
                    color: const Color(0xFF1E293B),
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: isT ? Colors.cyanAccent.withOpacity(0.3) : Colors.transparent)
                    ),
                    child: ListTile(
                      leading: Icon(
                          isT ? Icons.security : Icons.person,
                          color: isT ? Colors.cyanAccent : Colors.grey[400]
                      ),
                      title: Text(uid, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: Text("Level: $role", style: TextStyle(color: Colors.grey[500])),
                      trailing: IconButton(
                          icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
                          onPressed: () => _deleteUser(uid, role)
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 3. TEACHER SCREEN (View Schedule + Scan)
// ==========================================
// ==========================================
// 3. TEACHER SCREEN (With Proxy Removal Tool)
// ==========================================
// ==========================================
// 3. TEACHER SCREEN (Private Attendance & Excel)
// ==========================================




class TeacherScreen extends StatefulWidget {
  final String teacherId;
  const TeacherScreen({super.key, required this.teacherId});

  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final DatabaseReference _dbRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(), databaseURL: "https://attendanceapp-a72d9-default-rtdb.asia-southeast1.firebasedatabase.app"
  ).ref();

  final TextEditingController _manualController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final FlutterBlePeripheral _blePeripheral = FlutterBlePeripheral();

  bool isBroadcasting = false;
  DateTime _selectedDate = DateTime.now();
  String get formattedDate => _selectedDate.toString().split(' ')[0];

  List<String> _assignedClasses = [];
  String? _selectedClass;
  bool _isCustomClass = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchAssignedClasses();
  }

  Map<dynamic, dynamic> _safeParseMap(dynamic rawData) {
    if (rawData == null) return {};
    if (rawData is Map) return rawData;
    if (rawData is List) return rawData.asMap();
    return {};
  }

  void _fetchAssignedClasses() {
    _dbRef.child("schedules").child(widget.teacherId).onValue.listen((event) {
      if (!event.snapshot.exists) return;

      Map data = _safeParseMap(event.snapshot.value);
      Set<String> uniqueDirectives = {};

      data.forEach((key, value) {
        if (value is Map && value.containsKey('subject')) {
          // THE UPGRADE: Combine Subject and Room into one string
          String subject = value['subject'].toString();
          String room = value.containsKey('room') ? value['room'].toString() : "TBD";
          uniqueDirectives.add("$subject - $room");
        }
      });

      if (mounted) {
        String oldClasses = _assignedClasses.join(",");
        String newClasses = uniqueDirectives.toList().join(",");

        if (oldClasses != newClasses) {
          setState(() {
            _assignedClasses = uniqueDirectives.toList();

            if (_selectedClass != "CUSTOM" && !_assignedClasses.contains(_selectedClass)) {
              _selectedClass = null;
            }

            if (_assignedClasses.isNotEmpty && _selectedClass == null) {
              _selectedClass = _assignedClasses.first;
              _subjectController.text = _selectedClass!;
              _isCustomClass = false;
            }
          });
        }
      }
    });
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)), backgroundColor: color, behavior: SnackBarBehavior.floating));
  }

  Future<void> _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2024), lastDate: DateTime.now(), builder: (context, child) => Theme(data: ThemeData.dark().copyWith(colorScheme: const ColorScheme.dark(primary: Colors.cyanAccent, surface: Color(0xFF1E1E2C))), child: child!));
    if (picked != null && picked != _selectedDate) setState(() => _selectedDate = picked);
  }

  void _generateExcel() async {
    String directive = _subjectController.text.trim();
    if (directive.isEmpty) { _showSnack("❌ Select Directive", Colors.orange); return; }
    try {
      DataSnapshot snap = await _dbRef.child("attendance").child(widget.teacherId).child(directive).child(formattedDate).get();
      if (!snap.exists) { _showSnack("❌ No records", Colors.orange); return; }

      var excel = Excel.createExcel(); Sheet sheet = excel['Sheet1'];
      sheet.appendRow([TextCellValue('Roll Number'), TextCellValue('Status'), TextCellValue('Date'), TextCellValue('Class Directive')]);

      Map data = _safeParseMap(snap.value);
      List<String> rolls = data.keys.map((k) => k.toString()).toList()..sort();

      for (var roll in rolls) {
        sheet.appendRow([TextCellValue(roll), TextCellValue('Present'), TextCellValue(formattedDate), TextCellValue(directive)]);
      }

      var bytes = excel.save(); var dir = await getTemporaryDirectory();
      // Safe file name parsing to prevent OS errors with weird characters
      String safeFileName = directive.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      File f = File("${dir.path}/Axis_${widget.teacherId}_${safeFileName}_$formattedDate.xlsx");

      await f.writeAsBytes(bytes!);
      await Share.shareXFiles([XFile(f.path)], text: 'Mission Report: $directive');
    } catch (e) { _showSnack("Error: $e", Colors.red); }
  }

  void toggleBroadcast() async {
    String directive = _subjectController.text.trim();
    try {
      if (isBroadcasting) {
        await _blePeripheral.stop(); await _dbRef.child("live_beacons").child(widget.teacherId).remove();
        setState(() => isBroadcasting = false);
      } else {
        if (directive.isEmpty) { _showSnack("❌ Enter Directive", Colors.orange); return; }
        if (await FlutterBluePlus.adapterState.first != BluetoothAdapterState.on) await FlutterBluePlus.turnOn();

        await _dbRef.child("live_beacons").child(widget.teacherId).set(directive);
        AdvertiseData data = AdvertiseData(serviceUuid: "bf27730d-886c-4828-b59f-c744f940713b", manufacturerId: 8888, manufacturerData: Uint8List.fromList(utf8.encode(widget.teacherId)), includeDeviceName: false);
        AdvertiseSettings settings = AdvertiseSettings(connectable: false, advertiseMode: AdvertiseMode.advertiseModeLowLatency, txPowerLevel: AdvertiseTxPower.advertiseTxPowerMedium);

        await _blePeripheral.start(advertiseData: data, advertiseSettings: settings);
        setState(() => isBroadcasting = true);
      }
    } catch (e) { _showSnack("Hardware Error", Colors.red); setState(() => isBroadcasting = false); }
  }

  void manualAdd() async {
    String roll = _manualController.text.trim();
    if (roll.isNotEmpty && _subjectController.text.isNotEmpty) {
      await _dbRef.child("attendance").child(widget.teacherId).child(_subjectController.text).child(formattedDate).child(roll).set(true);
      _manualController.clear(); _showSnack("✅ $roll Added", Colors.green);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isToday = formattedDate == DateTime.now().toString().split(' ')[0];

    List<DropdownMenuItem<String>> dropdownItems = _assignedClasses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList();
    dropdownItems.add(const DropdownMenuItem(value: "CUSTOM", child: Text("➕ Custom Directive")));
    String? safeSelectedClass = (_assignedClasses.contains(_selectedClass) || _selectedClass == "CUSTOM") ? _selectedClass : null;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B), elevation: 5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.redAccent),
          tooltip: "Secure Disconnect",
          onPressed: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (c) => const LoginScreen()), (route) => false),
        ),
        title: Text("COMMAND: ${widget.teacherId}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.calendar_month, color: Colors.cyanAccent), onPressed: () => _pickDate(context)),
          IconButton(icon: const Icon(Icons.download, color: Colors.cyanAccent), onPressed: _generateExcel),
        ],
        bottom: TabBar(
          controller: _tabController, indicatorColor: Colors.cyanAccent, labelColor: Colors.cyanAccent, unselectedLabelColor: Colors.grey,
          tabs: const [Tab(icon: Icon(Icons.radar), text: "THE HUB"), Tab(icon: Icon(Icons.view_timeline), text: "MY DIRECTIVES")],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ==========================================
          // TAB 1: THE HUB
          // ==========================================
          SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(gradient: LinearGradient(colors: isToday ? [Colors.cyanAccent.withOpacity(0.2), Colors.blue.withOpacity(0.05)] : [Colors.orange.withOpacity(0.2), Colors.deepOrange.withOpacity(0.05)])),
                  child: Text(isToday ? "LIVE SESSION: $formattedDate" : "ARCHIVE: $formattedDate", textAlign: TextAlign.center, style: TextStyle(color: isToday ? Colors.cyanAccent : Colors.orangeAccent, fontWeight: FontWeight.bold, letterSpacing: 2)),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      if (_assignedClasses.isNotEmpty)
                        DropdownButtonFormField<String>(
                          dropdownColor: const Color(0xFF1E293B),
                          value: safeSelectedClass,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(labelText: "Assigned Directive", labelStyle: TextStyle(color: Colors.cyanAccent), filled: true, fillColor: Color(0xFF1E293B)),
                          items: dropdownItems,
                          onChanged: (val) { setState(() { _selectedClass = val; _isCustomClass = val == "CUSTOM"; if (!_isCustomClass) _subjectController.text = val!; }); },
                        ),
                      if (_isCustomClass)
                        Padding(
                            padding: const EdgeInsets.only(top: 10),
                            // THE UPGRADE: Guide the user to type both Subject and Room if they go manual
                            child: TextField(controller: _subjectController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Subject & Room (e.g., Agile - CSCE 1)", labelStyle: TextStyle(color: Colors.cyanAccent), filled: true, fillColor: Color(0xFF1E293B)))
                        ),
                    ],
                  ),
                ),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(15), border: Border.all(color: isBroadcasting ? Colors.greenAccent : Colors.transparent)),
                  child: SwitchListTile(activeColor: Colors.greenAccent, title: const Text("BROADCAST BEACON", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), subtitle: Text(isBroadcasting ? "Routing: ${_subjectController.text}" : "Offline", style: const TextStyle(color: Colors.grey)), value: isBroadcasting, onChanged: isToday ? (v) => toggleBroadcast() : null),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(child: TextField(controller: _manualController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Manual Roll No", labelStyle: TextStyle(color: Colors.grey), filled: true, fillColor: Color(0xFF1E293B)))),
                      const SizedBox(width: 10), IconButton(icon: const Icon(Icons.add_circle, color: Colors.cyanAccent, size: 40), onPressed: manualAdd),
                    ],
                  ),
                ),
                const Text("SECURE DATA FEED", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, letterSpacing: 2)),
                SizedBox(
                  height: 300,
                  child: StreamBuilder(
                    stream: _dbRef.child("attendance").child(widget.teacherId).child(_subjectController.text.isEmpty ? "NONE" : _subjectController.text).child(formattedDate).onValue.asBroadcastStream(),
                    builder: (context, AsyncSnapshot<DatabaseEvent> snap) {
                      if (!snap.hasData || snap.data!.snapshot.value == null) return const Center(child: Text("Waiting for Agents...", style: TextStyle(color: Colors.grey)));
                      Map data = _safeParseMap(snap.data!.snapshot.value);
                      List rolls = data.keys.toList()..sort();
                      return ListView.builder(itemCount: rolls.length, itemBuilder: (c, i) => ListTile(leading: const Icon(Icons.verified, color: Colors.cyanAccent), title: Text("Agent: ${rolls[i]}", style: const TextStyle(color: Colors.white))));
                    },
                  ),
                ),
              ],
            ),
          ),

          // ==========================================
          // TAB 2: MY DIRECTIVES
          // ==========================================
          StreamBuilder(
            stream: _dbRef.child("schedules").child(widget.teacherId).onValue.asBroadcastStream(),
            builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
              if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                return const Center(child: Text("NO SCHEDULE DETECTED", style: TextStyle(color: Colors.grey, letterSpacing: 2)));
              }

              Map data = _safeParseMap(snapshot.data!.snapshot.value);
              List items = [];
              data.forEach((key, value) {
                if (value is Map) items.add(value);
              });

              if (items.isEmpty) return const Center(child: Text("NO VALID SCHEDULES DETECTED", style: TextStyle(color: Colors.grey, letterSpacing: 2)));

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                itemBuilder: (c, i) {
                  var schedule = items[i];
                  return Card(
                    color: const Color(0xFF1E293B), margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.orangeAccent.withOpacity(0.3))),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.orangeAccent.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.meeting_room, color: Colors.orangeAccent, size: 28)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(schedule['subject'] ?? "Unknown", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                const SizedBox(height: 4), Text("Class: ${schedule['room'] ?? 'TBD'}", style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4), Text("${schedule['day']} @ ${schedule['time']}", style: TextStyle(color: Colors.grey[400])),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
// ==========================================
// 4. STUDENT SCREEN
// ==========================================
class StudentScreen extends StatefulWidget {
  final String rollNo;
  const StudentScreen({super.key, required this.rollNo});

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  final DatabaseReference _dbRef = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: "https://attendanceapp-a72d9-default-rtdb.asia-southeast1.firebasedatabase.app",
  ).ref();

  List<String> detectedTeachers = [];
  bool isScanning = false;

  void startRadar() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.location, Permission.bluetoothScan, Permission.bluetoothConnect,
    ].request();

    if (!await Permission.location.serviceStatus.isEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Action Required: Turn on Physical GPS/Location!"), backgroundColor: Colors.orange));
      return;
    }

    if (await FlutterBluePlus.adapterState.first != BluetoothAdapterState.on) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Powering up Radar Hardware..."), backgroundColor: Colors.blue));
      try {
        await FlutterBluePlus.turnOn();
        await FlutterBluePlus.adapterState.where((state) => state == BluetoothAdapterState.on).first;
      } catch (e) {
        return;
      }
    }

    setState(() { detectedTeachers.clear(); isScanning = true; });
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));

    FlutterBluePlus.scanResults.listen((results) {
      for (ScanResult r in results) {
        String? uuid = r.advertisementData.serviceUuids.isNotEmpty ? r.advertisementData.serviceUuids.first.toString() : null;

        if (uuid != null && uuid.contains("bf27730d")) {
          if (r.advertisementData.manufacturerData.containsKey(8888)) {
            List<int> bytes = r.advertisementData.manufacturerData[8888]!;
            String tId = utf8.decode(bytes);
            if (!detectedTeachers.contains(tId)) setState(() => detectedTeachers.add(tId));
          }
        }
      }
    });

    await Future.delayed(const Duration(seconds: 15));
    if (mounted) setState(() => isScanning = false);
  }

  void checkIn(String teacherId) async {
    String today = DateTime.now().toString().split(' ')[0];

    try {
      _showSnack("Ping: Locating $teacherId's Session...", Colors.blueAccent);

      // THE ROUTER CHECK: Ask Firebase what subject the teacher is currently broadcasting
      DataSnapshot beaconSnap = await _dbRef.child("live_beacons").child(teacherId).get();

      if (beaconSnap.exists) {
        String activeSubject = beaconSnap.value.toString();

        // Write attendance to the highly specific subject folder
        await _dbRef.child("attendance")
            .child(teacherId)
            .child(activeSubject)
            .child(today)
            .child(widget.rollNo)
            .set(true)
            .timeout(const Duration(seconds: 5));

        _showSnack("✅ Verified! Logged into $activeSubject", Colors.green);
      } else {
        // The teacher is broadcasting Bluetooth, but forgot to hit the "Broadcast Beacon" toggle in their app!
        _showSnack("❌ Target teacher is not broadcasting an active subject session.", Colors.redAccent);
      }
    } catch (e) {
      _showSnack("Firebase Error: $e", Colors.red);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)), backgroundColor: color, behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.cyanAccent),
          onPressed: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (c) => const LoginScreen()), (r) => false),
        ),
        title: Text("RADAR: ${widget.rollNo}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          GestureDetector(
            onTap: isScanning ? null : startRadar,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 150, width: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isScanning ? Colors.cyanAccent.withOpacity(0.1) : const Color(0xFF1E293B),
                border: Border.all(color: isScanning ? Colors.cyanAccent : Colors.grey[800]!, width: 4),
                boxShadow: isScanning ? [const BoxShadow(color: Colors.cyanAccent, blurRadius: 30, spreadRadius: 5)] : [],
              ),
              child: Center(child: Icon(isScanning ? Icons.wifi_tethering : Icons.radar, size: 60, color: isScanning ? Colors.cyanAccent : Colors.grey)),
            ),
          ),
          const SizedBox(height: 20),
          Text(isScanning ? "SCANNING SECTOR..." : "TAP TO FIND CLASS", style: TextStyle(color: isScanning ? Colors.cyanAccent : Colors.grey, fontWeight: FontWeight.bold, letterSpacing: 2)),
          const SizedBox(height: 30),

          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(color: Color(0xFF1E293B), borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30))),
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 20, bottom: 10),
                    child: Text("ACTIVE SIGNALS", style: TextStyle(color: Colors.white54, letterSpacing: 2, fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    child: detectedTeachers.isEmpty
                        ? Center(child: Text(isScanning ? "Searching..." : "No classes in range", style: TextStyle(color: Colors.grey[600])))
                        : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: detectedTeachers.length,
                      itemBuilder: (c, i) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.cyanAccent.withOpacity(0.3))),
                        child: ListTile(
                          leading: const Icon(Icons.school, color: Colors.cyanAccent),
                          title: Text("Teacher: ${detectedTeachers[i]}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          trailing: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.cyanAccent, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                            onPressed: () => checkIn(detectedTeachers[i]),
                            child: const Text("CONNECT", style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                    ),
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