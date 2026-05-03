import 'package:flutter/material.dart';
import 'theme.dart';
import 'view_session_screen.dart';
import 'edit_session_screen.dart';
import 'add_session_screen.dart';
import 'session_info_screen.dart';
import 'api_service.dart';

class ListSessionsScreen extends StatefulWidget {
  const ListSessionsScreen({super.key});

  @override
  State<ListSessionsScreen> createState() => _ListSessionsScreenState();
}

class _ListSessionsScreenState extends State<ListSessionsScreen> {
  List<dynamic> _sessions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() => _isLoading = true);
    final sessions = await ApiService.getSessions();
    if (!mounted) return;
    setState(() {
      _sessions   = sessions;
      _isLoading  = false;
    });
  }

  Future<void> _deleteSession(int id) async {
    await ApiService.deleteSession(id);
    await _loadSessions();
  }

  void _confirmDeleteSession(int id) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Session'),
        content: const Text('Are you sure you want to delete this session? This will also remove all its students and engagement data.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      await _deleteSession(id);
    }
  }

  void _onEditSessionPressed(Map<String, dynamic> session, int id) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditSessionScreen(
          sessionData: session,
          sessionId: id,
        ),
      ),
    );
    // Refresh list after editing
    _loadSessions();
  }

  void _onViewSessionPressed(Map<String, dynamic> session, int id) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ViewSessionScreen(
          sessionId:   id,
          sessionName: session['name'] ?? 'Session',
          sessionDate: (session['start_time'] ?? '').length >= 10
              ? session['start_time'].substring(0, 10)
              : '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        backgroundColor: kAccentColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'LIST OF SESSIONS',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadSessions,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _sessions.isEmpty
                ? const Center(
                    child: Text(
                      'No sessions found.\nAdd one using the + button.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    itemCount: _sessions.length,
                    itemBuilder: (context, index) {
                      final session = _sessions[index] as Map<String, dynamic>;
                      final int    id      = session['id'];
                      final String name    = session['name'] ?? 'No Name';
                      final String startTime = session['start_time'] ?? '';
                      final String date    = startTime.length >= 10
                          ? startTime.substring(0, 10)
                          : 'No Date';
                      final String status  = session['status'] ?? '';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: kAccentColor, width: 2),
                            ),
                          ),
                          onPressed: () => _onViewSessionPressed(session, id),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Session name and date
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '$date  •  $status',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Action buttons
                                SizedBox(
                                  height: 36,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // View students info
                                      IconButton(
                                        icon: const Icon(Icons.remove_red_eye,
                                            color: Colors.red),
                                        tooltip: 'View Info',
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  SessionInfoScreen(
                                                session: session,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                      // Edit session
                                      IconButton(
                                        icon: const Icon(Icons.edit,
                                            color: Colors.red),
                                        tooltip: 'Edit Session',
                                        onPressed: () =>
                                            _onEditSessionPressed(session, id),
                                      ),
                                      // Delete session
                                      IconButton(
                                        icon: const Icon(Icons.delete,
                                            color: Colors.red),
                                        tooltip: 'Delete Session',
                                        onPressed: () =>
                                            _confirmDeleteSession(id),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kAccentColor,
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => const AddSessionScreen()),
          );
          _loadSessions();
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}