import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/core/router/routes/inventory_route.dart';
import 'package:expiro/features/reminders/data/services/reminder_coordinator.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';
import 'package:expiro/features/reminders/presentation/reminder_providers.dart';
import 'package:expiro/features/settings/presentation/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Manages timezone-aware expiry reminders and their user-controlled snooze state.
class RemindersScreen extends ConsumerWidget {
  /// Creates the reminder management screen.
  const RemindersScreen({super.key});

  /// Renders active local reminders and asks for permission only through a user action.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<Result<List<ExpiryReminder>, StorageFailure>> reminders =
        ref.watch(remindersProvider);
    final bool notificationsEnabled = ref
        .watch(userSettingsControllerProvider)
        .notificationsEnabled;
    return AppNavigationScaffold(
      title: 'Reminders',
      section: AppNavigationSection.reminders,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            'Expiry reminders',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            notificationsEnabled
                ? 'Alerts are stored locally and follow this device timezone.'
                : 'Enable notifications in Settings to schedule local expiry alerts.',
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: notificationsEnabled
                ? () => _requestPermission(context, ref)
                : null,
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Allow notifications'),
          ),
          const SizedBox(height: 20),
          reminders.when(
            data: (Result<List<ExpiryReminder>, StorageFailure> result) {
              return result.fold(
                onSuccess: (List<ExpiryReminder> values) {
                  if (values.isEmpty) {
                    return _EmptyReminderState();
                  }
                  return Column(
                    children: values
                        .map(
                          (ExpiryReminder reminder) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _ReminderCard(
                              reminder: reminder,
                              onSnooze: () => _snooze(context, ref, reminder),
                              onStop: () => _stop(context, ref, reminder),
                            ),
                          ),
                        )
                        .toList(growable: false),
                  );
                },
                onFailure: (StorageFailure failure) =>
                    _FailureState(message: failure.message),
              );
            },
            error: (Object error, StackTrace stackTrace) => const _FailureState(
              message: 'Expiry reminders could not be loaded.',
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
    );
  }

  Future<void> _requestPermission(BuildContext context, WidgetRef ref) async {
    final Result<bool, NotificationFailure> outcome = await ref
        .read(notificationSchedulerProvider)
        .requestPermission();
    if (!context.mounted) {
      return;
    }
    final String message = outcome.fold(
      onSuccess: (bool granted) => granted
          ? 'Notifications are allowed for expiry reminders.'
          : 'Notifications remain disabled for Expiro.',
      onFailure: (NotificationFailure failure) => failure.message,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _snooze(
    BuildContext context,
    WidgetRef ref,
    ExpiryReminder reminder,
  ) async {
    final ReminderCoordinator coordinator = await ref.read(
      reminderCoordinatorProvider.future,
    );
    final Result<ExpiryReminder, Failure> outcome = await coordinator.snooze(
      reminder: reminder,
      duration: const Duration(days: 1),
      now: DateTime.now(),
    );
    if (!context.mounted) {
      return;
    }
    _showOutcome(context, outcome, 'Reminder snoozed for one day.');
  }

  Future<void> _stop(
    BuildContext context,
    WidgetRef ref,
    ExpiryReminder reminder,
  ) async {
    final ReminderCoordinator coordinator = await ref.read(
      reminderCoordinatorProvider.future,
    );
    final Result<void, Failure> outcome = await coordinator.stop(
      reminderId: reminder.id,
      now: DateTime.now(),
    );
    if (!context.mounted) {
      return;
    }
    _showOutcome(context, outcome, 'Reminder stopped.');
  }

  void _showOutcome<T>(
    BuildContext context,
    Result<T, Failure> outcome,
    String successMessage,
  ) {
    final String message = outcome.fold(
      onSuccess: (T _) => successMessage,
      onFailure: (Failure failure) => failure.message,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _EmptyReminderState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(Icons.event_available_outlined, size: 40),
            const SizedBox(height: 12),
            Text(
              'No active reminders',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Add a recognized product to inventory to create its reminder.',
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => const InventoryRoute().go(context),
              icon: const Icon(Icons.inventory_2_outlined),
              label: const Text('Open inventory'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FailureState extends StatelessWidget {
  const _FailureState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(padding: const EdgeInsets.all(16), child: Text(message)),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.reminder,
    required this.onSnooze,
    required this.onStop,
  });

  final ExpiryReminder reminder;
  final VoidCallback onSnooze;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final DateTime due = reminder.effectiveReminderAt.toLocal();
    final String dueLabel =
        '${due.day.toString().padLeft(2, '0')}/'
        '${due.month.toString().padLeft(2, '0')}/${due.year} at '
        '${due.hour.toString().padLeft(2, '0')}:'
        '${due.minute.toString().padLeft(2, '0')}';
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: const Icon(Icons.notifications_active_outlined),
        title: Text(reminder.productName),
        subtitle: Text('Next alert: $dueLabel'),
        trailing: PopupMenuButton<String>(
          onSelected: (String action) {
            if (action == 'snooze') {
              onSnooze();
            } else {
              onStop();
            }
          },
          itemBuilder: (BuildContext context) => const <PopupMenuEntry<String>>[
            PopupMenuItem<String>(
              value: 'snooze',
              child: Text('Snooze one day'),
            ),
            PopupMenuItem<String>(value: 'stop', child: Text('Stop reminder')),
          ],
        ),
      ),
    );
  }
}
