import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// 사용자에게 보여줄 메시지를 담은 서버 통신 오류.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;

  /// 서버에 닿지 못했으면 null.
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiClient {
  ApiClient({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client();

  static const _timeout = Duration(seconds: 10);

  /// 사진은 느린 통신망에서 오래 걸릴 수 있다.
  static const _fileTimeout = Duration(seconds: 60);

  final String baseUrl;
  final http.Client _client;

  Future<Map<String, dynamic>> get(String path, {String? token}) =>
      _send('GET', path, token: token);

  Future<Map<String, dynamic>> post(
    String path, {
    required Map<String, dynamic> body,
    String? token,
  }) => _send('POST', path, body: body, token: token);

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) => _send('PUT', path, body: body, token: token);

  Future<Map<String, dynamic>> delete(String path, {String? token}) =>
      _send('DELETE', path, token: token);

  Future<Map<String, dynamic>> putFile(
    String path, {
    required Uint8List bytes,
    String? token,
  }) async {
    final request = _request('PUT', path, token)
      ..headers['Content-Type'] = 'application/octet-stream'
      ..bodyBytes = bytes;
    return _readJson(await _execute(request, _fileTimeout));
  }

  Future<Uint8List> getFile(String path, {String? token}) async {
    final request = _request('GET', path, token);
    return (await _execute(request, _fileTimeout)).bodyBytes;
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final request = _request(method, path, token);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _readJson(await _execute(request, _timeout));
  }

  http.Request _request(String method, String path, String? token) {
    final request = http.Request(method, Uri.parse('$baseUrl$path'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    return request;
  }

  /// 성공한 응답만 돌려주고, 나머지는 [ApiException]으로 바꾼다.
  Future<http.Response> _execute(http.Request request, Duration timeout) async {
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on TimeoutException {
      throw const ApiException('서버가 응답하지 않아요.');
    } on http.ClientException {
      throw const ApiException('서버에 연결하지 못했어요.');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }
    final error = _decode(response.bodyBytes)?['error'];
    throw ApiException(
      error is String ? error : '요청을 처리하지 못했어요.',
      statusCode: response.statusCode,
    );
  }

  Map<String, dynamic> _readJson(http.Response response) {
    if (response.statusCode == 204) return const {};
    return _decode(response.bodyBytes) ??
        (throw const ApiException('서버 응답을 읽지 못했어요.'));
  }

  Map<String, dynamic>? _decode(List<int> bytes) {
    try {
      final json = jsonDecode(utf8.decode(bytes));
      return json is Map<String, dynamic> ? json : null;
    } on FormatException {
      return null;
    }
  }
}
