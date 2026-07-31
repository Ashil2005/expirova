import 'dart:async';

import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/iot/data/services/station_coordinator.dart';
import 'package:expiro/features/iot/domain/scan_station.dart';
import 'package:expiro/features/iot/domain/station_live_snapshot.dart';
import 'package:expiro/features/iot/domain/station_status.dart';
import 'package:expiro/features/iot/presentation/iot_providers.dart';
import 'package:expiro/features/iot/presentation/station_batch_results.dart';
import 'package:expiro/features/iot/presentation/station_pair_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pairs ESP32-S3 stations and surfaces their local live-status and batch history.
class IotStationsScreen extends ConsumerStatefulWidget {
  /// Creates the fixed scan-station management screen.
  const IotStationsScreen({super.key});

  @override
  ConsumerState<IotStationsScreen> createState() => _IotStationsScreenState();
}

class _IotStationsScreenState extends ConsumerState<IotStationsScreen> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (Timer _) => _refreshAll(),
    );
    unawaited(_refreshAll());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<Result<List<ScanStation>, StorageFailure>> stations = ref
        .watch(stationsProvider);
    return AppNavigationScaffold(
      title: 'Scan stations',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            'Counter scan stations',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Paired ESP32-S3 stations report capture state and recent batch results. Status refreshes every 15 seconds.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _pairStation,
            icon: const Icon(Icons.add_link_outlined),
            label: const Text('Pair scan station'),
          ),
          const SizedBox(height: 20),
          stations.when(
            data: (Result<List<ScanStation>, StorageFailure> result) {
              return result.fold(
                onSuccess: (List<ScanStation> values) => values.isEmpty
                    ? const _EmptyStationsState()
                    : Column(
                        children: values
                            .map(
                              (ScanStation station) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _StationCard(
                                  station: station,
                                  onRefresh: () => _refreshStation(station),
                                ),
                              ),
                            )
                            .toList(growable: false),
                      ),
                onFailure: (StorageFailure failure) =>
                    _StationFailure(message: failure.message),
              );
            },
            error: (Object error, StackTrace stackTrace) =>
                const _StationFailure(
                  message: 'Paired stations could not be loaded.',
                ),
            loading: () => const Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
    );
  }

  Future<void> _pairStation() async {
    final (String, Uri)? request = await StationPairDialog.show(context);
    if (request == null) {
      return;
    }
    final StationCoordinator coordinator = await ref.read(
      stationCoordinatorProvider.future,
    );
    final Result<ScanStation, StorageFailure> outcome = await coordinator.pair(
      displayName: request.$1,
      endpoint: request.$2,
      now: DateTime.now(),
    );
    if (!mounted) {
      return;
    }
    final String message = outcome.fold(
      onSuccess: (ScanStation station) => '${station.displayName} paired.',
      onFailure: (StorageFailure failure) => failure.message,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _refreshAll() async {
    final Result<List<ScanStation>, StorageFailure>? result = ref
        .read(stationsProvider)
        .valueOrNull;
    final List<ScanStation>? stations = result?.fold(
      onSuccess: (List<ScanStation> values) => values,
      onFailure: (StorageFailure _) => null,
    );
    if (stations == null) {
      return;
    }
    for (final ScanStation station in stations) {
      await _refreshStation(station, showMessage: false);
    }
  }

  Future<void> _refreshStation(
    ScanStation station, {
    bool showMessage = true,
  }) async {
    final StationCoordinator coordinator = await ref.read(
      stationCoordinatorProvider.future,
    );
    final Result<StationLiveSnapshot, Failure> outcome = await coordinator
        .refresh(station);
    if (!mounted || !showMessage) {
      return;
    }
    final String message = outcome.fold(
      onSuccess: (StationLiveSnapshot snapshot) =>
          '${snapshot.station.displayName} is ${snapshot.station.status.storageValue}.',
      onFailure: (Failure failure) => failure.message,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _StationCard extends StatelessWidget {
  const _StationCard({required this.station, required this.onRefresh});

  final ScanStation station;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color statusColor = switch (station.status) {
      StationStatus.idle => colors.primaryContainer,
      StationStatus.capturing => colors.tertiaryContainer,
      StationStatus.offline || StationStatus.error => colors.errorContainer,
    };
    return Card(
      color: statusColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.sensors_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    station.displayName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_outlined),
                  tooltip: 'Refresh station status',
                ),
              ],
            ),
            Text('Status: ${station.status.storageValue}'),
            Text('Endpoint: ${station.endpoint.host}'),
            StationBatchResults(stationId: station.id),
          ],
        ),
      ),
    );
  }
}

class _EmptyStationsState extends StatelessWidget {
  const _EmptyStationsState();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Text(
          'Pair a counter scan station to see live status and batch results.',
        ),
      ),
    );
  }
}

class _StationFailure extends StatelessWidget {
  const _StationFailure({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(padding: const EdgeInsets.all(16), child: Text(message)),
    );
  }
}
