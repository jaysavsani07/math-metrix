import 'package:flutter/material.dart';
import 'package:mathgame/src/core/app_constant.dart';

class TimeProvider with ChangeNotifier {
  TimeProvider({
    required TickerProvider vsync,
    required this.totalTime,
  }) {
    _animationController = AnimationController(
      vsync: vsync,
      value: 1.0,
      duration: Duration(seconds: totalTime),
      animationBehavior: AnimationBehavior.preserve,
    )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed &&
            dialogType == DialogType.non) {
          dialogType = DialogType.over;
          timerStatus = TimerStatus.pause;
          notifyListeners();
        }
      });
  }

  /// The part of the whole time that [increase] gives back.
  static const double bonus = 0.05;

  final int totalTime;

  DialogType dialogType = DialogType.non;
  TimerStatus timerStatus = TimerStatus.restart;

  late final AnimationController _animationController;

  Animation<double> get animation => _animationController;

  void startTimer() {
    _animationController.reverse();
    timerStatus = TimerStatus.play;
    dialogType = DialogType.non;
  }

  void pauseTimer() {
    _animationController.stop();
    timerStatus = TimerStatus.pause;
  }

  /// Stops the clock without pausing the game, until it is started again.
  void holdTimer() {
    _animationController.stop();
  }

  void resumeTimer() {
    _animationController.reverse();
    timerStatus = TimerStatus.play;
  }

  void reset() {
    _animationController.value = 1.0;
  }

  void restartTimer() {
    _animationController.reverse(from: 1.0);
    timerStatus = TimerStatus.play;
    dialogType = DialogType.non;
  }

  void increase() {
    _animationController.value = _animationController.value + bonus;
    _animationController.reverse();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
}
