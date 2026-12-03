import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/config.dart';
import '../../core/theme.dart';
import '../camera/station_entry_page.dart';
import '../mobile/my_day_page.dart';
import '../settings/settings_page.dart';

class ShellPage extends StatefulWidget {
  const ShellPage({super.key});

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user!;
    final pages = <Widget>[
      _HomeTab(onOpenDay: () => setState(() => _index = 1), onOpenCamera: () => setState(() => _index = 2)),
      const MyDayPage(),
      const StationEntryPage(),
      const SettingsPage(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Bosh'),
          NavigationDestination(
            icon: const Icon(Icons.route_outlined),
            selectedIcon: const Icon(Icons.route),
            label: user.canMobileOwn ? 'Ish kuni' : 'Kuzatuv',
          ),
          const NavigationDestination(icon: Icon(Icons.videocam_outlined), selectedIcon: Icon(Icons.videocam), label: 'Kamera'),
          const NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Sozlama'),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.onOpenDay, required this.onOpenCamera});

  final VoidCallback onOpenDay;
  final VoidCallback onOpenCamera;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user!;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B1F3A), Color(0xFF16375A), AppTheme.sand],
          stops: [0, 0.38, 0.38],
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          children: [
            Text(
              AppConfig.brandName,
              style: GoogleFonts.libreBaskerville(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Salom, ${user.fullName}',
              style: GoogleFonts.manrope(color: Colors.white70, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              user.roleNameUz,
              style: GoogleFonts.manrope(color: AppTheme.accent, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 28),
            _ActionTile(
              title: 'Mening ish kunim',
              subtitle: 'Rozilik, GPS kuzatuv, SOS — mobile_tracking',
              icon: Icons.route,
              onTap: onOpenDay,
            ),
            const SizedBox(height: 12),
            _ActionTile(
              title: 'Telefon kamera',
              subtitle: 'Filial stansiyasiga QR orqali ulash',
              icon: Icons.qr_code_scanner,
              onTap: onOpenCamera,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                'Bu ilova VaksinaHR / HR Profi API ga ulanadi: cookie sessiya, '
                'X-Requested-With himoyasi, ko‘chma kuzatuv va kamera beat endpointlari.',
                style: GoogleFonts.manrope(color: AppTheme.ink.withValues(alpha: 0.75), height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.mist,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppTheme.navy),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: GoogleFonts.manrope(color: Colors.black54, fontSize: 13)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
