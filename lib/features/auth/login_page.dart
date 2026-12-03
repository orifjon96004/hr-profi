import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/config.dart';
import '../../core/error_text.dart';
import '../../core/theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _login = TextEditingController();
  final _password = TextEditingController();
  final _baseUrl = TextEditingController();
  bool _busy = false;
  bool _showServer = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthState>();
    _baseUrl.text = auth.api.baseUrl;
  }

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    _baseUrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _localError = null;
    });
    final auth = context.read<AuthState>();
    try {
      if (_showServer && _baseUrl.text.trim().isNotEmpty) {
        await auth.changeBaseUrl(_baseUrl.text.trim());
      }
      await auth.login(_login.text, _password.text);
    } catch (e) {
      setState(() => _localError = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF071526), AppTheme.navy, Color(0xFF1A3A5C)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      AppConfig.brandName,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.libreBaskerville(
                        fontSize: 42,
                        height: 1.05,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppConfig.brandTagline,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(
                        color: Colors.white70,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 36),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.sand.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        children: [
                          TextField(
                            controller: _login,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.username],
                            decoration: const InputDecoration(
                              labelText: 'Login',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _password,
                            obscureText: true,
                            onSubmitted: (_) => _busy ? null : _submit(),
                            autofillHints: const [AutofillHints.password],
                            decoration: const InputDecoration(
                              labelText: 'Parol',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: () => setState(() => _showServer = !_showServer),
                              child: Text(
                                _showServer ? 'Serverni yashirish' : 'Server manzili',
                                style: const TextStyle(color: AppTheme.sky),
                              ),
                            ),
                          ),
                          if (_showServer) ...[
                            TextField(
                              controller: _baseUrl,
                              keyboardType: TextInputType.url,
                              decoration: const InputDecoration(
                                labelText: 'https://hr-profi.uz',
                                prefixIcon: Icon(Icons.dns_outlined),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (_localError != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                _localError!,
                                style: const TextStyle(color: AppTheme.danger),
                              ),
                            ),
                          FilledButton(
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('Kirish'),
                          ),
                        ],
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
