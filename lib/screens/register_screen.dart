import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _auth = AuthService();
  bool _loading = false;
  bool _hidePass = true;

  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _houseCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _wardCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    for (final c in [
      _usernameCtrl,
      _passwordCtrl,
      _nameCtrl,
      _houseCtrl,
      _addressCtrl,
      _wardCtrl,
      _pinCtrl,
      _phoneCtrl,
      _emailCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  // Removes spaces and dashes from a phone number
  String _cleanPhone(String v) => v.replaceAll(RegExp(r'[\s-]'), '');

  String? _validPhone(String? v) =>
      RegExp(r'^(\+91)?[6-9]\d{9}$').hasMatch(_cleanPhone(v ?? ''))
          ? null
          : 'Enter a valid 10-digit mobile number';

  String? _validEmail(String? v) {
    final e = (v ?? '').trim();
    if (e.isEmpty) return null; // email is optional
    return RegExp(r'^[^\s@]+@[^\s@]+\.[A-Za-z]{2,}$').hasMatch(e)
        ? null
        : 'Enter a valid email';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    String? error;
    try {
      error = await _auth.registerCitizen(
        username: _usernameCtrl.text.trim(),
        password: _passwordCtrl.text,
        fullName: _nameCtrl.text.trim(),
        houseNumber: _houseCtrl.text.trim().isEmpty
            ? null
            : _houseCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        wardNo: int.parse(_wardCtrl.text.trim()),
        pin: _pinCtrl.text.trim().isEmpty ? null : _pinCtrl.text.trim(),
        phone: _cleanPhone(_phoneCtrl.text),
        email: _emailCtrl.text.trim().isEmpty
            ? null
            : _emailCtrl.text.trim().toLowerCase(),
      );
    } catch (e) {
      error = 'Cannot reach server. Is the backend running?';
    }

    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Registered. Awaiting approval.')),
    );
    if (error == null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Citizen Registration')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Full name *'),
                validator: _required,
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
                      _hidePass ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () => setState(() => _hidePass = !_hidePass),
                  ),
                ),
                validator: (v) =>
                    (v == null || v.length < 6) ? 'Min 6 characters' : null,
              ),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone *'),
                validator: _validPhone,
              ),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: _validEmail,
              ),
              TextFormField(
                controller: _houseCtrl,
                decoration: const InputDecoration(labelText: 'House number'),
              ),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Address *'),
                validator: _required,
              ),
              TextFormField(
                controller: _wardCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Ward number *'),
                validator: (v) =>
                    int.tryParse(v ?? '') == null ? 'Enter a number' : null,
              ),
              TextFormField(
                controller: _pinCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'PIN code'),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Register'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}