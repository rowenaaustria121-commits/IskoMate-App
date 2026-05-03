import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';
import 'api_service.dart';

class EditSessionScreen extends StatefulWidget {
  final Map<String, dynamic> sessionData;
  final int sessionId;

  const EditSessionScreen({
    super.key,
    required this.sessionData,
    required this.sessionId,
  });

  @override
  State<EditSessionScreen> createState() => _EditSessionScreenState();
}

class _EditSessionScreenState extends State<EditSessionScreen> {
  late TextEditingController _nameController;
  final TextEditingController _studentNameController = TextEditingController();
  final TextEditingController _studentIdController   = TextEditingController();

  List<Map<String, String>> students = [];
  bool _isSaving   = false;
  bool _isLoading  = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.sessionData['name'] ?? '');
    _loadStudents();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _studentNameController.dispose();
    _studentIdController.dispose();
    super.dispose();
  }

  Future<void> _loadStudents() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getStudents(widget.sessionId);
    if (!mounted) return;
    setState(() {
      students = result.map((s) => {
        'name': s['name']?.toString() ?? '',
        'id':   s['student_id']?.toString() ?? '',
      }).toList();
      _isLoading = false;
    });
  }

  Future<void> _saveChanges() async {
    final newName = _nameController.text.trim();
    if (newName.isEmpty) return;

    setState(() => _isSaving = true);

    // Rename session
    await ApiService.renameSession(widget.sessionId, newName);

    // Save updated student list
    await ApiService.saveStudents(
      widget.sessionId,
      students.map((s) => {'name': s['name']!, 'student_id': s['id']!}).toList(),
    );

    setState(() => _isSaving = false);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        backgroundColor: kAccentColor,
        elevation: 0,
        title: const Text('EDIT SESSION',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22, letterSpacing: 1.5)),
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
                    controller: _nameController,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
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
                  onPressed: _isSaving ? null : _saveChanges,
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
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Scrollbar(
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
                    final name = _studentNameController.text.trim();
                    final id   = _studentIdController.text.trim();
                    if (name.isNotEmpty && id.isNotEmpty) {
                      setState(() => students.add({'name': name, 'id': id}));
                      _studentNameController.clear();
                      _studentIdController.clear();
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