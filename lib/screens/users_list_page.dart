import 'dart:async';
import 'package:flutter/material.dart';
import '../services/admin_service.dart';

// One reusable page for: all users, one role, or blocked accounts.
class UsersListPage extends StatefulWidget {
  final String title;
  final String? role; // 'Citizen', 'Institution', 'Collector', 'Local Body'
  final String? status; // 'Active', 'Pending', 'Blocked', 'Rejected'

  const UsersListPage({super.key, required this.title, this.role, this.status});

  @override
  State<UsersListPage> createState() => _UsersListPageState();
}

class _UsersListPageState extends State<UsersListPage> {
  static const Color green = Color(0xFF267A45);
  static const List<String> statuses = [
    'All',
    'Active',
    'Pending',
    'Blocked',
    'Rejected',
  ];

  final _service = AdminService();
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  int _requestId = 0;

  String _status = 'All';
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _status = widget.status ?? 'All';
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final myRequest = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await _service.getUsers(
        role: widget.role,
        status: _status == 'All' ? null : _status,
        query: _searchCtrl.text.trim(),
      );
      if (!mounted || myRequest != _requestId) return; // a newer search won
      setState(() {
        _users = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || myRequest != _requestId) return;
      setState(() {
        _error = 'Could not load. Log in again as Admin, or check the server.';
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  Future<void> _toggleBlock(Map<String, dynamic> u) async {
    final blocking = u['account_status'] == 'Active';
    final name = (u['name'] ?? u['username']).toString();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(blocking ? 'Block account?' : 'Unblock account?'),
        content: Text(
          blocking
              ? '$name will no longer be able to log in.'
              : '$name will be able to log in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              blocking ? 'Block' : 'Unblock',
              style: TextStyle(color: blocking ? Colors.red : green),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    String? error;
    try {
      error = await _service.setAccountStatus(
        u['login_id'] as int,
        blocking ? 'Blocked' : 'Active',
      );
    } catch (e) {
      error = 'Cannot reach server';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ?? (blocking ? 'Account blocked' : 'Account unblocked'),
        ),
        backgroundColor: error != null ? Colors.red.shade400 : green,
      ),
    );
    _load();
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'Active':
        return green;
      case 'Pending':
        return Colors.orange.shade700;
      case 'Blocked':
      case 'Rejected':
        return Colors.red.shade600;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F5),
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search by name, username or phone',
                prefixIcon: const Icon(Icons.search, color: green),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final s in statuses)
                  Padding(
                    padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
                    child: ChoiceChip(
                      label: Text(s),
                      selected: _status == s,
                      selectedColor: const Color(0xFFEAF4E5),
                      onSelected: (_) {
                        setState(() => _status = s);
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: green));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            TextButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_users.isEmpty) {
      return const Center(child: Text('No accounts found'));
    }
    return RefreshIndicator(
      color: green,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _users.length,
        itemBuilder: (context, i) {
          final u = _users[i];
          final status = u['account_status'].toString();
          final canToggle = status == 'Active' || status == 'Blocked';
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (u['name'] ?? u['username']).toString(),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${u['username']}  •  ${roleLabel(u['role'].toString())}',
                        ),
                        if (u['phone'] != null) Text('Phone: ${u['phone']}'),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor(status).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              color: _statusColor(status),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (canToggle)
                    OutlinedButton(
                      onPressed: () => _toggleBlock(u),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: status == 'Active'
                            ? Colors.red
                            : green,
                      ),
                      child: Text(status == 'Active' ? 'Block' : 'Unblock'),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
