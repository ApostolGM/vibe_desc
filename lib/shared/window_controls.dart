import 'package:window_manager/window_manager.dart';

Future<void> toggleFullscreen() async {
  final window = WindowManager.instance.getCurrent();
  if (window == null) return;
  window.isFullScreen = !window.isFullScreen;
}
