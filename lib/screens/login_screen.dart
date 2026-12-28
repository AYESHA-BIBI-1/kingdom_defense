import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/backend_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _username = TextEditingController();
  final _code = TextEditingController();
  bool _isSignUp = false;
  bool _verifying = false; // true while waiting for the emailed code
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _username.dispose();
    _code.dispose();
    super.dispose();
  }

  // Runs a server request with a spinner and readable errors
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } on AuthException catch (e) {
      final text = e.message.contains('Database error')
          ? 'Could not create the account. That username may already be taken.'
          : e.message;
      if (mounted) setState(() => _message = text);
    } catch (_) {
      if (mounted) {
        setState(() => _message =
            'Something went wrong. Check your internet connection.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showCodeStep(String message) {
    if (!mounted) return;
    setState(() {
      _verifying = true;
      _code.clear();
      _message = message;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final email = _email.text.trim();
    final password = _password.text;
    final username = _username.text.trim();

    if (_verifying) {
      final code = _code.text.trim();
      if (code.length < 6) {
        setState(() => _message = 'Enter the code from your email.');
        return;
      }
      // On success the AuthGate switches to the game by itself
      await _run(() => BackendService.verifyCode(email, code));
      return;
    }

    if (!email.contains('@')) {
      setState(() => _message = 'Please enter a valid email.');
      return;
    }
    if (password.length < 6) {
      setState(() => _message = 'The password needs at least 6 characters.');
      return;
    }
    if (_isSignUp && username.length < 3) {
      setState(() => _message = 'The username needs at least 3 characters.');
      return;
    }

    await _run(() async {
      if (_isSignUp) {
        final signedIn = await BackendService.signUp(email, password, username);
        if (!signedIn) _showCodeStep('We sent a code to $email');
      } else {
        try {
          await BackendService.signIn(email, password);
        } on AuthException catch (e) {
          if (!e.message.toLowerCase().contains('not confirmed')) rethrow;
          // Signed up earlier but never entered the code
          await BackendService.resendCode(email);
          _showCodeStep('We sent a new code to $email');
        }
      }
    });
  }

  Future<void> _resend() => _run(() async {
        await BackendService.resendCode(_email.text.trim());
        _showCodeStep('A new code is on its way. Check spam too.');
      });

  InputDecoration _field(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4CAF50), Color(0xFF1B5E20)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'KINGDOM DEFENSE',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFE65100),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(_verifying
                            ? 'Verify your email'
                            : (_isSignUp
                                ? 'Create your account'
                                : 'Log in to play')),
                        const SizedBox(height: 16),
                        if (_verifying)
                          TextField(
                            controller: _code,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            onSubmitted: (_) => _submit(),
                            decoration:
                                _field('One-time code', Icons.verified_user),
                          )
                        else ...[
                          if (_isSignUp) ...[
                            TextField(
                              controller: _username,
                              decoration: _field('Username', Icons.shield),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: _field('Email', Icons.email),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _password,
                            obscureText: true,
                            onSubmitted: (_) => _submit(),
                            decoration: _field('Password', Icons.lock),
                          ),
                        ],
                        if (_message != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _message!,
                            style: const TextStyle(color: Colors.red),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _busy ? null : _submit,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: _busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : Text(_verifying
                                      ? 'VERIFY'
                                      : (_isSignUp ? 'SIGN UP' : 'LOG IN')),
                            ),
                          ),
                        ),
                        if (_verifying)
                          TextButton(
                            onPressed: _busy ? null : _resend,
                            child: const Text('Resend code'),
                          ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                    if (_verifying) {
                                      _verifying = false;
                                    } else {
                                      _isSignUp = !_isSignUp;
                                    }
                                    _message = null;
                                  }),
                          child: Text(_verifying
                              ? 'Back'
                              : (_isSignUp
                                  ? 'I already have an account'
                                  : 'New player? Create an account')),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}