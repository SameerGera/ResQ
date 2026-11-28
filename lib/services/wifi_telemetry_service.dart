import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../core/protocol/json_telemetry_decoder.dart';
import '../core/protocol/recovery_backoff.dart';
import '../core/protocol/session_ordering.dart';
import '../core/protocol/wifi_transport.dart';

enum WifiLinkPhase {
  disconnected,
  connecting,
  ready,
  recovering,
  disconnecting,
  error,
}

final class WifiLinkUpdate {
  const WifiLinkUpdate({
    required this.generation,
    required this.phase,
    required this.endpoint,
    this.document,
    this.httpStatus,
    this.decodeRejected = false,
    this.duplicateSequence = false,
    this.obsoleteSequence = false,
    this.bootChanged = false,
    this.nextRetryDelay,
    this.lastSuccessAt,
    this.errorMessage,
  });

  final int generation;
  final WifiLinkPhase phase;
  final Uri endpoint;
  final JsonTelemetryDocument? document;
  final int? httpStatus;
  final bool decodeRejected;
  final bool duplicateSequence;
  final bool obsoleteSequence;
  final bool bootChanged;
  final Duration? nextRetryDelay;
  final DateTime? lastSuccessAt;
  final String? errorMessage;
}

/// Single application-level SoftAP HTTP poller.
final class WifiTelemetryService {
  WifiTelemetryService({
    JsonTelemetryDecoder decoder = const JsonTelemetryDecoder(),
    HttpClient Function()? clientFactory,
    RecoveryBackoff? backoff,
    SessionOrdering? ordering,
    SessionGeneration? session,
    Duration Function()? monotonicNow,
  }) : _decoder = decoder,
       _clientFactory = clientFactory ?? HttpClient.new,
       _backoff = backoff ?? RecoveryBackoff(),
       _ordering = ordering ?? SessionOrdering(),
       _session = session ?? SessionGeneration(),
       _monotonicNow = monotonicNow;

  final JsonTelemetryDecoder _decoder;
  final HttpClient Function() _clientFactory;
  final RecoveryBackoff _backoff;
  final SessionOrdering _ordering;
  final SessionGeneration _session;
  final _updates = StreamController<WifiLinkUpdate>.broadcast();
  final _clock = Stopwatch()..start();
  final Duration Function()? _monotonicNow;
  Duration get _now => _monotonicNow?.call() ?? _clock.elapsed;

  Timer? _timer;
  HttpClient? _client;
  bool _foreground = true;
  bool _requested = false;
  bool _inFlight = false;
  bool _disposed = false;
  Duration _notBefore = Duration.zero;
  WifiLinkPhase _phase = WifiLinkPhase.disconnected;
  DateTime? _lastSuccessAt;

  Stream<WifiLinkUpdate> get updates => _updates.stream;
  Uri get endpoint => WifiTransport.defaultUri;
  int get generation => _session.generation;

  void setForeground(bool foreground) {
    if (_disposed || foreground == _foreground) return;
    _foreground = foreground;
    if (!foreground) {
      _cancelWork();
    } else if (_requested) {
      _beginPolling();
    }
  }

  Future<void> connect([Uri? uri]) async {
    if (_disposed ||
        (uri != null && !WifiTransport.isApprovedEndpoint(uri)) ||
        _requested) {
      return;
    }
    _requested = true;
    if (_foreground) _beginPolling();
  }

  void _beginPolling() {
    _session.begin();
    _phase = WifiLinkPhase.connecting;
    _emit();
    _schedulePoll();
  }

  Future<void> stop() async {
    if (_disposed) return;
    _requested = false;
    _cancelWork();
    _backoff.reset();
    _lastSuccessAt = null;
    _phase = WifiLinkPhase.disconnected;
    _emit();
  }

  void _cancelWork() {
    _session.cancel();
    _timer?.cancel();
    _timer = null;
    _closeClient();
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _cancelWork();
    await _updates.close();
  }

  void _closeClient() {
    _client?.close(force: true);
    _client = null;
  }

  void _schedulePoll() {
    if (!_session.isActive || _inFlight || _timer != null) return;
    final generation = _session.generation;
    final delay = _notBefore - _now;
    _timer = Timer(delay.isNegative ? Duration.zero : delay, () {
      _timer = null;
      unawaited(_poll(generation));
    });
  }

