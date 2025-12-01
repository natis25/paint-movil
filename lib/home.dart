import 'package:flutter/material.dart';
import 'package:eye_tracking/eye_tracking.dart';
import 'package:pintura_ocular/herramientas.dart';
import 'package:pintura_ocular/punto.dart';
import 'package:pintura_ocular/modelos/modelo_punto.dart';
import 'dart:async';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<ModeloPunto> vPunto = [];
  Color colorActual = Colors.blue;
  double grosorActual = 12.0;
  bool isBorrando = false;
  bool mostrarRegla = false;
  Offset inicioRegla = Offset.zero;
  Offset finRegla = Offset.zero;
  bool usandoRegla = false;

  late EyeTracking eyeTracking;
  Offset? gazeActual;
  DateTime? tiempoMirada;

  @override
  void initState() {
    super.initState();
    eyeTracking = EyeTracking();
    _iniciarEyeTracking();
  }

  Future<void> _iniciarEyeTracking() async {
    try {
      await eyeTracking.initialize();
      await eyeTracking.requestCameraPermission();
      await eyeTracking.startTracking();

      eyeTracking.getGazeStream().listen((gazeData) {
        if (!mounted || gazeData.confidence < 0.6) return;
        final size = MediaQuery.of(context).size;
        setState(() {
          gazeActual = Offset(gazeData.x * size.width, gazeData.y * size.height);
        });
        _verificarDwell();
      });
    } catch (e) {
      print("Eye-tracking no disponible (se usa mouse/touch): $e");
    }
  }

  void _verificarDwell() {
    if (gazeActual == null) return;
    tiempoMirada ??= DateTime.now();
    if (DateTime.now().difference(tiempoMirada!) > const Duration(milliseconds: 800)) {
      _dibujarConMirada();
      tiempoMirada = null;
    }
  }

  void _dibujarConMirada() {
    final p = gazeActual!;
    setState(() {
      if (isBorrando) {
        vPunto.removeWhere((pt) =>
            (pt.x - p.dx).abs() < grosorActual * 2 && (pt.y - p.dy).abs() < grosorActual * 2);
      } else if (mostrarRegla && inicioRegla == Offset.zero) {
        inicioRegla = p;
      } else if (mostrarRegla && inicioRegla != Offset.zero) {
        finRegla = p;
        _trazarLineaRecta();
        inicioRegla = finRegla = Offset.zero;
      } else {
        vPunto.add(ModeloPunto(
          x: p.dx,
          y: p.dy,
          color: colorActual,
          grosor: grosorActual,
        ));
      }
    });
  }

  void _trazarLineaRecta() {
    final dx = finRegla.dx - inicioRegla.dx;
    final dy = finRegla.dy - inicioRegla.dy;
    final distancia = Offset(dx, dy).distance;
    final pasos = (distancia / (grosorActual / 2)).toInt().clamp(1, 1000);
    for (int i = 1; i <= pasos; i++) {
      final t = i / pasos;
      vPunto.add(ModeloPunto(
        x: inicioRegla.dx + t * dx,
        y: inicioRegla.dy + t * dy,
        color: colorActual,
        grosor: grosorActual,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Stack(
        children: [
          // Lienzo
          CustomPaint(painter: Punto(vPunto: vPunto)),

          // Regla
          if (mostrarRegla && inicioRegla != Offset.zero)
            CustomPaint(
              painter: HerramientasPainter(
                mostrarRegla: true,
                inicioRegla: inicioRegla,
                finRegla: finRegla,
                width: MediaQuery.of(context).size.width,
                height: MediaQuery.of(context).size.height,
              ),
            ),

          // Fallback completo con mouse / dedo
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onPanUpdate: (details) {
              setState(() => gazeActual = details.localPosition);
              _verificarDwell();
            },
            child: Container(color: Colors.transparent),
          ),

          // Cursor de mirada (grande y bonito)
          if (gazeActual != null)
            Positioned(
              left: gazeActual!.dx - 20,
              top: gazeActual!.dy - 20,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.cyan.withOpacity(0.7),
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: [
                    BoxShadow(color: Colors.cyan.withOpacity(0.5), blurRadius: 20)
                  ],
                ),
              ),
            ),

          // Toolbar
          ToolBar(
            colorActual: colorActual,
            grosorActual: grosorActual,
            isBorrando: isBorrando,
            mostrarRegla: mostrarRegla,
            onColorChanged: (c) => setState(() => colorActual = c),
            onGrosorChanged: (g) => setState(() => grosorActual = g),
            onBorrarChanged: (b) => setState(() => isBorrando = b),
            onReglaChanged: (r) => setState(() => mostrarRegla = r),
            onLimpiarTodo: () => setState(() => vPunto.clear()),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    eyeTracking.stopTracking();
    super.dispose();
  }
}