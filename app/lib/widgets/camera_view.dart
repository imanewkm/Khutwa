import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../controller/app_controller.dart';
import '../models/detection.dart';
import '../theme.dart';
import 'bbox_painter.dart';

/// Small camera preview on the main tile, so a sighted helper can check where
/// the phone is pointing. Shows nothing while the camera is off.
class CameraView extends StatelessWidget {
  final AppController controller;
  const CameraView({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cam = controller.cameraController;
    if (!controller.cameraOn || cam == null || !cam.value.isInitialized) {
      return const SizedBox.shrink();
    }
    return Container(
      width: 96,
      height: 128,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Brand.night,
      ),
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: cam.value.previewSize?.height ?? 1,
          height: cam.value.previewSize?.width ?? 1,
          child: ValueListenableBuilder<List<RawBox>>(
            valueListenable: controller.boxesNotifier,
            builder: (_, boxes, child) => CustomPaint(
                foregroundPainter: BBoxPainter(boxes), child: child),
            child: CameraPreview(cam),
          ),
        ),
      ),
    );
  }
}
