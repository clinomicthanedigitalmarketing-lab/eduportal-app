import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../config.dart';

/// Opens a page of the EduPortal website inside the app, already logged in.
/// Supports camera (exam webcam), location (GPS attendance), file upload and download.
class WebPageScreen extends StatefulWidget {
  final String path;
  final String title;
  final bool requiresLogin;

  /// For "Join lecture": when the page sends the user to Zoom / Meet, close this screen
  final bool closeOnExternal;

  const WebPageScreen({super.key, required this.path, required this.title, this.requiresLogin = true, this.closeOnExternal = false});

  @override
  State<WebPageScreen> createState() => _WebPageScreenState();
}

class _WebPageScreenState extends State<WebPageScreen> {
  InAppWebViewController? _web;
  String? _startUrl;
  String? _error;
  String _title = '';
  double _progress = 0;
  bool _loadedOnce = false;

  late final String _host = Uri.parse(kBaseUrl).host;

  @override
  void initState() {
    super.initState();
    _title = widget.title;
    _prepare();
  }

  Future<void> _prepare() async {
    setState(() {
      _error = null;
      _startUrl = null; // a fresh one-time link is needed every time
    });
    try {
      final url = widget.requiresLogin ? await Api.webLink(widget.path) : '$kBaseUrl${widget.path}';
      if (mounted) setState(() => _startUrl = url);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  bool _isOwnSite(Uri? uri) => uri != null && uri.host == _host && (uri.scheme == 'https' || uri.scheme == 'http');

  Future<void> _openOutside(Uri uri) async {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (widget.closeOnExternal && !_loadedOnce && mounted) {
      Navigator.of(context).pop();
    }
  }

  /// Downloads a file (certificate, material, document) using the logged-in session, then opens it
  Future<void> _download(Uri uri, String? suggestedName) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Downloading...')));
    try {
      final cookies = await CookieManager.instance().getCookies(url: WebUri(uri.toString()));
      final cookieHeader = cookies.map((c) => '${c.name}=${c.value}').join('; ');
      final res = await http.get(uri, headers: {'Cookie': cookieHeader});
      if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');

      var name = suggestedName;
      final disposition = res.headers['content-disposition'];
      if ((name == null || name.isEmpty) && disposition != null) {
        final match = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);
        name = match?.group(1);
      }
      name = (name == null || name.isEmpty) ? 'download-${DateTime.now().millisecondsSinceEpoch}' : name;

      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(res.bodyBytes);
      messenger.hideCurrentSnackBar();
      await OpenFilex.open(file.path);
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text('Download failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (_web != null && await _web!.canGoBack()) {
          await _web!.goBack();
        } else {
          navigator.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_title, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: () => _web?.reload(), tooltip: 'Reload'),
            IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(context).pop(), tooltip: 'Close'),
          ],
          bottom: _progress < 1 && _startUrl != null
              ? PreferredSize(preferredSize: const Size.fromHeight(3), child: LinearProgressIndicator(value: _progress, minHeight: 3, color: kGold))
              : null,
        ),
        body: _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _prepare, child: const Text('Try again')),
                  ]),
                ),
              )
            : _startUrl == null
                ? const Center(child: CircularProgressIndicator())
                : InAppWebView(
                    initialUrlRequest: URLRequest(url: WebUri(_startUrl!)),
                    initialSettings: InAppWebViewSettings(
                      javaScriptEnabled: true,
                      mediaPlaybackRequiresUserGesture: false,
                      allowsInlineMediaPlayback: true,
                      geolocationEnabled: true,
                      useShouldOverrideUrlLoading: true,
                      useOnDownloadStart: true,
                      supportMultipleWindows: false,
                      javaScriptCanOpenWindowsAutomatically: false,
                      supportZoom: false,
                    ),
                    onWebViewCreated: (controller) => _web = controller,
                    onProgressChanged: (controller, progress) => setState(() => _progress = progress / 100),
                    onLoadStop: (controller, url) async {
                      _loadedOnce = true;
                      final t = await controller.getTitle();
                      if (t != null && t.isNotEmpty && mounted) {
                        setState(() => _title = t.split(' - ').first);
                      }
                    },
                    // Webcam for online exams
                    onPermissionRequest: (controller, request) async {
                      final needsCamera = request.resources.contains(PermissionResourceType.CAMERA) ||
                          request.resources.contains(PermissionResourceType.CAMERA_AND_MICROPHONE);
                      final needsMic = request.resources.contains(PermissionResourceType.MICROPHONE) ||
                          request.resources.contains(PermissionResourceType.CAMERA_AND_MICROPHONE);
                      if (needsCamera) await Permission.camera.request();
                      if (needsMic) await Permission.microphone.request();
                      return PermissionResponse(resources: request.resources, action: PermissionResponseAction.GRANT);
                    },
                    // GPS for classroom attendance
                    onGeolocationPermissionsShowPrompt: (controller, origin) async {
                      final status = await Permission.locationWhenInUse.request();
                      return GeolocationPermissionShowPromptResponse(origin: origin, allow: status.isGranted, retain: true);
                    },
                    // Zoom / Meet / other websites open outside the app
                    shouldOverrideUrlLoading: (controller, action) async {
                      final uri = action.request.url;
                      if (uri == null) return NavigationActionPolicy.ALLOW;
                      if (_isOwnSite(uri) || uri.scheme == 'about' || uri.scheme == 'data' || uri.scheme == 'blob') {
                        return NavigationActionPolicy.ALLOW;
                      }
                      await _openOutside(uri);
                      return NavigationActionPolicy.CANCEL;
                    },
                    onDownloadStartRequest: (controller, request) async {
                      await _download(request.url, request.suggestedFilename);
                    },
                    onReceivedError: (controller, request, error) {
                      if (request.isForMainFrame == true && mounted) {
                        setState(() => _error = 'Could not open the page. Check your internet and try again.');
                      }
                    },
                  ),
      ),
    );
  }
}
