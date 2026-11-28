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

/// Single application-level SoftAP HTTP poller. dart:io only.
final class WifiTelemetryService {
  WifiTelemetryService({
    JsonTelemetryDecoder decoder = const JsonTelemetryDecoder(),
    HttpClient? client,
    RecoveryBackoff? backoff,
    SessionOrdering? ordering,
    SessionGeneration? session,
  }) : _decoder = decoder,
       _client = client ?? HttpClient(),
       _backoff = backoff ?? RecoveryBackoff(),
       _ordering = ordering ?? SessionOrdering(),
       _session = session ?? SessionGeneration() {
    _client.connectionTimeout = WifiTransport.connectTimeout;
    _client.idleTimeout = WifiTransport.responseTimeout;
    _client.maxConnectionsPerHost = 1;
  }

  final JsonTelemetryDecoder _decoder;
  final HttpClient _client;
  final RecoveryBackoff _backoff;
  final SessionOrdering _ordering;
  final SessionGeneration _session;
  final _updates = StreamController<WifiLinkUpdate>.broadcast();

  Stream<WifiLinkUpdate> get updates => _updates.stream;

  Timer? _pollTimer;
  Timer? _recoveryTimer;
  bool _foreground = true;
  bool _inFlight = false;
  bool _disposed = false;
  Uri _endpoint = WifiTransport.defaultUri;
  WifiLinkPhase _phase = WifiLinkPhase.disconnected;
  DateTime? _lastSuccessAt;
  Duration? _nextRetryDelay;

  Uri get endpoint => _endpoint;

  void setEndpoint(Uri uri) {
    _endpoint = uri;
  }

  void setForeground(bool foreground) {
    _foreground = foreground;
    if (!foreground) {
      _recoveryTimer?.cancel();
      _recoveryTimer = null;
      return;
    }
    if (_session.isActive &&
        _phase == WifiLinkPhase.recovering &&
        _recoveryTimer == null) {
      _rescheduleCurrentBackoff(_session.generation);
    }
  }

  Future<void> connect([Uri? uri]) async {
    if (_disposed) {
      return;
    }
    if (uri != null) {
      _endpoint = uri;
    }
    await stop();
    final generation = _session.begin();
    _ordering.reset();
    _backoff.reset();
    _nextRetryDelay = null;
    _phase = WifiLinkPhase.connecting;
    _emit(
      WifiLinkUpdate(
        generation: generation,
        phase: _phase,
        endpoint: _endpoint,
      ),
    );
    _startPoll(generation);
    unawaited(_poll(generation));
  }

  Future<void> stop() async {
    _cancelTimers();
    final generation = _session.cancel();
    _backoff.reset();
    _nextRetryDelay = null;
    if (_phase != WifiLinkPhase.disconnected) {
      _phase = WifiLinkPhase.disconnecting;
      _emit(
        WifiLinkUpdate(
          generation: generation,
          phase: _phase,
          endpoint: _endpoint,
        ),
      );
    }
    _phase = WifiLinkPhase.disconnected;
    _emit(
      WifiLinkUpdate(
        generation: generation,
        phase: _phase,
        endpoint: _endpoint,
      ),
    );
  }

  Future<void> dispose() async {
    _disposed = true;
    await stop();
    _client.close(force: true);
    await _updates.close();
  }

  void _startPoll(int generation) {
    _pollTimer?.cancel();
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
    _pollTimer = Timer.periodic(WifiTransport.pollInterval, (_) {
      unawaited(_poll(generation));
    });
  }

