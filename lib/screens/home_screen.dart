import 'package:flutter/material.dart';

import '../api.dart';
import '../config.dart';
import 'login_screen.dart';
import 'qr_scan_screen.dart';
import 'web_page_screen.dart';

/// Role-based home screen. Everything shown here comes from /api/app/dashboard.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await Api.dashboard();
      if (mounted) setState(() => _data = data);
    } on ApiException catch (e) {
      if (e.status == 401) return _goToLogin();
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _goToLogin() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Do you want to log out?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Logout')),
        ],
      ),
    );
    if (ok != true) return;
    await Api.logout();
    _goToLogin();
  }

  Future<void> _open(String path, String title, {bool external = false}) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => WebPageScreen(path: path, title: title, closeOnExternal: external)));
    _load(); // refresh numbers when coming back
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      appBar: AppBar(
        title: const Text('EduPortal'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load, tooltip: 'Refresh'),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout, tooltip: 'Logout'),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: d == null
            ? ListView(children: [
                const SizedBox(height: 160),
                if (_loading) const Center(child: CircularProgressIndicator()),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(children: [
                      const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey),
                      const SizedBox(height: 8),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _load, child: const Text('Try again')),
                    ]),
                  ),
              ])
            : ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _header(d),
                  if (d['can_scan'] == true) _scanButton(),
                  _cards(List<Map<String, dynamic>>.from(d['cards'] ?? [])),
                  _sectionTitle('Menu'),
                  _shortcuts(List<Map<String, dynamic>>.from(d['shortcuts'] ?? [])),
                  _sectionTitle((d['list_title'] ?? 'Upcoming').toString()),
                  _items(List<Map<String, dynamic>>.from(d['items'] ?? [])),
                ],
              ),
      ),
    );
  }

  Widget _header(Map<String, dynamic> d) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
      decoration: const BoxDecoration(
        color: kNavy,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: kGold,
          child: Text(
            (d['name'] ?? '?').toString().trim().split(' ').where((p) => p.isNotEmpty).take(2).map((p) => p[0]).join().toUpperCase(),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Hello, ${(d['name'] ?? '').toString().split(' ').first}',
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            Text((d['subtitle'] ?? '').toString(), style: const TextStyle(color: Colors.white70)),
          ]),
        ),
      ]),
    );
  }

  Widget _scanButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: SizedBox(
        height: 56,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF198754), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          icon: const Icon(Icons.qr_code_scanner_rounded, size: 28),
          label: const Text('Scan Attendance QR', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          onPressed: () async {
            await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QrScanScreen()));
            _load();
          },
        ),
      ),
    );
  }

  Widget _cards(List<Map<String, dynamic>> cards) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.1,
        children: cards.map((c) {
          final warn = c['warn'] == true;
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: warn ? Colors.red.shade200 : Colors.transparent),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6)],
            ),
            child: Row(children: [
              Icon(iconFor(c['icon']?.toString()), color: warn ? Colors.red : kBlue, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text((c['value'] ?? '').toString(),
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: warn ? Colors.red : kNavy)),
                  Text((c['label'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ]),
              ),
            ]),
          );
        }).toList(),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kNavy)),
      );

  Widget _shortcuts(List<Map<String, dynamic>> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.05,
        children: items.map((s) {
          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _open(s['path'].toString(), s['label'].toString()),
            child: Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.all(8),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: kBlue.withValues(alpha: 0.1),
                  child: Icon(iconFor(s['icon']?.toString()), color: kBlue),
                ),
                const SizedBox(height: 8),
                Text(s['label'].toString(), textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
              ]),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _items(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Text('Nothing here right now.', style: TextStyle(color: Colors.black54)),
      );
    }
    return Column(
      children: items.map((it) {
        final badge = it['badge']?.toString();
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: Icon(iconFor(it['icon']?.toString()), color: kNavy),
            title: Text((it['title'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text((it['subtitle'] ?? '').toString()),
            trailing: badge == null
                ? const Icon(Icons.chevron_right)
                : Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: const Color(0xFF198754), borderRadius: BorderRadius.circular(8)),
                    child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
            onTap: () => _open(it['path'].toString(), (it['title'] ?? '').toString(), external: it['external'] == true),
          ),
        );
      }).toList(),
    );
  }
}
