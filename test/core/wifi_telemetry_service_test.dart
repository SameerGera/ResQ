import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/core/protocol/recovery_backoff.dart';
import 'package:resqsense/core/protocol/wifi_transport.dart';
import 'package:resqsense/data/history/memory_history_store.dart';
import 'package:resqsense/data/models/detection_event.dart';
import 'package:resqsense/data/models/sensor_packets.dart';
import 'package:resqsense/data/repositories/rescue_repository.dart';
import 'package:resqsense/services/alarm_service.dart';
import 'package:resqsense/services/wifi_telemetry_service.dart';

void main() {
  testWidgets(
    'generic HTTP telemetry reaches the repository, alarm and history',
    (tester) async {
      // The widget test uses a fake clock and has no Android plugin host.
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('vibration'),
        (call) async => call.method == 'hasVibrator' ? false : null,
      );
      messenger.setMockMessageHandler(
        'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
        (_) async => const StandardMessageCodec().encodeMessage([null]),
      );
      Map<String, Object?> positive(int episode, int distance) => {
        'health': 1,
        'target': 255,
        'detectionEpisode': episode,
        'genericPresence': true,
        'genericDistanceCm': distance,
      };
      final session = _Session(tester, [
        Future.value(_telemetry(1, positive(1, 159))),
        Future.value(_telemetry(2, positive(1, 146))),
        Future.value(
          _telemetry(3, {'health': 3, 'target': 255, 'detectionEpisode': 1}),
        ),
        Future.value(_telemetry(4, positive(1, 43))),
        Future.value(
          _telemetry(5, {
            'health': 1,
            'target': 0,
            'detectionEpisode': 1,
            'genericPresence': false,
            'genericDistanceCm': null,
          }),
        ),
        Future.value(_telemetry(6, positive(2, 35))),
      ]);
      final player = _RadarTestPlayer();
      final store = MemoryHistoryStore();
      final repository = RescueRepository(
        telemetry: session.service,
        history: store,
        alarmService: AlarmService(player: player),
      );
      await repository.connect();
      await tester.pump(Duration.zero);
      expect(repository.current.presence, RadarPresence.detected);
      expect(repository.current.radar?.genericDistanceCm, 159);
      expect(repository.current.alarmStatus, AlarmStatus.unacknowledged);
      expect(player.resumeCalls, 1);
      await repository.acknowledgeAlarm();
      await tester.pump(WifiTransport.pollInterval);
      expect(repository.current.radar?.genericDistanceCm, 146);
      expect(repository.current.alarmStatus, AlarmStatus.acknowledged);
      await tester.pump(WifiTransport.pollInterval);
      expect(repository.current.presence, RadarPresence.unavailable);
      expect(repository.current.radar, isNull);
      await tester.pump(WifiTransport.pollInterval);
      expect(player.resumeCalls, 1);
      await tester.pump(WifiTransport.pollInterval);
      expect(repository.current.presence, RadarPresence.notDetected);
      await tester.pump(WifiTransport.pollInterval);
      expect(player.resumeCalls, 2);
      final events = await store.detections(limit: 10, offset: 0);
      expect(events.map((event) => event.genericDistanceCm), [159, 35]);
      expect(
        events.map((event) => event.target),
        everyElement(TargetState.unknown),
      );
      await repository.disconnect();
      expect(repository.current.presence, RadarPresence.unavailable);
      // Polling is stopped. Let platform and stream teardown finish outside
      // the widget test's fake-async clock.
      await tester.runAsync(repository.dispose);
    },
  );
  test('endpoint allowlist uses the approved host, transport, and path', () {
    expect(WifiTransport.isApprovedEndpoint(WifiTransport.defaultUri), isTrue);
    for (final input in [
      'http://example.org/telemetry',
      'http://192.168.4.2/telemetry',
      'https://192.168.4.1/telemetry',
      'http://192.168.4.1:8080/telemetry',
      'http://user@192.168.4.1/telemetry',
      'http://192.168.4.1/status',
      'http://192.168.4.1/telemetry?override=1',
    ]) {
      expect(
        WifiTransport.isApprovedEndpoint(Uri.parse(input)),
        isFalse,
        reason: input,
      );
    }
  });

  test(
    'Retry-After handles seconds, HTTP dates, limits, and malformed values',
    () {
      final now = DateTime.utc(2026, 11, 28, 12);
      expect(
        RecoveryBackoff.retryAfter('25', now),
        const Duration(seconds: 25),
      );
      expect(
        RecoveryBackoff.retryAfter(
          HttpDate.format(now.add(const Duration(seconds: 5))),
          now,
        ),
        const Duration(seconds: 5),
      );
      expect(
        RecoveryBackoff.retryAfter('999999999999999999999', now),
        RecoveryBackoff.maxRetryAfter,
      );
      expect(RecoveryBackoff.retryAfter('bad date', now), isNull);
    },
  );

  testWidgets('redirect responses are closed and never followed', (
    tester,
  ) async {
    final response = _Response(
      HttpStatus.found,
      headers: {
        HttpHeaders.locationHeader: ['http://example.org/telemetry'],
      },
    );
    final session = _Session(tester, [Future.value(response)]);
    await session.service.connect();
    // Dispatch the poll's zero-duration timer without advancing the clock.
    await tester.pump(Duration.zero);
    expect(session.requests.single.followRedirects, isFalse);
    expect(session.clients.single.closed, isTrue);
    expect(session.updates.last.httpStatus, HttpStatus.found);
    expect(session.updates.last.document, isNull);
    await session.service.dispose();
  });

  testWidgets(
    'oversized and unfinished bodies preserve unavailable telemetry',
    (tester) async {
      // Keep early stream cancellation on the test's fake-async clock.
      final oversized = StreamController<List<int>>(onCancel: () async {})
        ..add(List<int>.filled(WifiTransport.maxBodyBytes + 1, 0));
      unawaited(oversized.close());
      final stalled = StreamController<List<int>>();
      final session = _Session(tester, [
        Future.value(_Response(HttpStatus.ok, stream: oversized.stream)),
        Future.value(_Response(HttpStatus.ok, stream: stalled.stream)),
      ]);
      await session.service.connect();
      await tester.pump(Duration.zero);
      expect(session.updates.last.decodeRejected, isTrue);
      expect(session.clients.first.closed, isTrue);
      await session.service.connect();
      await tester.pump(const Duration(milliseconds: 999));
      expect(session.requests, hasLength(1));
      await tester.pump(const Duration(milliseconds: 1));
      expect(session.requests, hasLength(2));
      await tester.pump(WifiTransport.requestTimeout);
      expect(session.updates.last.errorMessage, contains('timed out'));
      expect(session.updates.last.lastSuccessAt, isNull);
      expect(session.clients.last.closed, isTrue);
      await stalled.close();
      await session.service.dispose();
    },
  );

  testWidgets(
    '429 cooldown survives reconnect and repeated connect cannot poll',
    (tester) async {
      final session = _Session(tester, [
        Future.value(
          _Response(
            HttpStatus.tooManyRequests,
            headers: {
              HttpHeaders.retryAfterHeader: ['5'],
            },
          ),
        ),
        Future.value(_telemetry(1)),
      ]);
      await session.service.connect();
      await tester.pump(Duration.zero);
      expect(session.updates.last.nextRetryDelay, const Duration(seconds: 5));
      await session.service.stop();
      await session.service.connect();
      await session.service.connect();
      await tester.pump(const Duration(milliseconds: 4999));
      expect(session.requests, hasLength(1));
      await tester.pump(const Duration(milliseconds: 1));
      expect(session.requests, hasLength(2));
      expect(session.updates.last.document?.sequence, 1);
      await session.service.dispose();
    },
  );

  testWidgets('late response and duplicate do not publish fresh telemetry', (
    tester,
  ) async {
    final late = Completer<HttpClientResponse>();
    final session = _Session(tester, [
      Future.value(_telemetry(10)),
      late.future,
      Future.value(_telemetry(10)),
      Future.value(_telemetry(11)),
    ]);
    await session.service.connect();
    await tester.pump(Duration.zero);
    expect(session.updates.last.document?.sequence, 10);
    await tester.pump(WifiTransport.pollInterval);
    expect(session.requests, hasLength(2));
    session.service.setForeground(false);
    late.complete(_telemetry(11));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      session.updates.where((update) => update.document != null),
      hasLength(1),
    );
    expect(session.clients.first.closed, isTrue);
    session.service.setForeground(true);
    await tester.pump(const Duration(milliseconds: 500));
    expect(session.updates.last.duplicateSequence, isTrue);
    expect(session.updates.last.document, isNull);
    await tester.pump(WifiTransport.pollInterval);
    expect(session.updates.last.document?.sequence, 11);
    await session.service.dispose();
  });
}

