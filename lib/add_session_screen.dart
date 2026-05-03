import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';
import 'api_service.dart';

class AddSessionScreen extends StatefulWidget {
  const AddSessionScreen({super.key});

  @override
  State<AddSessionScreen> createState() => _AddSessionScreenState();
}

class _AddSessionScreenState extends State<AddSessionScreen> {
  final TextEditingController _sessionNameController = TextEditingController();
  final TextEditingController _studentIdController   = TextEditingController();
  final TextEditingController _studentNameController = TextEditingController();

  final List<Map<String, String>> students = [];
  bool _isSaving = false;

  void _addStudent(String id, String name) {
    setState(() {
      students.add({'id': id, 'name': name});
    });
  }

  Future<void> _saveSession() async {
    final sessionName = _sessionNameController.text.trim();
    if (sessionName.isEmpty) return;

    setState(() => _isSaving = true);

    // Create session on server.
    // 'classroom' is used here because AddSession only builds a student roster
    // and immediately ends the session — no inference pipeline is started.
    final result = await ApiService.startSession(sessionName, 'classroom');

    if (result == null) {
      setState(() => _isSaving = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save session. Is the server running?')),
      );
      return;
    }

    final int sessionId = result['session_id'];

    // Save students to server
    if (students.isNotEmpty) {
      await ApiService.saveStudents(
        sessionId,
        students.map((s) => {'name': s['name']!, 'student_id': s['id']!}).toList(),
      );
    }

    // End session immediately since this is just adding to the list
    await ApiService.endSession();

    setState(() => _isSaving = false);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _sessionNameController.dispose();
    _studentIdController.dispose();
    _studentNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        backgroundColor: kAccentColor,
        elevation: 0,
        title: const Text(
          'ADD SESSION',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 22,
            letterSpacing: 1.5,
          ),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Name of Session:',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sessionNameController,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic),
                    decoration: InputDecoration(
                      hintText: 'Enter Name of Session',
                      hintStyle: const TextStyle(color: Colors.white70, fontStyle: FontStyle.italic),
                      filled: true,
                      fillColor: Colors.transparent,
                      enabledBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Colors.white, width: 1.5),
                          borderRadius: BorderRadius.circular(8)),
                      focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: kAccentColor, width: 2),
                          borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kAccentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _isSaving ? null : _saveSession,
                  child: _isSaving
                      ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Save'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text('List of Students Enrolled:',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Expanded(
              child: Scrollbar(
                thumbVisibility: true,
                child: ListView.separated(
                  itemCount: students.length,
                  separatorBuilder: (_, __) => Divider(
                      color: Colors.white.withOpacity(0.5), thickness: 1, height: 18),
                  itemBuilder: (context, index) {
                    final student = students[index];
                    return Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(student['name']!,
                                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                              Text(student['id']!,
                                  style: const TextStyle(color: Colors.white, fontSize: 14)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => setState(() => students.removeAt(index)),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text('Add Student:',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _studentNameController,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r"[^\d]+"))],
                    style: const TextStyle(color: Colors.white, fontStyle: FontStyle.italic),
                    decoration: InputDecoration(
                      hintText: 'Name',
                      hintStyle: const TextStyle(color: Colors.white70, fontStyle: FontStyle.italic),
                      filled: true,
                      fillColor: Colors.transparent,
                      enabledBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Colors.white, width: 1.5),
                          borderRadius: BorderRadius.circular(8)),
                      focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: kAccentColor, width: 2),
                          borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _studentIdController,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                      LengthLimitingTextInputFormatter(12),
                      _DashTextInputFormatter(),
                    ],
                    keyboardType: TextInputType.text,
                    style: const TextStyle(color: Colors.white, fontStyle: FontStyle.italic),
                    decoration: InputDecoration(
                      hintText: 'ID',
                      hintStyle: const TextStyle(color: Colors.white70, fontStyle: FontStyle.italic),
                      filled: true,
                      fillColor: Colors.transparent,
                      enabledBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Colors.white, width: 1.5),
                          borderRadius: BorderRadius.circular(8)),
                      focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: kAccentColor, width: 2),
                          borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kAccentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () {
                    final id   = _studentIdController.text.trim();
                    final name = _studentNameController.text.trim();
                    if (id.isNotEmpty && name.isNotEmpty) {
                      _addStudent(id, name);
                      _studentIdController.clear();
                      _studentNameController.clear();
                    }
                  },
                  child: const Text('Enter'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DashTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    String digits = newValue.text.replaceAll('-', '');
    StringBuffer buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      if ((i == 3 || i == 8 || i == 10) && i != digits.length - 1) buffer.write('-');
    }
    return TextEditingValue(
        text: buffer.toString(),
        selection: TextSelection.collapsed(offset: buffer.length));
  }
}