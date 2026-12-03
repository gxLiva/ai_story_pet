import 'package:flutter/material.dart';

/// Shape and control-size tokens specified by the Lumie night system.
abstract final class LumieShapes {
  static const double cardRadius = 28;
  static const double controlRadius = 16;
  static const double controlHeight = 52;
  static const double labelTarget = 44;

  static const cardBorderRadius = BorderRadius.all(Radius.circular(cardRadius));
  static const controlBorderRadius = BorderRadius.all(
    Radius.circular(controlRadius),
  );
  static const pillBorder = StadiumBorder();
}
