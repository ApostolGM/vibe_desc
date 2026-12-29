import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path/path.dart' as p;

class IconRegistry {
  static const Map<String, IconData> material = {
    'person': Icons.person_outline,
    'lightbulb': Icons.lightbulb_outline,
    'code': Icons.code,
    'check': Icons.check_box_outlined,
    'folder': Icons.folder_outlined,
    'star': Icons.star_border,
    'flag': Icons.flag_outlined,
    'bug': Icons.bug_report_outlined,
    'book': Icons.menu_book_outlined,
    'email': Icons.email_outlined,
    'chat': Icons.chat_bubble_outline,
    'search': Icons.search,
    'settings': Icons.settings_outlined,
    'home': Icons.home_outlined,
    'work': Icons.work_outline,
    'event': Icons.event_outlined,
    'list': Icons.list,
    'description': Icons.description_outlined,
    'note': Icons.note_alt_outlined,
    'attach': Icons.attach_file,
    'link': Icons.link,
    'image': Icons.image_outlined,
    'video': Icons.videocam_outlined,
    'music': Icons.music_note_outlined,
    'location': Icons.location_on_outlined,
    'shopping': Icons.shopping_cart_outlined,
    'money': Icons.attach_money,
    'phone': Icons.phone_outlined,
    'camera': Icons.camera_alt_outlined,
    'palette': Icons.palette_outlined,
    'bolt': Icons.bolt,
    'heart': Icons.favorite_border,
    'thumb': Icons.thumb_up_outlined,
    'warning': Icons.warning_amber_outlined,
    'info': Icons.info_outline,
    'help': Icons.help_outline,
    'edit': Icons.edit_outlined,
    'delete': Icons.delete_outline,
    'add': Icons.add,
    'close': Icons.close,
    'check_circle': Icons.check_circle_outline,
    'play': Icons.play_arrow_outlined,
    'pause': Icons.pause,
  };

  static IconData? materialByKey(String key) => material[key];
  static List<String> get materialKeys => material.keys.toList();
}

class CardIcon extends StatelessWidget {
  final String iconRef;
  final double size;
  final Color? color;
  final bool tintable;

  const CardIcon({
    super.key,
    required this.iconRef,
    this.size = 24,
    this.color,
    this.tintable = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.white;
    if (iconRef.startsWith('mat:')) {
      final data = IconRegistry.materialByKey(iconRef.substring(4));
      return Icon(data ?? Icons.help_outline, size: size, color: c);
    }
    if (iconRef.startsWith('emoji:')) {
      return Text(
        iconRef.substring(6),
        style: TextStyle(fontSize: size * 0.85, height: 1),
      );
    }
    if (iconRef.startsWith('svg:')) {
      final path = iconRef.substring(4);
      if (path.startsWith('data/') || p.isAbsolute(path)) {
        final file =
            File(p.isAbsolute(path) ? path : p.join(Directory.current.path, path));
        if (!file.existsSync()) {
          return Icon(Icons.broken_image_outlined, size: size, color: c);
        }
        return _tint(SvgPicture.file(file, width: size, height: size), c);
      }
      return _tint(SvgPicture.asset(path, width: size, height: size), c);
    }
    if (iconRef.startsWith('file:')) {
      final path = iconRef.substring(5);
      final file =
          File(p.isAbsolute(path) ? path : p.join(Directory.current.path, path));
      if (!file.existsSync()) {
        return Icon(Icons.broken_image_outlined, size: size, color: c);
      }
      return Image.file(file, width: size, height: size, fit: BoxFit.contain);
    }
    final data = IconRegistry.materialByKey(iconRef);
    if (data != null) return Icon(data, size: size, color: c);
    return Icon(Icons.help_outline, size: size, color: c);
  }

  Widget _tint(Widget child, Color color) {
    if (!tintable) return child;
    return ColorFiltered(
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      child: child,
    );
  }
}