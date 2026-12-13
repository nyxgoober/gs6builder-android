import 'package:material_ui/material_ui.dart';

/// Keep in sync with `version:` in pubspec.yaml.
const String kAppVersion = '0.1.0';

/// GitHub repo the update check reads releases from.
const String kRepo = 'nyxgoober/gs6builder-android';

/// The launcher icon, clipped to a circle for the info and license headers.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: Image.asset(
      'assets/icon/app_icon.png',
      width: size,
      height: size,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
    ),
  );
}
