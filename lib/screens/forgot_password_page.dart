import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';

// Step 1: enter User ID, email or phone. Step 2: enter the code and new password.
class ForgotPasswordPage extends StatefulWidget {
  final String initialUsername;

  const ForgotPasswordPage({super.key, this.initialUsername = ''});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  static const Color green = Color(0xFF267A45);

  final _formKey = GlobalKey<FormState>();
  late final _userCtrl = TextEditingController(text: widget.initialUsername);
  final _codeCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _codeSent = false;
  bool _loading = false;
  bool _hide = true;

  @override
  void dispose() {
    _userCtrl.dispose();
    _codeCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red.shade400 : green,
        ),
      );
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final resetting = _codeSent;
    String? error;
    try {
      error = resetting
          ? await AuthService().resetPassword(
              username: _userCtrl.text.trim(),
              code: _codeCtrl.text.trim(),
              newPassword: _newCtrl.text,
            )
          : await AuthService().requestResetCode(_userCtrl.text.trim());
    } catch (e) {
      error = 'Cannot reach server';
    }
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      _showMessage(error, isError: true);
    } else if (resetting) {
      _showMessage('Password reset. Please log in');
      Navigator.pop(context);
    } else {
      setState(() => _codeSent = true);
      _showMessage('If the account exists, a code has been sent');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Forgot Password'),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _codeSent
                    ? 'Enter the 6-digit code we sent. It expires in 15 minutes.'
                    : 'Enter your User ID, email or phone number to get a code.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('username'),
                controller: _userCtrl,
                enabled: !_codeSent && !_loading,
                decoration: const InputDecoration(
                  labelText: 'User ID / Email / Phone Number',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              if (_codeSent) ...[
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('code'),
                  controller: _codeCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Code'),
                  validator: (v) =>
                      (v == null || v.length != 6) ? 'Enter 6 digits' : null,
                ),
                TextFormField(
                  key: const ValueKey('new'),
                  controller: _newCtrl,
                  obscureText: _hide,
                  decoration: InputDecoration(
                    labelText: 'New password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _hide ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'Min 6 characters' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('confirm'),
                  controller: _confirmCtrl,
                  obscureText: _hide,
                  decoration: const InputDecoration(
                    labelText: 'Confirm new password',
                  ),
                  validator: (v) =>
                      v != _newCtrl.text ? 'Passwords do not match' : null,
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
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
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_codeSent ? 'Reset password' : 'Send code'),
                ),
              ),
              if (_codeSent)
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                          _codeSent = false;
                          _codeCtrl.clear();
                        }),
                  child: const Text('Didn\'t get a code? Try again'),
                ),
              const SizedBox(height: 8),
              const Text(
                'No code? Collectors can also ask their Local Body to reset '
                'the password.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}