import 'package:flutter/services.dart';

class HapticsService {
  const HapticsService();

  Future<void> tap() => HapticFeedback.lightImpact();

  Future<void> error() => HapticFeedback.heavyImpact();
}
