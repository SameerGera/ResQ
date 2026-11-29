import 'package:flutter/material.dart';

import '../contracts/presentation_state.dart';
import '../theme/stitch_theme.dart';
import '../utils/formatters.dart';
import '../widgets/stitch_instruments.dart';

enum EventFilter { all, radar, optical }

class EventHistoryScreen extends StatelessWidget {
  const EventHistoryScreen({
    super.key,
    required this.events,
    required this.isLoading,
    required this.filter,
    required this.onFilter,
    required this.onOverview,
    this.errorMessage,
    this.onRefresh,
    this.onLoadOlder,
    this.notice,
  });

  final List<HistoryEntry> events;
  final bool isLoading;
  final EventFilter filter;
  final ValueChanged<EventFilter> onFilter;
  final VoidCallback onOverview;
  final String? errorMessage;
  final Future<void> Function()? onRefresh, onLoadOlder;
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    final filtered = filter == EventFilter.all
        ? events
        : events
              .where(
                (entry) =>
                    (entry.assessmentStage == null) ==
                    (filter == EventFilter.radar),
              )
              .toList();
    final scroll = CustomScrollView(
      key: const PageStorageKey('history'),
      primary: false,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (notice != null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              StitchSpace.page,
              StitchSpace.lg,
              StitchSpace.page,
              0,
            ),
            sliver: SliverToBoxAdapter(child: notice),
          ),
        if (events.isEmpty && errorMessage == null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(StitchSpace.page),
              child: Center(
                child: isLoading
                    ? const CircularProgressIndicator()
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: c.line),
                            ),
                            child: Icon(
                              Icons.history,
                              size: 22,
                              color: c.muted,
                            ),
                          ),
                          const SizedBox(height: StitchSpace.lg),
                          const Text(
                            'No events yet',
                            textAlign: TextAlign.center,
                            style: StitchType.headline,
                          ),
                          const SizedBox(height: StitchSpace.sm),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 280),
                            child: Text(
                              'Radar alerts and pulse readings will appear here with timestamps.',
                              textAlign: TextAlign.center,
                              style: StitchType.body.copyWith(color: c.muted),
                            ),
                          ),
                          const SizedBox(height: StitchSpace.lg),
                          InstrumentAction(
                            label: 'Back to Overview',
                            onPressed: onOverview,
                            kind: InstrumentActionKind.secondary,
                            fullWidth: false,
                          ),
                        ],
                      ),
              ),
            ),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              StitchSpace.page,
              StitchSpace.lg,
              StitchSpace.page,
              StitchSpace.lg,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  InstrumentLine(
                    leading: const Text(
                      'Event Log',
                      style: StitchType.headline,
                    ),
                    trailing: Text(
                      errorMessage == null
                          ? 'Stored locally'
                          : 'Storage warning',
                      style: StitchType.labelSm.copyWith(
                        color: errorMessage == null ? c.muted : c.caution,
                      ),
                    ),
                  ),
                  const SizedBox(height: StitchSpace.lg),
                  if (errorMessage != null) ...[
                    InstrumentNotice(
                      title: 'History needs attention',
                      detail: errorMessage!,
                      icon: Icons.storage_outlined,
                    ),
                    const SizedBox(height: StitchSpace.lg),
                  ],
                  _HistoryTabs(filter: filter, onFilter: onFilter),
                ],
              ),
            ),
          ),
          if (filtered.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: StitchSpace.page),
              sliver: SliverToBoxAdapter(
                child: InstrumentPanel(
                  background: c.low,
                  child: Text(
                    'No matching records in this view.',
                    style: StitchType.body.copyWith(color: c.muted),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: StitchSpace.page),
              sliver: SliverList.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) => _TimelineRecord(
                  entry: filtered[index],
                  first: index == 0,
                  last: index == filtered.length - 1,
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.all(StitchSpace.page),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  if (events.isNotEmpty)
                    Text(
                      'Radar and pulse readings are saved separately.',
                      textAlign: TextAlign.center,
                      style: StitchType.labelSm.copyWith(color: c.muted),
                    ),
                  if (onLoadOlder != null ||
                      (errorMessage != null && onRefresh != null)) ...[
                    const SizedBox(height: StitchSpace.md),
                    InstrumentAction(
                      label: isLoading
                          ? 'Loading…'
                          : onLoadOlder != null
                          ? 'Show older'
                          : 'Retry',
                      kind: InstrumentActionKind.secondary,
                      onPressed: isLoading ? null : onLoadOlder ?? onRefresh,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
    return onRefresh == null
        ? scroll
        : RefreshIndicator(onRefresh: onRefresh!, child: scroll);
  }
}

class _HistoryTabs extends StatelessWidget {
  const _HistoryTabs({required this.filter, required this.onFilter});
  final EventFilter filter;
  final ValueChanged<EventFilter> onFilter;
  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    return InstrumentPanel(
      background: c.low,
      radius: StitchSpace.radius,
      padding: const EdgeInsets.all(StitchSpace.xs),
      child: Row(
        children: [
          for (final option in EventFilter.values) ...[
            if (option != EventFilter.all)
              const SizedBox(width: StitchSpace.xs),
            Expanded(
              child: Semantics(
                selected: filter == option,
                child: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, StitchSpace.touch),
                    padding: const EdgeInsets.all(StitchSpace.xs),
                    backgroundColor: filter == option
                        ? c.selection
                        : Colors.transparent,
                    foregroundColor: filter == option ? c.onSelection : c.muted,
                    textStyle: StitchType.labelMd,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        StitchSpace.smallRadius,
                      ),
                    ),
                    animationDuration: instrumentMotion(context),
                  ),
                  onPressed: () => onFilter(option),
                  child: Text(switch (option) {
                    EventFilter.all => 'All',
                    EventFilter.radar => 'Radar',
                    EventFilter.optical => 'Optical',
                  }, textAlign: TextAlign.center),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelineRecord extends StatelessWidget {
  const _TimelineRecord({
    required this.entry,
    required this.first,
    required this.last,
  });
  final HistoryEntry entry;
  final bool first, last;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    final optical = entry.assessmentStage != null;
    final interrupted = entry.assessmentStage == 'Interrupted';
    final accent = optical ? (interrupted ? c.caution : c.primary) : c.error;
    final distances = [
      if (entry.genericDistanceMeters != null)
        'Unclassified · ${distanceCm(entry.genericDistanceMeters)}',
      if (entry.motion != null)
        ResQsenseFormatters.radarMotionLabel(entry.motion),
      if (entry.movingDistanceMeters != null)
        entry.stationaryDistanceMeters == null
            ? distanceCm(entry.movingDistanceMeters)
            : 'Moving ${distanceCm(entry.movingDistanceMeters)}',
      if (entry.stationaryDistanceMeters != null)
        entry.movingDistanceMeters == null
            ? distanceCm(entry.stationaryDistanceMeters)
            : 'Stationary ${distanceCm(entry.stationaryDistanceMeters)}',
    ];
    final detail = optical
        ? '${vitalValue(entry.heartRateBpm)} BPM • ${vitalValue(entry.spo2Percent)}% Est. SpO₂'
        : distances.isEmpty
        ? 'Distance unavailable'
        : distances.join(' • ');
    final metadata = [
      if (entry.deviceId.isNotEmpty) 'Probe: ${entry.deviceId}',
      if (entry.measuredAt != null)
        'Measured: ${ResQsenseFormatters.formatDateAndTime(entry.measuredAt)}',
    ].join('. ');
    final row = Padding(
      padding: const EdgeInsets.all(StitchSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InstrumentLine(
            leading: Row(
              children: [
                Icon(
                  optical ? Icons.favorite_border : Icons.sensors,
                  size: 16,
                  color: accent,
                ),
                const SizedBox(width: StitchSpace.sm),
                Expanded(
                  child: Text(
                    optical
                        ? 'Pulse & SpO₂'
                        : entry.genericDistanceMeters != null
                        ? 'Human presence detected'
                        : 'Possible presence',
                    style: StitchType.titleMd,
                  ),
                ),
              ],
            ),
            trailing: Text(
              ResQsenseFormatters.formatDateAndTime(entry.timestamp),
              textAlign: TextAlign.end,
              style: StitchType.monoSm.copyWith(color: c.muted),
            ),
          ),
          const SizedBox(height: StitchSpace.xs),
          InstrumentLine(
            leading: Text(
              detail,
              style: StitchType.monoMd.copyWith(color: c.muted),
            ),
            trailing: Text(
              entry.assessmentStage ?? 'Recorded',
              textAlign: TextAlign.end,
              style: StitchType.labelSm.copyWith(
                color: optical ? accent : c.muted,
              ),
            ),
          ),
        ],
      ),
    );
    // Keep rows lazy while drawing one connected, divided surface.
    final border = BorderSide(color: c.line);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.low,
        borderRadius: BorderRadius.vertical(
          top: first
              ? const Radius.circular(StitchSpace.largeRadius)
              : Radius.zero,
          bottom: last
              ? const Radius.circular(StitchSpace.largeRadius)
              : Radius.zero,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(
          top: first
              ? const Radius.circular(StitchSpace.largeRadius)
              : Radius.zero,
          bottom: last
              ? const Radius.circular(StitchSpace.largeRadius)
              : Radius.zero,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              left: border,
              right: border,
              top: border,
              bottom: last ? border : BorderSide.none,
            ),
          ),
          child: Semantics(container: true, label: metadata, child: row),
        ),
      ),
    );
  }
}
