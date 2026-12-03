import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme.dart';
import 'qr_scan_page.dart';
import 'station_page.dart';

class StationEntryPage extends StatefulWidget {
  const StationEntryPage({super.key});

  @override
  State<StationEntryPage> createState() => _StationEntryPageState();
}

class _StationEntryPageState extends State<StationEntryPage> {
  final _token = TextEditingController();
  String? _lastToken;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString('last_camera_token');
    if (!mounted) return;
    setState(() => _lastToken = last);
  }

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  Future<void> _open(String raw) async {
    final token = _extractToken(raw);
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Token topilmadi. QR yoki stansiya havolasini tekshiring.')),
      );
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_camera_token', token);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => StationPage(token: token)),
    );
    await _restore();
  }

  String? _extractToken(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final idx = uri.pathSegments.indexOf('camera-station');
      if (idx >= 0 && idx + 1 < uri.pathSegments.length) {
        return uri.pathSegments[idx + 1];
      }
      if (uri.pathSegments.length == 1) return uri.pathSegments.first;
    }
    final m = RegExp(r'camera-station/([^/?#]+)').firstMatch(value);
    if (m != null) return m.group(1);
    if (RegExp(r'^[A-Za-z0-9_-]{8,}$').hasMatch(value)) return value;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Telefon kamera')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Filial kamerasi',
            style: GoogleFonts.libreBaskerville(fontSize: 28, fontWeight: FontWeight.w700, color: AppTheme.navy),
          ),
          const SizedBox(height: 8),
          Text(
            'Panelda yaratilgan QR kodni skanerlang yoki stansiya havolasini kiriting. '
            'Ilova Chrome o‘rniga ishlaydi: ekran o‘chmasin, batareya cheklovisiz.',
            style: GoogleFonts.manrope(color: Colors.black54, height: 1.4),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () async {
              final token = await Navigator.of(context).push<String>(
                MaterialPageRoute(builder: (_) => const QrScanPage()),
              );
              if (token != null) await _open(token);
            },
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('QR skanerlash'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _token,
            decoration: const InputDecoration(
              labelText: 'Token yoki havola',
              hintText: 'https://…/camera-station/…',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _open(_token.text),
            child: const Text('Ulash'),
          ),
          if (_lastToken != null) ...[
            const SizedBox(height: 20),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppTheme.mist)),
              leading: const Icon(Icons.history),
              title: const Text('Oxirgi stansiya'),
              subtitle: Text(_lastToken!, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => _open(_lastToken!),
            ),
          ],
        ],
      ),
    );
  }
}
