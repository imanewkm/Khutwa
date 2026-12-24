# Models

## Obstacle detection: `yolov8n.tflite`

A YOLOv8n model trained on 24 street classes and exported to TensorFlow Lite
(float16). The class list is `modelLabels` in `lib/constants/yolo_config.dart`
and must match the model.

- Input: `[1, 320, 320, 3]`, float32 from 0 to 1, RGB, letterboxed
- Output: `[1, 28, 2100]` (4 box values + 24 class scores, 2,100 candidates)

Int8 models also work: the app detects the type and converts the values. Without
this file the app still runs, but it can't detect obstacles.

## Distance estimation: `depth.tflite` (optional, not included)

A single-channel depth model such as MiDaS-small at 256×256. Without it, distance
is estimated from the size of the obstacle in the image. Settings and calibration
values are in `lib/constants/depth_config.dart`.
