import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kayuh/kayuh.dart';
import 'package:material_ui/material_ui.dart';

class _TestTileHttpOverrides extends HttpOverrides {
  static final List<int> _transparentPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _FakeHttpClient(_transparentPng);
  }
}

class _FakeHttpClient implements HttpClient {
  final List<int> _bytes;
  _FakeHttpClient(this._bytes);

  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeRequest(_bytes);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeRequest(_bytes);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRequest implements HttpClientRequest {
  final List<int> _bytes;
  _FakeRequest(this._bytes);

  @override
  bool followRedirects = true;

  @override
  bool persistentConnection = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  final HttpHeaders headers = _FakeHeaders();

  @override
  Future<void> addStream(Stream<List<int>> stream) => stream.drain();

  @override
  Future<HttpClientResponse> close() async => _FakeResponse(_bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  final List<int> _bytes;
  _FakeResponse(this._bytes);

  @override
  final HttpHeaders headers = _FakeHeaders();

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  String get reasonPhrase => 'OK';

  @override
  int get statusCode => 200;

  @override
  int get contentLength => _bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_bytes).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Formatters', () {
    test('formatDistance memformat meter dan kilometer', () {
      expect(formatDistance(450), '450 m');
      expect(formatDistance(1500), '1,50 km');
    });

    test('formatDuration memformat menit dan jam', () {
      expect(formatDuration(95), '01:35');
      expect(formatDuration(3665), '1:01:05');
    });
  });

  group('ActivityMode', () {
    test('nilai dasar mode tersedia', () {
      expect(ActivityMode.values.length, 5);
      expect(ActivityMode.sepeda.label, isNotEmpty);
    });
  });

  testWidgets('Putar ulang 3D membuka halaman flyover tanpa error', (tester) async {
    HttpOverrides.global = _TestTileHttpOverrides();
    addTearDown(() => HttpOverrides.global = null);

    final now = DateTime(2026, 12, 25, 8, 0);
    final points = List.generate(
      10,
      (i) => TrackPoint(
        lat: -0.9492 + i * 0.001,
        lng: 100.3543 + i * 0.001,
        elevation: 10.0 + i,
        timestamp: now.add(Duration(seconds: i * 10)),
      ),
    );
    final activity = ActivityModel(
      title: 'Bersepeda pagi',
      sportType: 'Sepeda',
      startTime: now,
      durationSeconds: 90,
      distanceMeters: 1500,
      avgSpeedKmh: 20,
      maxSpeedKmh: 28,
      elevationGainMeters: 9,
      points: points,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ActivityDetailScreen(
          activity: activity,
          settings: const AppSettings(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final button = find.byIcon(Icons.play_arrow_rounded).first;
    expect(button, findsOneWidget);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('3D'), findsOneWidget);
  });
}
