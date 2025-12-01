import 'package:flutter/material.dart';

class Dibujo extends CustomPainter{
  final double width, height;

  Dibujo({super.repaint, required this.width, required this.height});

  @override
  void paint(Canvas canvas, Size size) {
    // Código comentado original
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}