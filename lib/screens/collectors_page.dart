import 'package:flutter/material.dart';
import '../services/collector_service.dart';

const Color _green = Color(0xFF267A45);

// Local Body screen: add and manage collectors
class CollectorsPage extends StatefulWidget {
  const CollectorsPage({super.key});

  @override
  State<CollectorsPage> createState() => _CollectorsPageState();
}

class _CollectorsPageState extends State<CollectorsPage> {
  final _service = CollectorService();

  List<Map<String, dynamic>> _collectors = [];
  Map<int, String> _wards = {};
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
      final list = await _service.getCollectors();
      if (!mounted) return;
      setState(() => _collectors = list);
      final wards = await _service.getWards();
      if (!mounted) return;
      setState(() => _wards = wards);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not load collectors');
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

  // Opens the add/edit/password form, then reloads if it saved
  Future<void> _openForm(_FormMode mode, [Map<String, dynamic>? c]) async {
    final done = await showDialog<String>(
      context: context,
      builder: (_) => _CollectorForm(mode: mode, collector: c),
    );
    if (done == null || !mounted) return;
    _message(done);
    _load();
  }

  Future<void> _assignWard(Map<String, dynamic> c) async {
    final id = c['login_id'] as int;
    var ward = _wards[id] ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assign ward'),
        content: TextFormField(
          initialValue: ward,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Ward number'),
          onChanged: (v) => ward = v.trim(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true || ward.isEmpty || !mounted) return;
    String? error;
    try {
      error = await _service.setWard(id, ward);
    } catch (e) {
      error = 'Cannot reach server';
    }
    if (!mounted) return;
    _message(error ?? 'Ward assigned', isError: error != null);
    if (error == null) _load();
  }

  Future<void> _toggleBlock(Map<String, dynamic> c) async {
    final blocking = c['account_status'] == 'Active';
    String? error;
    try {
      error = await _service.setStatus(
        c['login_id'] as int,
        blocking ? 'Blocked' : 'Active',
      );
    } catch (e) {
      error = 'Cannot reach server';
    }
    if (!mounted) return;
    _message(
      error ?? (blocking ? 'Collector blocked' : 'Collector unblocked'),
      isError: error != null,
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
    if (_collectors.isEmpty) {
      return const Center(child: Text('No collectors yet'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
      itemCount: _collectors.length,
      itemBuilder: (context, i) {
        final c = _collectors[i];
        final active = c['account_status'] == 'Active';
        return Card(
          child: ListTile(
            title: Text((c['worker_name'] ?? c['username']).toString()),
            subtitle: Text(
              '${c['username']}  •  ${c['phone'] ?? ''}\n'
              '${c['account_status']}  •  Ward: ${_wards[c['login_id']] ?? 'not set'}',
            ),
            isThreeLine: true,
            trailing: PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'ward') _assignWard(c);
                if (v == 'edit') _openForm(_FormMode.edit, c);
                if (v == 'password') _openForm(_FormMode.password, c);
                if (v == 'block') _toggleBlock(c);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'ward', child: Text('Assign ward')),
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(
                  value: 'password',
                  child: Text('Reset password'),
                ),
                PopupMenuItem(
                  value: 'block',
                  child: Text(active ? 'Block' : 'Unblock'),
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
        title: const Text('Collectors'),
        backgroundColor: _green,
        foregroundColor: Colors.white,
      ),
      body: _body(),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(_FormMode.add),
        icon: const Icon(Icons.person_add),
        label: const Text('Add collector'),
      ),
    );
  }
}

enum _FormMode { add, edit, password }

class _CollectorForm extends StatefulWidget {
  final _FormMode mode;
  final Map<String, dynamic>? collector;

  const _CollectorForm({required this.mode, this.collector});

  @override
  State<_CollectorForm> createState() => _CollectorFormState();
}

class _CollectorFormState extends State<_CollectorForm> {
  final _formKey = GlobalKey<FormState>();
  final _service = CollectorService();

  late final _nameCtrl = TextEditingController(
    text: widget.collector?['worker_name']?.toString() ?? '',
  );
  late final _phoneCtrl = TextEditingController(
    text: widget.collector?['phone']?.toString() ?? '',
  );
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    String? error;
    String success;
    try {
      switch (widget.mode) {
        case _FormMode.add:
          success = 'Collector account created';
          error = await _service.addCollector(
            username: _usernameCtrl.text.trim(),
            password: _passwordCtrl.text,
            name: _nameCtrl.text.trim(),
            phone: _phoneCtrl.text.trim(),
          );
        case _FormMode.edit:
          success = 'Collector updated';
          error = await _service.updateCollector(
            widget.collector!['login_id'] as int,
            _nameCtrl.text.trim(),
            _phoneCtrl.text.trim(),
          );
        case _FormMode.password:
          success = 'Password reset';
          error = await _service.resetPassword(
            widget.collector!['login_id'] as int,
            _passwordCtrl.text,
          );
      }
    } catch (e) {
      success = '';
      error = 'Cannot reach server';
    }

    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, success);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    return AlertDialog(
      title: Text(switch (mode) {
        _FormMode.add => 'Add collector',
        _FormMode.edit => 'Edit collector',
        _FormMode.password => 'Reset password',
      }),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (mode != _FormMode.password) ...[
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'Name *'),
                  validator: _required,
                ),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone *'),
                  validator: _required,
                ),
              ],
              if (mode == _FormMode.add)
                TextFormField(
                  controller: _usernameCtrl,
                  decoration: const InputDecoration(labelText: 'Username *'),
                  validator: _required,
                ),
              if (mode != _FormMode.edit)
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password *'),
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'Min 6 characters' : null,
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!, style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
