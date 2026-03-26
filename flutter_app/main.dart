import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(SmartCampusApp());
}

class SmartCampusApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Campus Control',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
      ),
      home: BlockSelectionScreen(),
    );
  }
}
class BlockSelectionScreen extends StatelessWidget {
  final List<String> blocks = ['Yuga', 'Aizentrix', 'Mech', 'ECE', 'Civil'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Select Block')),
      body: ListView(
        padding: EdgeInsets.all(20),
        children: blocks.map((block) {
          return ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DepartmentSelectionScreen(block: block),
                ),
              );
            },
            child: Text(block),
          );
        }).toList(),
      ),
    );
  }
}
class DepartmentSelectionScreen extends StatelessWidget {
  final String block;

  DepartmentSelectionScreen({required this.block});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Block: $block')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => YearSelectionScreen(block: block, department: 'Classrooms'),
                  ),
                );
              },
              child: Text('Classrooms'),
            ),
          ],
        ),
      ),
    );
  }
}
class YearSelectionScreen extends StatelessWidget {
  final String block;
  final String department;

  YearSelectionScreen({required this.block, required this.department});

  final List<String> years = ['1st Year', '2nd Year', '3rd Year', '4th Year'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Department: $department')),
      body: ListView(
        padding: EdgeInsets.all(20),
        children: years.map((year) {
          return ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LightControlScreen(block: block, department: department, year: year),
                ),
              );
            },
            child: Text(year),
          );
        }).toList(),
      ),
    );
  }
}
class LightControlScreen extends StatefulWidget {
  final String block;
  final String department;
  final String year;

  LightControlScreen({required this.block, required this.department, required this.year});

  @override
  _LightControlScreenState createState() => _LightControlScreenState();
}

class _LightControlScreenState extends State<LightControlScreen> {
  String statusMessage = '';
  final String esp32IP = 'http://192.168.174.66'; // Replace with your ESP32 IP

  Future<void> controlLight(String action) async {
    setState(() => statusMessage = 'Sending command...');
    try {
      final response = await http.get(Uri.parse('$esp32IP/$action'));
      if (response.statusCode == 200) {
        setState(() => statusMessage = 'Light $action successful!');
      } else {
        setState(() => statusMessage = 'Error sending command.');
      }
    } catch (e) {
      setState(() => statusMessage = 'ESP32 not reachable.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.block} - ${widget.year}')),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Control Light:', style: TextStyle(fontSize: 22)),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => controlLight('on'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: Text('Turn ON'),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => controlLight('off'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text('Turn OFF'),
            ),
            SizedBox(height: 20),
            Text(statusMessage, style: TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}