
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final AuthService _auth = AuthService();

  bool _registering = false;
  bool _loading = false;
  bool _showPassword = false;

  String _role = 'student';
  String _message = '';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String errorMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'This email is already registered.';
        case 'invalid-email':
          return 'Enter a valid email address.';
        case 'weak-password':
          return 'Please choose a stronger password.';
        case 'invalid-credential':
        case 'wrong-password':
          return 'Incorrect email or password.';
        case 'too-many-requests':
          return 'Too many attempts. Try again later.';
        case 'network-request-failed':
          return 'Check your internet connection.';
      }
    }

    return 'Unable to complete this request. '
        'Check your account details, Firebase '
        'permissions, and internet connection.';
  }

  Future<void> submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _message = '';
    });

    try {
      if (_registering) {
        await _auth.register(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          role: _role,
        );

        if (!mounted) return;

        setState(() {
          _registering = false;
          _passwordController.clear();
          _message =
              'Registration successful! Verify your '
              'email, then log in.';
        });
      } else {
        await _auth.login(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _message = errorMessage(error);
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> resetPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      setState(() {
        _message = 'Enter your email first.';
      });
      return;
    }

    try {
      await _auth.resetPassword(email);

      if (!mounted) return;

      setState(() {
        _message =
            'If this email is registered, '
            'a password reset link will be sent.';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _message = errorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 430,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.school_outlined,
                      size: 70,
                      color: Colors.indigo,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'ConsultEase',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _registering
                          ? 'Create Your Account'
                          : 'Faculty and Student Login',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 30),

                    if (_registering) ...[
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final name =
                              (value ?? '').trim();

                          if (name.length < 2) {
                            return 'Enter your full name.';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      DropdownButtonFormField<String>(
                        initialValue: _role,
                        decoration: const InputDecoration(
                          labelText: 'Account Type',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'student',
                            child: Text('Student'),
                          ),
                          DropdownMenuItem(
                            value: 'faculty',
                            child: Text('Faculty'),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _role = value ?? 'student';
                          });
                        },
                      ),
                      const SizedBox(height: 14),

                      if (_role == 'faculty')
                        const Padding(
                          padding: EdgeInsets.only(
                            bottom: 14,
                          ),
                          child: Text(
                            'Faculty registration is '
                            'available only to approved '
                            'email addresses.',
                            style: TextStyle(
                              color: Colors.black87,
                            ),
                          ),
                        ),
                    ],

                    TextFormField(
                      controller: _emailController,
                      keyboardType:
                          TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final email =
                            (value ?? '').trim();

                        final valid = RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(email);

                        return valid
                            ? null
                            : 'Enter a valid email.';
                      },
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_showPassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        border:
                            const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() {
                              _showPassword =
                                  !_showPassword;
                            });
                          },
                        ),
                      ),
                      validator: (value) {
                        if ((value ?? '').length < 8) {
                          return 'Password must contain '
                              'at least 8 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    FilledButton(
                      onPressed: _loading
                          ? null
                          : submit,
                      child: Padding(
                        padding: const EdgeInsets.all(
                          14,
                        ),
                        child: Text(
                          _loading
                              ? 'Processing...'
                              : _registering
                                  ? 'Register'
                                  : 'Login',
                        ),
                      ),
                    ),

                    if (!_registering)
                      TextButton(
                        onPressed: _loading
                            ? null
                            : resetPassword,
                        child: const Text(
                          'Forgot Password?',
                        ),
                      ),

                    TextButton(
                      onPressed: _loading
                          ? null
                          : () {
                              setState(() {
                                _registering =
                                    !_registering;
                                _message = '';
                              });
                            },
                      child: Text(
                        _registering
                            ? 'Already have an account? Login'
                            : 'No account? Register',
                      ),
                    ),

                    if (_message.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(
                          12,
                        ),
                        child: Text(
                          _message,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.black,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