  Future<void> _poll(int generation) async {
    if (!_session.accepts(generation) || _inFlight) return;
    _inFlight = true;
    _notBefore = _now + WifiTransport.pollInterval;
    try {
      final client = _client ??= _clientFactory()
        ..connectionTimeout = WifiTransport.connectTimeout
        ..maxConnectionsPerHost = 1
        ..findProxy = ((_) => 'DIRECT')
        ..autoUncompress = false;
      final document = await _request(client).timeout(
        WifiTransport.requestTimeout,
        onTimeout: () {
          if (identical(_client, client)) _closeClient();
          throw TimeoutException('telemetry request deadline');
        },
      );
      if (_session.accepts(generation)) _accept(document);
    } on _ResponseRejected catch (error) {
      _fail(
        generation,
        error.message,
        status: error.status,
        retryAfter: error.retryAfter,
      );
    } on FormatException catch (error) {
      _fail(
        generation,
        error.message,
        status: HttpStatus.ok,
        decodeRejected: true,
      );
    } on TimeoutException {
      _fail(generation, 'telemetry request timed out');
    } catch (_) {
      _fail(generation, 'telemetry network error');
    } finally {
      _inFlight = false;
      _schedulePoll();
    }
  }

  Future<JsonTelemetryDocument> _request(HttpClient client) async {
    final request = await client.getUrl(endpoint);
    if (!identical(_client, client)) {
      request.abort();
      throw const _ResponseRejected('telemetry request cancelled');
    }
    request.followRedirects = false;
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
    request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache, no-store');
    final response = await request.close();
    if (!identical(_client, client)) {
      throw const _ResponseRejected('telemetry request cancelled');
    }
    final status = response.statusCode;
    if (status != HttpStatus.ok) {
      final retry = status == HttpStatus.tooManyRequests
          ? RecoveryBackoff.retryAfter(
              response.headers[HttpHeaders.retryAfterHeader]?.firstOrNull,
              DateTime.now(),
            )
          : null;
      throw _ResponseRejected(
        'HTTP $status',
        status: status,
        retryAfter: retry,
      );
    }
    final encoding = response.headers.value(HttpHeaders.contentEncodingHeader);
    if (encoding != null && encoding.toLowerCase() != 'identity') {
      throw const FormatException('unsupported telemetry content encoding');
    }
    if (response.contentLength > WifiTransport.maxBodyBytes) {
      throw const FormatException('telemetry body exceeds byte limit');
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response) {
      if (chunk.length > WifiTransport.maxBodyBytes - bytes.length) {
        // Close before leaving the stream so a peer cannot keep draining.
        if (identical(_client, client)) _closeClient();
        throw const FormatException('telemetry body exceeds byte limit');
      }
      bytes.add(chunk);
    }
    final String body;
    try {
      body = utf8.decode(bytes.takeBytes());
    } on FormatException {
      throw const FormatException('invalid UTF-8 telemetry');
    }
    return switch (_decoder.decode(body)) {
      JsonDecodeSuccess(:final document) => document,
      JsonDecodeFailure(:final reason) => throw FormatException(reason),
    };
  }

  void _accept(JsonTelemetryDocument document) {
    final decision = _ordering.accept(
      bootId: document.deviceInfo.bootIdentifier,
      sequence: document.sequence,
    );
    if (decision == SequenceDecision.duplicate ||
        decision == SequenceDecision.obsolete) {
      _emit(status: HttpStatus.ok, decision: decision);
      return;
    }
    _backoff.reset();
    _lastSuccessAt = DateTime.now();
    _phase = WifiLinkPhase.ready;
    _emit(
      status: HttpStatus.ok,
      document: document,
      decision: decision,
      decodeRejected: document.hasInvalidSensor,
      error: document.hasInvalidSensor
          ? 'invalid telemetry sensor section'
          : null,
    );
  }

  void _fail(
    int generation,
    String message, {
    int? status,
    bool decodeRejected = false,
    Duration? retryAfter,
  }) {
    if (!_session.accepts(generation)) return;
    _closeClient();
    final backoff = _backoff.nextFailure();
    final delay = retryAfter != null && retryAfter > backoff
        ? retryAfter
        : backoff;
    _notBefore = _now + delay;
    _phase = WifiLinkPhase.recovering;
    _emit(
      status: status,
      error: message,
      decodeRejected: decodeRejected,
      nextRetryDelay: delay,
    );
  }

  void _emit({
    JsonTelemetryDocument? document,
    int? status,
    bool decodeRejected = false,
    SequenceDecision? decision,
    Duration? nextRetryDelay,
    String? error,
  }) {
    _updates.add(
      WifiLinkUpdate(
        generation: _session.generation,
        phase: _phase,
        endpoint: endpoint,
        document: document,
        httpStatus: status,
        decodeRejected: decodeRejected,
        duplicateSequence: decision == SequenceDecision.duplicate,
        obsoleteSequence: decision == SequenceDecision.obsolete,
        bootChanged: decision == SequenceDecision.bootReset,
        nextRetryDelay: nextRetryDelay,
        lastSuccessAt: _lastSuccessAt,
        errorMessage: error,
      ),
    );
  }
}

final class _ResponseRejected implements Exception {
  const _ResponseRejected(this.message, {this.status, this.retryAfter});

  final String message;
  final int? status;
  final Duration? retryAfter;
}
