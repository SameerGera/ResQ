import '../contracts/presentation_state.dart';

class ResQsenseFormatters {
  static String formatMetric(num? value) {
    if (value == null) return '—';
    return value.toString();
  }

  static String formatHeartRate(double? value) =>
      value == null ? 'Unavailable' : '${value.toStringAsFixed(1)} bpm';

  static String formatDistance(double? meters) {
    if (meters == null) return 'Unavailable';
    return '${meters.toStringAsFixed(2)} m';
  }

  static String formatClockTime(DateTime? timestamp) {
    if (timestamp == null) return 'Unavailable';
    final DateTime local = timestamp.toLocal();
    final String hh = local.hour.toString().padLeft(2, '0');
    final String mm = local.minute.toString().padLeft(2, '0');
    final String ss = local.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }

  static String formatDateAndTime(DateTime? timestamp) {
    if (timestamp == null) return 'Unavailable';
    final DateTime local = timestamp.toLocal();
    final String yyyy = local.year.toString().padLeft(4, '0');
    final String mo = local.month.toString().padLeft(2, '0');
    final String dd = local.day.toString().padLeft(2, '0');
    return '$yyyy-$mo-$dd ${formatClockTime(local)}';
  }

  static String formatUpdatedAgo(DateTime? timestamp, DateTime now) {
    if (timestamp == null) return 'No data received';
    final Duration diff = now.difference(timestamp);
    if (diff.isNegative || diff.inSeconds == 0) {
      return 'Last updated 0s ago';
    }
    if (diff.inSeconds < 60) {
      return 'Last updated ${diff.inSeconds}s ago';
    }
    if (diff.inMinutes < 60) {
      return 'Last updated ${diff.inMinutes}m ${diff.inSeconds % 60}s ago';
    }
    return 'Last updated ${formatClockTime(timestamp)}';
  }

  static String connectionLabel(ConnectionStatus status) {
    switch (status) {
      case ConnectionStatus.disconnected:
        return 'Disconnected';
      case ConnectionStatus.connecting:
        return 'Connecting';
      case ConnectionStatus.disconnecting:
        return 'Disconnecting';
      case ConnectionStatus.connected:
        return 'Telemetry ready';
      case ConnectionStatus.reconnecting:
        return 'Recovering';
      case ConnectionStatus.connectionLost:
        return 'Communication failed';
    }
  }

  static String radarStateLabel(RadarDetectionState state) {
    switch (state) {
      case RadarDetectionState.noTargetDetected:
        return 'No target detected';
      case RadarDetectionState.possibleTargetDetected:
        return 'Possible target detected';
      case RadarDetectionState.unavailable:
        return 'Radar unavailable';
    }
  }

  static String radarMotionLabel(RadarMotionState? state) {
    switch (state) {
      case RadarMotionState.motionDetected:
        return 'Motion detected';
      case RadarMotionState.staticTarget:
        return 'Static presence';
      case RadarMotionState.both:
        return 'Moving and stationary';
      case RadarMotionState.none:
        return 'No motion';
      case null:
        return 'Unavailable';
    }
  }

  static String opticalContactLabel(OpticalContactState state) {
    switch (state) {
      case OpticalContactState.noContact:
        return 'No optical contact';
      case OpticalContactState.acquiring:
        return 'Acquiring';
      case OpticalContactState.validMeasurement:
        return 'Valid optical measurement';
      case OpticalContactState.poorSignal:
        return 'Poor signal';
      case OpticalContactState.sensorError:
        return 'Sensor error';
      case OpticalContactState.unavailable:
        return 'Optical unavailable';
    }
  }

  static String sensorHealthLabel(SensorHealth health) {
    switch (health) {
      case SensorHealth.healthy:
        return 'Healthy';
      case SensorHealth.degraded:
        return 'Degraded';
      case SensorHealth.error:
        return 'Sensor error';
      case SensorHealth.unavailable:
        return 'Unavailable';
    }
  }

  static String freshnessLabel(StreamFreshness freshness) {
    switch (freshness) {
      case StreamFreshness.fresh:
        return 'Live';
      case StreamFreshness.stale:
        return 'Stale';
      case StreamFreshness.unavailable:
        return 'No signal';
    }
  }

  static String assessmentLabel(AssessmentPhase phase) => switch (phase) {
    AssessmentPhase.noContact => 'No optical contact',
    AssessmentPhase.contactCandidate => 'Contact candidate',
    AssessmentPhase.acquiring => 'Acquiring vitals',
    AssessmentPhase.validMeasurement => 'Valid optical measurement',
    AssessmentPhase.poorSignal => 'Poor signal',
    AssessmentPhase.sensorError => 'Sensor error',
    AssessmentPhase.staleUnavailable => 'Optical telemetry unavailable',
    AssessmentPhase.contactEnded => 'Contact ended',
  };

  static String alarmLabel(AlarmStatus status) {
    switch (status) {
      case AlarmStatus.inactive:
        return 'No active alarm';
      case AlarmStatus.active:
        return 'Alarm unacknowledged';
      case AlarmStatus.acknowledged:
        return 'Alarm acknowledged';
    }
  }
}
