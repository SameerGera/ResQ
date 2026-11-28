import 'package:flutter/material.dart';

import '../contracts/rescue_repository.dart';
import '../theme/resqsense_theme.dart';
import '../utils/formatters.dart';

class AlarmAndWarningBanners extends StatelessWidget {
  const AlarmAndWarningBanners({
    super.key,
    required this.state,
    required this.isBackendIntegrated,
    this.onAcknowledgeAlarm,
    this.isAcknowledging = false,
  });

  final RescueState state;
  final bool isBackendIntegrated;
  final VoidCallback? onAcknowledgeAlarm;
  final bool isAcknowledging;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    final List<Widget> banners = <Widget>[];

    if (state.alarmState == AlarmStatus.active) {
      banners.add(
        Container(
          width: double.infinity,
          color: c.alarmRed,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.notifications_active_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'POSSIBLE HUMAN PRESENCE — ALARM ACTIVE',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Alert timestamp: ${ResQsenseFormatters.formatClockTime(state.alarmTimestamp)} • Radar indication only (not confirmed identity).',
                style: ResQsenseTheme.tabularBodyStyle(
                  const Color(0xFFFDECEC),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (onAcknowledgeAlarm != null) ...<Widget>[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton.icon(
                    onPressed: isAcknowledging ? null : onAcknowledgeAlarm,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: c.alarmRed,
                    ),
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      isAcknowledging ? 'Acknowledging…' : 'Acknowledge Alarm',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    if (state.connectionState == ConnectionStatus.connectionLost) {
      banners.add(
        _WarningStrip(
          icon: Icons.link_off_rounded,
          title: 'BLE connection lost',
          detail: 'Check ESP32 power and range. Automatic reconnection is managed by the mobile backend.',
          color: c.alarmRed,
          background: c.alarmTint,
        ),
      );
    } else if (state.connectionState == ConnectionStatus.reconnecting) {
      banners.add(
        _WarningStrip(
          icon: Icons.sync_problem_rounded,
          title: 'Reconnecting to probe',
          detail: 'Telemetry paused until BLE link is restored.',
          color: c.warningOrange,
          background: c.warningTint,
        ),
      );
    }

    if (state.hasAnyStaleStream) {
      final List<String> staleStreams = <String>[
        if (state.radarStreamFreshness == StreamFreshness.stale) 'Radar',
        if (state.opticalStreamFreshness == StreamFreshness.stale) 'Optical',
      ];
      banners.add(
        _WarningStrip(
          icon: Icons.schedule_rounded,
          title: 'Stale telemetry: ${staleStreams.join(' & ')}',
          detail: 'Displayed readings are not current. Do not rely on stale values.',
          color: c.warningOrange,
          background: c.warningTint,
        ),
      );
    }

    if (state.recoverableError != null) {
      banners.add(
        _WarningStrip(
          icon: Icons.warning_amber_rounded,
          title: 'Recoverable error (${state.recoverableError!.code})',
          detail:
              '${state.recoverableError!.message} (${ResQsenseFormatters.formatClockTime(state.recoverableError!.timestamp)})',
          color: c.warningOrange,
          background: c.warningTint,
        ),
      );
    }

    if (!isBackendIntegrated) {
      banners.add(
        _WarningStrip(
          icon: Icons.integration_instructions_rounded,
          title: 'Backend integration pending (CP-07)',
          detail:
              'RescueRepository is not connected yet (CP-01–CP-06 pending). Sensor controls and live BLE data are unavailable.',
          color: c.secondaryBlue,
          background: c.secondaryTint,
        ),
      );
    }

    if (banners.isEmpty) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: banners,
    );
  }
}

class _WarningStrip extends StatelessWidget {
  const _WarningStrip({
    required this.icon,
    required this.title,
    required this.detail,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        border: Border(
          bottom: BorderSide(color: color.withAlpha(110), width: 1),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 12,
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}