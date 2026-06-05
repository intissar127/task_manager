import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

// Tracks the currently selected index (0 for Tasks, 1 for Profile)
final bottomNavIndexProvider = StateProvider<int>((ref) => 0);
