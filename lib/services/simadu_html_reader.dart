import 'dart:async';
import 'dart:convert';

import 'package:webview_flutter/webview_flutter.dart';

class SimaduHtmlReader {
  final WebViewController controller = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (request) {
          final uri = Uri.tryParse(request.url);
          return uri != null && uri.scheme == 'https'
              ? NavigationDecision.navigate
              : NavigationDecision.prevent;
        },
      ),
    );

  Future<String> capture(String url) async {
    await controller.loadRequest(Uri.parse(url));

    for (var attempt = 0; attempt < 60; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));

      try {
        final result = await controller.runJavaScriptReturningResult('''
          JSON.stringify({
            title: document.title || '',
            text: document.body ? document.body.innerText : '',
            html: document.body ? document.body.outerHTML : ''
          })
        ''');
        dynamic page = jsonDecode(result.toString());
        if (page is String) page = jsonDecode(page);
        if (page is! Map) continue;

        final title = page['title']?.toString() ?? '';
        final text = page['text']?.toString() ?? '';
        final html = page['html']?.toString() ?? '';
        final challenge = RegExp(
          r'just a moment|verify you are human|security check',
          caseSensitive: false,
        ).hasMatch('$title $text');
        final hasStudentLabels =
            RegExp(r'\bnama\b', caseSensitive: false).hasMatch(text) &&
            RegExp(r'\bnim\b', caseSensitive: false).hasMatch(text);

        if (!challenge && hasStudentLabels && html.length > 100) return html;
      } on FormatException {
        // The WebView may still be showing its initial blank document.
      } on Exception {
        // Keep polling while navigation or JavaScript initialization completes.
      }
    }

    throw TimeoutException(
      'Data biodata KTM belum berhasil dimuat dari SIMADU. Periksa koneksi lalu coba lagi.',
    );
  }
}
