import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Answers HTTP calls from a function so tests never touch the network.
/// Return a JSON-encodable body, or null for a 404.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);
  final Object? Function(Uri uri) handler;
  final List<Uri> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options.uri);
    final body = handler(options.uri);
    if (body == null) {
      return ResponseBody.fromString(
        '{}',
        404,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio fakeDio(Object? Function(Uri uri) handler) {
  final dio = Dio();
  dio.httpClientAdapter = FakeAdapter(handler);
  return dio;
}

/// A Dio that fails every request (offline).
Dio offlineDio() => fakeDio((_) => null);

Map<String, dynamic> track(String title, String artist, {String? pic}) => {
  'title': title,
  'duration': 200,
  'artist': {'name': artist, 'picture_medium': ?pic},
};

Map<String, dynamic> deezerList(List<Map<String, dynamic>> items) => {
  'data': items,
};
