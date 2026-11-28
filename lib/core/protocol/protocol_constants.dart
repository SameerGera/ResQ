/// Wire constants for protocol version 1. Layouts: protocol/specification.md.
abstract final class ProtocolConstants {
  static const int version = 1;
  static const int packetLength = 20;

  static const int packetTypeRadar = 0x01;
  static const int packetTypeVital = 0x02;
  static const int packetTypeDeviceStatus = 0x03;
  static const int packetTypeDeviceInfo = 0x04;

  static const int controlRequestTelemetry = 0x01;

  static const int distanceUnavailable = 65535;
  static const int energyUnavailable = 255;
  static const int heartRateUnavailable = 65535;
  static const int spo2Unavailable = 255;

  static const int energyMin = 0;
  static const int energyMax = 100;
  static const int spo2Min = 0;
  static const int spo2Max = 100;

  static const int validityHeartRateBit = 0x01;
  static const int validitySpo2Bit = 0x02;
  static const int validityReservedMask = 0xFC;
}
