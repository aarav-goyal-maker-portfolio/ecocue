/// Drop-in replacement for `package:http/http.dart` whose top-level calls
/// carry a default timeout, so no request can hang a spinner forever
/// (41 of the app's 61 HTTP calls previously had no timeout at all).
///
/// Usage: `import 'package:ecohealth/services/timed_http.dart' as http;`
/// Everything else from package:http (Response, MultipartRequest, …) is
/// re-exported unchanged. An explicit *shorter* `.timeout(...)` at a call
/// site still fires first; a site that needs LONGER than [defaultTimeout]
/// must import package:http directly (token_manager does — 30s refreshes).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as base;

export 'package:http/http.dart'
    hide get, post, put, delete, patch, head, read, readBytes;

const Duration defaultTimeout = Duration(seconds: 20);

Future<base.Response> get(Uri url, {Map<String, String>? headers}) =>
    base.get(url, headers: headers).timeout(defaultTimeout);

Future<base.Response> post(Uri url,
        {Map<String, String>? headers, Object? body, Encoding? encoding}) =>
    base
        .post(url, headers: headers, body: body, encoding: encoding)
        .timeout(defaultTimeout);

Future<base.Response> put(Uri url,
        {Map<String, String>? headers, Object? body, Encoding? encoding}) =>
    base
        .put(url, headers: headers, body: body, encoding: encoding)
        .timeout(defaultTimeout);

Future<base.Response> delete(Uri url,
        {Map<String, String>? headers, Object? body, Encoding? encoding}) =>
    base
        .delete(url, headers: headers, body: body, encoding: encoding)
        .timeout(defaultTimeout);

Future<base.Response> patch(Uri url,
        {Map<String, String>? headers, Object? body, Encoding? encoding}) =>
    base
        .patch(url, headers: headers, body: body, encoding: encoding)
        .timeout(defaultTimeout);

Future<base.Response> head(Uri url, {Map<String, String>? headers}) =>
    base.head(url, headers: headers).timeout(defaultTimeout);

Future<String> read(Uri url, {Map<String, String>? headers}) =>
    base.read(url, headers: headers).timeout(defaultTimeout);

Future<Uint8List> readBytes(Uri url, {Map<String, String>? headers}) =>
    base.readBytes(url, headers: headers).timeout(defaultTimeout);
