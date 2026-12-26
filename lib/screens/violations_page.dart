import 'package:flutter/material.dart';
import '../services/violation_service.dart';

const Color _green = Color(0xFF267A45);

// Local Body screen: violation reports sent by the public
class ViolationsPage extends StatefulWidget {
  const ViolationsPage({super.key});

  @override
  State<ViolationsPage> createState() => _ViolationsPageState();
}

class _ViolationsPageState extends State<ViolationsPage> {
  final _service = ViolationService();

  List<Map<String, dynamic>> _reports = [];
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
      _reports = await _service.allReports();
    } catch (_) {
      _error = 'Could not load reports';
    }
    if (mounted) setState(() => _loading = false);
  }

  void _message(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Colors.red.shade400 : _green,
      ),
    );
  }

  Future<void> _setStatus(int id, String status) async {
    String? error;
    try {
      error = await _service.setStatus(id, status);
    } catch (_) {
      error = 'Cannot reach server';
    }
    if (!mounted) return;
    _message(error ?? 'Marked $status', isError: error != null);
    if (error == null) _load();
  }

  Future<void> _showPhoto(int id) async {
    final headers = await _service.authHeaders();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: InteractiveViewer(
          child: Image.network(
            _service.photoUrl(id),
            headers: headers,
            errorBuilder: (_, __, ___) => const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Could not load the photo'),
            ),
          ),
        ),
      ),
    );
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
    if (_reports.isEmpty) {
      return const Center(child: Text('No violation reports'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _reports.length,
      itemBuilder: (context, i) {
        final r = _reports[i];
        final id = r['id'] as int;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${r['type']}  •  ${r['status']}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text('Location: ${r['location']}'),
                Text(r['description'].toString()),
                Text('By ${r['reporter_name']} (${r['phone']})'),
                Wrap(
                  spacing: 4,
                  children: [
                    if (r['has_photo'] == 1)
                      TextButton(
                        onPressed: () => _showPhoto(id),
                        child: const Text('View photo'),
                      ),
                    for (final s in ['Under Review', 'Resolved', 'Rejected'])
                      if (s != r['status'])
                        TextButton(
                          onPressed: () => _setStatus(id, s),
                          child: Text('Mark $s'),
                        ),
                  ],
                ),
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
        title: const Text('Violation Reports'),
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
