/// Provisional SoftAP HTTP JSON transport. Pending hardware-team agreement.
abstract final class WifiTransport {
  static const ssid = 'ResQsense-01';
  static const host = '192.168.4.1';
  static const path = '/telemetry';
  static const pollInterval = Duration(milliseconds: 1000);
  static const connectTimeout = Duration(seconds: 3);
  static const requestTimeout = Duration(seconds: 3);
  static const maxBodyBytes = 16384;
  static const maxSequence = 65535;
  static const protocolVersion = 1;

  static final Uri defaultUri = Uri(scheme: 'http', host: host, path: path);

  static bool isApprovedEndpoint(Uri uri) => uri == defaultUri;

  static const kProtocolVersion = 'protocolVersion';
  static const kSequence = 'sequence';
  static const kUptimeMs = 'uptimeMs';
  static const kBootId = 'bootId';
  static const kFirmwareMajor = 'firmwareMajor';
  static const kFirmwareMinor = 'firmwareMinor';
  static const kFirmwarePatch = 'firmwarePatch';
  static const kRadar = 'radar';
  static const kOptical = 'optical';
  static const kHealth = 'health';
  static const kTarget = 'target';
  static const kMovingDistanceCm = 'movingDistanceCm';
  static const kStationaryDistanceCm = 'stationaryDistanceCm';
  static const kMovingEnergy = 'movingEnergy';
  static const kStationaryEnergy = 'stationaryEnergy';
  static const kDetectionEpisode = 'detectionEpisode';
  static const kGenericPresence = 'genericPresence';
  static const kGenericDistanceCm = 'genericDistanceCm';
  static const kContact = 'contact';
  static const kStatus = 'status';
  static const kHeartRateBpm = 'heartRateBpm';
  static const kSpo2Percent = 'spo2Percent';
  static const kContactEpisode = 'contactEpisode';
  static const kAcquisitionDurationSeconds = 'acquisitionDurationSeconds';
}
