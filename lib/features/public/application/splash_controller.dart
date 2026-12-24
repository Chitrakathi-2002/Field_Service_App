import 'package:flutter_riverpod/flutter_riverpod.dart';

/// True once the launch animation has played. The router keeps `/splash` on screen until
/// this is true and the saved session has been restored, whichever comes last.
final splashDoneProvider = NotifierProvider<SplashDoneNotifier, bool>(SplashDoneNotifier.new);

class SplashDoneNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void finish() => state = true;
}
