import 'package:dio/dio.dart';
import 'package:event_booking_koders/main.dart';
import 'package:flutter/material.dart';
import '../core/api_client.dart';

class RegisterScreen extends StatefulWidget {
  final ApiClient api;
  final Future<void> Function({required String t, required String e, required String r, String? n, String? p}) onLoggedIn;

  const RegisterScreen({super.key, required this.api, required this.onLoggedIn});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _register() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      final res = await widget.api.dio.post('/api/auth/user/register', data: {
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'phone': _phone.text.trim(),
        'password': _password.text,
      });
      final data = res.data as Map<String, dynamic>;
      await widget.onLoggedIn(
        t: data['token'], e: data['email'], r: data['role'],
        n: _name.text.trim(), p: _phone.text.trim(),
      );
      GLOBAl_TOKEN = data['token'];
      if (mounted) Navigator.popUntil(context, ModalRoute.withName('/'));
    } on DioException catch (e) {
      setState(() => _error = e.response?.data?['message']?.toString() ?? e.message ?? 'Registration failed');
    } catch (e) {
      setState(() => _error = 'Registration failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) => v != null && v.trim().isNotEmpty ? null : 'Required',
              ),
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) => v != null && v.contains('@') ? null : 'Enter valid email',
              ),
              TextFormField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Phone'),
                validator: (v) => v != null && v.trim().length >= 6 ? null : 'Enter valid phone',
              ),
              TextFormField(
                controller: _password,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                validator: (v) => v != null && v.length >= 4 ? null : 'Min 4 chars',
              ),
              const SizedBox(height: 16),
              if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _loading ? null : _register,
                child: _loading ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Create account'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
