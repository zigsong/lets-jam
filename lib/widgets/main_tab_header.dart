import 'package:flutter/material.dart';
import 'package:lets_jam/screens/settings_screen/settings_screen.dart';
import 'package:lets_jam/utils/color_seed_enum.dart';
import 'package:lets_jam/utils/navigation.dart';
import 'package:lets_jam/widgets/notification_bell.dart';

class MainTabHeader extends StatelessWidget {
  const MainTabHeader(
      {super.key, required this.title, this.showBackButton = false});

  final String title;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (showBackButton) const BackButton(),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: ColorSeed.boldOrangeStrong.color,
              ),
            ),
          ),
          const NotificationBell(),
          const SizedBox(width: 12),
          Semantics(
            label: '설정',
            button: true,
            child: GestureDetector(
              onTap: () => pushScreen(context, const SettingsScreen()),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Image.asset('assets/icons/settings.png',
                    width: 28, height: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
