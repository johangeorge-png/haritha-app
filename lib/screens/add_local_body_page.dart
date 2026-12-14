import 'package:flutter/material.dart';
import '../services/admin_service.dart';

// Admin screen: create a Local Body (Panchayat / Municipality / Corporation)
class AddLocalBodyPage extends StatefulWidget {
  const AddLocalBodyPage({super.key});

  @override
  State<AddLocalBodyPage> createState() => _AddLocalBodyPageState();
}

class _AddLocalBodyPageState extends State<AddLocalBodyPage> {
  static const Color green = Color(0xFF267A45);
  static const List<String> bodyTypes = [
    'Grama Panchayat',
    'Municipality',
    'Corporation',
  ];

  final _formKey = GlobalKey<FormState>();
  final _service = AdminService();

  final _nameCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  String _type = bodyTypes.first;
  bool _hidePass = true;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _districtCtrl,
      _addressCtrl,
      _phoneCtrl,
      _emailCtrl,
      _usernameCtrl,
      _passwordCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  String? _opt(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    String? error;
    try {
      error = await _service.createLocalBody(
        username: _usernameCtrl.text.trim(),
        password: _passwordCtrl.text,
        bodyName: _nameCtrl.text.trim(),
        bodyType: _type,
        district: _districtCtrl.text.trim(),
        officeAddress: _opt(_addressCtrl),
        phone: _opt(_phoneCtrl),
        email: _opt(_emailCtrl),
      );
    } catch (e) {
      error = 'Cannot reach server';
    }

    if (!mounted) return;
    setState(() => _loading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Local body account created'),
        backgroundColor: error != null ? Colors.red.shade400 : green,
      ),
    );
    if (error == null) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Local Body'),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Local body name *',
                  hintText: 'e.g. Thrissur Municipality',
                ),
                validator: _required,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(labelText: 'Type *'),
                items: bodyTypes
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setState(() => _type = v ?? _type),
              ),
              TextFormField(
                controller: _districtCtrl,
                decoration: const InputDecoration(labelText: 'District *'),
                validator: _required,
              ),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Office address'),
              ),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 20),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Login details',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              TextFormField(
                controller: _usernameCtrl,
                decoration: const InputDecoration(labelText: 'Username *'),
                validator: _required,
              ),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _hidePass,
                decoration: InputDecoration(
                  labelText: 'Password *',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _hidePass ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () => setState(() => _hidePass = !_hidePass),
                  ),
                ),
                validator: (v) =>
                    (v == null || v.length < 6) ? 'Min 6 characters' : null,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Create account'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
