import 'package:expiro/features/feedback/presentation/feedback_providers.dart';
import 'package:expiro/features/inventory/presentation/inventory_providers.dart';
import 'package:expiro/features/reminders/presentation/reminder_providers.dart';
import 'package:expiro/features/scanner/data/services/scan_confirmation_coordinator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supplies the cross-feature confirmation workflow after each dependency is initialized.
final FutureProvider<ScanConfirmationCoordinator>
scannerConfirmationCoordinatorProvider =
    FutureProvider<ScanConfirmationCoordinator>((Ref ref) async {
      return ScanConfirmationCoordinator(
        inventoryRepository: await ref.watch(
          inventoryRepositoryProvider.future,
        ),
        feedbackQueueService: await ref.watch(
          feedbackQueueServiceProvider.future,
        ),
        reminderCoordinator: await ref.watch(
          reminderCoordinatorProvider.future,
        ),
      );
    });
