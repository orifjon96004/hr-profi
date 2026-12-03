import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/config.dart';
import '../../core/theme.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _url;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: context.read<AuthState>().api.baseUrl);
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final user = auth.user!;
    return Scaffold(
      appBar: AppBar(title: const Text('Sozlamalar')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(user.fullName),
            subtitle: Text('${user.login} · ${user.roleNameUz}'),
            leading: CircleAvatar(
              backgroundColor: AppTheme.mist,
              foregroundColor: AppTheme.navy,
              child: Text(user.fullName.isEmpty ? '?' : user.fullName.characters.first.toUpperCase()),
            ),
          ),
          const Divider(height: 32),
          const Text('Server', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          TextField(
            controller: _url,
            decoration: const InputDecoration(
              labelText: 'API manzili',
              hintText: AppConfig.defaultBaseUrl,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () async {
              await auth.changeBaseUrl(_url.text.trim());
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Server manzili saqlandi')),
                );
              }
            },
            child: const Text('Saqlash'),
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => auth.logout(),
            child: const Text('Chiqish'),
          ),
          const SizedBox(height: 24),
          const Text(
            'HR Profi Flutter 1.0 — mobile_tracking + kamera stansiya.',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
