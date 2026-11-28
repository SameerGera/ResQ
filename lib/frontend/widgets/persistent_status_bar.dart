import 'package:flutter/material.dart';

import '../contracts/presentation_state.dart';
import '../theme/resqsense_theme.dart';
import '../utils/formatters.dart';

class PersistentStatusBar extends StatelessWidget {
  const PersistentStatusBar({super.key, required this.state});

  final RescueState state;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    final ({IconData icon, Color fg, Color bg}) visual = _connectionVisual(
      state.connectionState,
      c,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.border, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: visual.bg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(visual.icon, size: 14, color: visual.fg),
                          const SizedBox(width: 4),
                          Text(
                            ResQsenseFormatters.connectionLabel(
                              state.connectionState,
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: visual.fg,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (state.isConnected) ...<Widget>[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          state.ssid,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _MiniMetric(
                icon: Icons.battery_std_rounded,
                label: 'Battery',
                value: 'Unavailable',
              ),
              const SizedBox(width: 12),
              _MiniMetric(
                icon: Icons.signal_cellular_alt_rounded,
                label: 'Signal',
                value: 'Unavailable',
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: c.textSecondary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  kExperimentalDisclaimer,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: c.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  ({IconData icon, Color fg, Color bg}) _connectionVisual(
    ConnectionStatus status,
    ResQsenseColors c,
  ) {
    switch (status) {
      case ConnectionStatus.connected:
        return (
          icon: Icons.wifi_rounded,
          fg: c.primaryNavy,
          bg: c.secondaryTint,
        );
      case ConnectionStatus.disconnecting:
      case ConnectionStatus.connecting:
      case ConnectionStatus.reconnecting:
        return (
          icon: Icons.wifi_find_rounded,
          fg: c.warningOrange,
          bg: c.warningTint,
        );
      case ConnectionStatus.connectionLost:
        return (icon: Icons.wifi_off_rounded, fg: c.alarmRed, bg: c.alarmTint);
      case ConnectionStatus.disconnected:
        return (
          icon: Icons.wifi_off_rounded,
          fg: c.inactiveGrey,
          bg: c.inactiveTint,
        );
    }
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    return Semantics(
      label: '$label $value',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: c.textSecondary),
          const SizedBox(width: 2),
          Text(
            value,
            style: ResQsenseTheme.tabularBodyStyle(
              c.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