_Response _telemetry(int sequence, [Map<String, Object?>? radar]) => _Response(
  HttpStatus.ok,
  stream: Stream.value(
    utf8.encode(
      jsonEncode({
        'protocolVersion': 1,
        'bootId': 'boot-a',
        'sequence': sequence,
        'uptimeMs': 100,
        'radar': radar ?? {'health': 1, 'target': 0, 'detectionEpisode': 0},
      }),
    ),
  ),
);

final class _RadarTestPlayer implements AudioPlayer {
  int resumeCalls = 0;
  @override
  Future<void> setSource(Source source) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
  @override
  Future<void> resume() async {
    resumeCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Session {
  _Session(WidgetTester tester, List<Future<HttpClientResponse>> responses) {
    final startedAt = tester.binding.clock.now();
    final pending = responses.iterator;
    service = WifiTelemetryService(
      monotonicNow: () => tester.binding.clock.now().difference(startedAt),
      clientFactory: () {
        final client = _Client(() {
          if (!pending.moveNext()) throw StateError('Unexpected request');
          final request = _Request(pending.current);
          requests.add(request);
          return request;
        });
        clients.add(client);
        return client;
      },
    );
    service.updates.listen(updates.add);
  }

  late final WifiTelemetryService service;
  final clients = <_Client>[];
  final requests = <_Request>[];
  final updates = <WifiLinkUpdate>[];
}

final class _Client implements HttpClient {
  _Client(this._makeRequest);

  final _Request Function() _makeRequest;
  bool closed = false;
  @override
  Duration? connectionTimeout;
  @override
  int? maxConnectionsPerHost;
  @override
  String Function(Uri)? findProxy;
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _makeRequest();
  @override
  void close({bool force = false}) => closed = true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Request implements HttpClientRequest {
  _Request(this._response);

  final Future<HttpClientResponse> _response;
  @override
  final HttpHeaders headers = _Headers({});
  @override
  bool followRedirects = true;
  @override
  Future<HttpClientResponse> close() => _response;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Response extends StreamView<List<int>>
    implements HttpClientResponse {
  _Response(
    this.statusCode, {
    Map<String, List<String>> headers = const {},
    Stream<List<int>> stream = const Stream.empty(),
  }) : headers = _Headers(headers),
       super(stream);

  @override
  final int statusCode;
  @override
  final HttpHeaders headers;
  @override
  int get contentLength => -1;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Headers implements HttpHeaders {
  _Headers(this._values);

  final Map<String, List<String>> _values;
  @override
  List<String>? operator [](String name) => _values[name];
  @override
  String? value(String name) => _values[name]?.single;
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _values[name] = [value.toString()];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