  void _cancelTimers() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
  }

  void _rescheduleCurrentBackoff(int generation) {
    if (!_session.accepts(generation) || !_foreground || _disposed) {
      return;
    }
    if (_recoveryTimer != null) {
      return;
    }
    final delay = _backoff.current;
    _nextRetryDelay = delay;
    _recoveryTimer = Timer(delay, () {
      _recoveryTimer = null;
      unawaited(_poll(generation));
    });
  }

  void _scheduleRecovery(int generation) {
    if (!_session.accepts(generation) || !_foreground || _disposed) {
      return;
    }
    if (_recoveryTimer != null) {
      return;
    }
    _pollTimer?.cancel();
    _pollTimer = null;
    final delay = _backoff.nextFailure();
    _nextRetryDelay = delay;
    _phase = WifiLinkPhase.recovering;
    _emit(
      WifiLinkUpdate(
        generation: generation,
        phase: _phase,
        endpoint: _endpoint,
        nextRetryDelay: delay,
        lastSuccessAt: _lastSuccessAt,
        errorMessage: _lastError,
      ),
    );
    _recoveryTimer = Timer(delay, () {
      _recoveryTimer = null;
      unawaited(_poll(generation));
    });
  }

  String? _lastError;

  Future<void> _poll(int generation) async {
    if (_disposed || !_foreground || _inFlight) {
      return;
    }
    if (!_session.accepts(generation)) {
      return;
    }
    _inFlight = true;
    try {
      await _request(generation);
    } finally {
      _inFlight = false;
    }
  }

  Future<void> _request(int generation) async {
    HttpClientResponse? response;
    try {
      final request = await _client.getUrl(_endpoint);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      response = await request.close().timeout(WifiTransport.responseTimeout);
    } on TimeoutException {
      _fail(generation, 'telemetry request timed out');
      return;
    } on SocketException catch (error) {
      _fail(generation, 'network: ${error.message}');
      return;
    } on HttpException catch (error) {
      _fail(generation, 'http: ${error.message}');
      return;
    } catch (error) {
      _fail(generation, error.toString());
      return;
    }
    if (!_session.accepts(generation)) {
      await _drain(response);
      return;
    }
    if (response.statusCode != HttpStatus.ok) {
      _fail(
        generation,
        'HTTP ${response.statusCode}',
        status: response.statusCode,
      );
      await _drain(response);
      return;
    }
    final bytes = await _readBounded(response);
    if (bytes == null) {
      _fail(
        generation,
        'response exceeded ${WifiTransport.maxBodyBytes} bytes',
      );
      return;
    }
    if (!_session.accepts(generation)) {
      return;
    }
    final String body;
    try {
      body = utf8.decode(bytes);
    } on FormatException {
      _fail(generation, 'invalid UTF-8 body');
      return;
    }
    final result = _decoder.decode(body);
    switch (result) {
      case JsonDecodeFailure(:final reason):
        _fail(generation, reason, decodeRejected: true, status: HttpStatus.ok);
      case JsonDecodeSuccess(:final document):
        _succeed(generation, document);
    }
  }

  void _succeed(int generation, JsonTelemetryDocument document) {
    if (!_session.accepts(generation)) {
      return;
    }
    final decision = _ordering.accept(
      bootId: document.deviceInfo.bootIdentifier,
      sequence: document.sequence,
    );
    _backoff.reset();
    _nextRetryDelay = null;
    _lastError = null;
    _lastSuccessAt = DateTime.now();
    _phase = WifiLinkPhase.ready;
    if (_pollTimer == null) {
      _startPoll(generation);
    }
    _emit(
      WifiLinkUpdate(
        generation: generation,
        phase: _phase,
        endpoint: _endpoint,
        document: document,
        httpStatus: HttpStatus.ok,
        duplicateSequence: decision == SequenceDecision.duplicate,
        obsoleteSequence: decision == SequenceDecision.obsolete,
        bootChanged: decision == SequenceDecision.bootReset,
        lastSuccessAt: _lastSuccessAt,
      ),
    );
  }

  Future<Uint8List?> _readBounded(HttpClientResponse response) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      builder.add(chunk);
      if (builder.length > WifiTransport.maxBodyBytes) {
        await response.drain<void>();
        return null;
      }
    }
    return builder.takeBytes();
  }

  Future<void> _drain(HttpClientResponse response) async {
    try {
      await response.drain<void>();
    } catch (_) {}
  }

  void _fail(
    int generation,
    String message, {
    bool decodeRejected = false,
    int? status,
  }) {
    if (!_session.accepts(generation)) {
      return;
    }
    _lastError = message;
    _emit(
      WifiLinkUpdate(
        generation: generation,
        phase:
            _phase == WifiLinkPhase.ready || _phase == WifiLinkPhase.recovering
            ? WifiLinkPhase.recovering
            : WifiLinkPhase.error,
        endpoint: _endpoint,
        httpStatus: status,
        decodeRejected: decodeRejected,
        lastSuccessAt: _lastSuccessAt,
        errorMessage: message,
      ),
    );
    _scheduleRecovery(generation);
  }

  void _emit(WifiLinkUpdate update) {
    if (_disposed || _updates.isClosed) {
      return;
    }
    _updates.add(update);
  }
}
