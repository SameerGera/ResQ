import 'package:flutter/material.dart';

import '../contracts/rescue_repository.dart';
import '../theme/resqsense_theme.dart';
import '../utils/formatters.dart';
import '../widgets/optical_assessment_card.dart';
import '../widgets/radar_presence_card.dart';

class LiveMonitoringScreen extends StatelessWidget {
  const LiveMonitoringScreen({
    super.key,
    required this.state,
    required this.now,
  });

  final RescueState state;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'Independent sensor streams',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Packet: ${ResQsenseFormatters.formatClockTime(state.lastValidPacketTime)}',
              style: ResQsenseTheme.tabularBodyStyle(
                c.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        RadarPresenceCard(
          reading: state.radarReading,
          health: state.radarHealth,
          freshness: state.radarStreamFreshness,
          now: now,
          showDetailedMetadata: true,
        ),
        const SizedBox(height: 16),
        OpticalAssessmentCard(
          contactState: state.opticalContactState,
          measurementStatus: state.measurementStatus,
          vitalReading: state.vitalReading,
          health: state.opticalHealth,
          freshness: state.opticalStreamFreshness,
          now: now,
          showTrendLine: true,
        ),
      ],
    );
  }
}