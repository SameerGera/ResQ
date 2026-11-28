import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../core/protocol/json_telemetry_decoder.dart';
import '../core/protocol/wifi_transport.dart';

enum WifiLinkPhase { disconnected, connecting, ready, disconnecting, error }

final class WifiLinkUpdate {
  const WifiLinkUpdate({
    required this.generation,
    required this.phase,
    required this.endpoint,
    this.document,
    this.httpStatus,
    this.decodeRejected = false,
    this.duplicateSequence = false,
    this.errorMessage,
  });

  final int generation;
  final WifiLinkPhase phase;
  final Uri endpoint;
  final JsonTelemetryDocument? document;
  final int? httpStatus;
  final bool decodeRejected;
  final bool duplicateSequence;
  final String? errorMessage;
}

/// Single application-level SoftAP HTTP poller. dart:io only.
final class WifiTelemetryService {
  WifiTelemetryService({
    JsonTelemetryDecoder decoder = const JsonTelemetryDecoder(),
    HttpClient? client,
  }) : _decoder = decoder,
       _client = client ?? HttpClient() {
    _client.connectionTimeout = WifiTransport.connectTimeout;
    _client.idleTimeout = WifiTransport.responseTimeout;
    _client.maxConnectionsPerHost = 1;
  }

  final JsonTelemetryDecoder _decoder;
  final HttpClient _client;
  final _updates = StreamController<WifiLinkUpdate>.broadcast();

  Stream<WifiLinkUpdate> get updates => _updates.stream;

  Timer? _timer;
  int _generation = 0;
  bool _active = false;
  bool _foreground = true;
  bool _inFlight = false;
  bool _disposed = false;
  Uri _endpoint = WifiTransport.defaultUri;
  int? _lastAcceptedSequence;
  String? _lastAcceptedBoot;
  WifiLinkPhase _phase = WifiLinkPhase.disconnected;

  Uri get endpoint => _endpoint;

  void setEndpoint(Uri uri) {
    _endpoint = uri;
  }

  void setForeground(bool foreground) {
    _foreground = foreground;
  }

  Future<void> connect([Uri? uri]) async {
    if (_disposed) {
      return;
    }
    if (uri != null) {
      _endpoint = uri;
    }
    await stop();
    _generation++;
    _active = true;
    _lastAcceptedSequence = null;
    _lastAcceptedBoot = null;
    _phase = WifiLinkPhase.connecting;
    _emit(
      WifiLinkUpdate(
        generation: _generation,
        phase: _phase,
        endpoint: _endpoint,
      ),
    );
    _timer = Timer.periodic(WifiTransport.pollInterval, (_) {
      unawaited(_poll(_generation));
    });
    unawaited(_poll(_generation));
  }

  Future<void> stop() async {
    _active = false;
    _timer?.cancel();
    _timer = null;
    _generation++;
    if (_phase != WifiLinkPhase.disconnected) {
      _phase = WifiLinkPhase.disconnecting;
      _emit(
        WifiLinkUpdate(
          generation: _generation,
          phase: _phase,
          endpoint: _endpoint,
        ),
      );
    }
    _phase = WifiLinkPhase.disconnected;
    _emit(
      WifiLinkUpdate(
        generation: _generation,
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

  Future<void> _poll(int generation) async {
    if (_disposed || !_active || !_foreground || _inFlight) {
      return;
    }
    if (generation != _generation) {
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
    HttpClientRequest? request;
    HttpClientResponse? response;
    try {
      request = await _client.getUrl(_endpoint);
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
    if (generation != _generation || !_active) {
      await _drain(response);
      return;
    }
    if (response.statusCode != HttpStatus.ok) {
      _emit(
        WifiLinkUpdate(
          generation: generation,
          phase: _phase == WifiLinkPhase.ready
              ? WifiLinkPhase.ready
              : WifiLinkPhase.error,
          endpoint: _endpoint,
          httpStatus: response.statusCode,
          errorMessage: 'HTTP ${response.statusCode}',
        ),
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
    if (generation != _generation || !_active) {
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
        _emit(
          WifiLinkUpdate(
            generation: generation,
            phase: _phase == WifiLinkPhase.ready
                ? WifiLinkPhase.ready
                : WifiLinkPhase.error,
            endpoint: _endpoint,
            httpStatus: response.statusCode,
            decodeRejected: true,
            errorMessage: reason,
          ),
        );
      case JsonDecodeSuccess(:final document):
        final bootChanged =
            _lastAcceptedBoot != document.deviceInfo.bootIdentifier;
        final duplicate =
            !bootChanged && _lastAcceptedSequence == document.sequence;
        if (!duplicate) {
          _lastAcceptedSequence = document.sequence;
          _lastAcceptedBoot = document.deviceInfo.bootIdentifier;
        }
        _phase = WifiLinkPhase.ready;
        _emit(
          WifiLinkUpdate(
            generation: generation,
            phase: _phase,
            endpoint: _endpoint,
            document: document,
            httpStatus: response.statusCode,
            duplicateSequence: duplicate,
          ),
        );
    }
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

  void _fail(int generation, String message) {
    if (generation != _generation || !_active) {
      return;
    }
    _emit(
      WifiLinkUpdate(
        generation: generation,
        phase: _phase == WifiLinkPhase.ready
            ? WifiLinkPhase.ready
            : WifiLinkPhase.error,
        endpoint: _endpoint,
        errorMessage: message,
      ),
    );
  }

  void _emit(WifiLinkUpdate update) {
    if (_disposed || _updates.isClosed) {
      return;
    }
    _updates.add(update);
  }
}
