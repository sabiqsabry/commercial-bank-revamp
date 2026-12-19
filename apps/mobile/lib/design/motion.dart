/// Timings and springs from docs/motion/motion-spec-A.md and -B.md.
library;

import 'package:flutter/widgets.dart';

extension MotionContext on BuildContext {
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);

  /// Zero when the user asks for reduced motion.
  Duration motion(Duration d) => reduceMotion ? Duration.zero : d;
}

SpringDescription spring(double stiffness, double damping) =>
    SpringDescription(mass: 1, stiffness: stiffness, damping: damping);

abstract final class Springs {
  static final pressRelease = spring(240, 16); // A1
  static final morphHeight = spring(565, 39); // A2 open
  static final morphWidth = spring(238, 16.5); // A2 open
  static final closeHeight = spring(640, 40); // A2 close
  static final closeWidth = spring(235, 16); // A2 close
  static final tabLens = spring(350, 30); // A4
  static final contextBar = spring(400, 32); // A8
  static final sheetIn = spring(300, 34); // A12
  static final sheetOut = spring(280, 32); // A12
}

abstract final class Curvez {
  static const page = Cubic(.42, .05, .57, 1); // A6
  static const enter = Cubic(.29, .45, .34, 1); // A10
  static const rise = Cubic(.42, .37, .36, .68); // A10
  static const countUp = Cubic(.27, 1.09, .83, .97); // A11
  static const wipe = Cubic(.52, .88, .71, .90); // A14
  static const ring = Cubic(.45, 0, .63, .94); // B-A1
  static const linearBar = Cubic(.04, .07, .59, 1); // B-A2
  static const push = Cubic(.4, 0, .2, 1); // B7
  static const move = Cubic(.33, .07, .24, 1); // B-D1
  static const out = Cubic(.2, .8, .2, 1);
  static const press = Cubic(.23, 1, .32, 1);
}

/// Popovers and menus open inside a route, newest last. Back closes the newest
/// one before it does anything else.
final openOverlays = <VoidCallback>[];

abstract final class Dur {
  static const press = Duration(milliseconds: 133);
  static const page = Duration(milliseconds: 485);
  static const fadeIn = Duration(milliseconds: 200);
  static const fadeOut = Duration(milliseconds: 130);
  static const countUp = Duration(milliseconds: 610);
  static const roll = Duration(milliseconds: 350);
  static const wipe = Duration(milliseconds: 400);
  static const ring = Duration(milliseconds: 900);
  static const spark = Duration(milliseconds: 700);
  static const push = Duration(milliseconds: 500);
  static const successMorph = Duration(milliseconds: 600);
  static const hero = Duration(milliseconds: 450);
  static const heroBack = Duration(milliseconds: 350);
  static const carousel = Duration(milliseconds: 500);
}
