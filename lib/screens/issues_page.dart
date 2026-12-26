import 'package:flutter/material.dart';
import '../services/issue_service.dart';

const Color _green = Color(0xFF267A45);

// Local Body screen: problems reported by collectors
class LocalBodyIssuesPage extends StatefulWidget {
  const LocalBodyIssuesPage({super.key});

  @override
  State<LocalBodyIssuesPage> createState() => _LocalBodyIssuesPageState();
}

class _LocalBodyIssuesPageState extends State<LocalBodyIssuesPage> {
  final _service = IssueService();

  List<Map<String, dynamic>> _issues = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _service.localBodyIssues();
      if (!mounted) return;
      _issues = list;
    } catch (e) {
      _error = 'Could not load issues';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _setStatus(int id, String status) async {
    String? error;
    try {
      error = await _service.setStatus(id, status);
    } catch (e) {
      error = 'Cannot reach server';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Marked $status'),
        backgroundColor: error != null ? Colors.red.shade400 : _green,
      ),
    );
    if (error == null) _load();
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _green));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_issues.isEmpty) {
      return const Center(child: Text('No issues reported'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _issues.length,
      itemBuilder: (context, i) {
        final x = _issues[i];
        return Card(
          child: ListTile(
            title: Text(x['subject'].toString()),
            subtitle: Text(
              '${x['worker_name']} (${x['phone']})  •  ${x['household']}\n'
              '${x['description']}\n${x['status']}',
            ),
            isThreeLine: true,
            trailing: PopupMenuButton<String>(
              onSelected: (s) => _setStatus(x['id'] as int, s),
              itemBuilder: (_) => [
                for (final s in ['Open', 'In Progress', 'Resolved'])
                  if (s != x['status'])
                    PopupMenuItem(value: s, child: Text('Mark $s')),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Complaints & Issues'),
        backgroundColor: _green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _body(),
    );
  }
}
