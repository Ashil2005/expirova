import 'package:expiro/features/accessibility/data/services/flutter_accessibility_service.dart';
import 'package:expiro/features/accessibility/domain/accessibility_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Supplies platform assistive feedback behind the domain interface.
final Provider<AccessibilityService> accessibilityServiceProvider =
    Provider<AccessibilityService>((Ref ref) {
      return FlutterAccessibilityService(FlutterTts());
    });
