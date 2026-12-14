import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/billing/billing_screen.dart';
import 'package:foam_mobile/core/Screens/help/help_screen.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/views/services_screen.dart';
import 'package:foam_mobile/core/Screens/profile/profile_screen.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/authentication/model/log_out_model.dart';
import 'package:foam_mobile/theme/theme_main_provider.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/safe_network_image.dart';
import 'package:provider/provider.dart';

/// App version shown in the drawer footer (kept in sync with pubspec.yaml).
const String _appVersion = '1.0.1';

class MyDrawer extends StatelessWidget {
  final String firstName;
  final GlobalKey<ScaffoldMessengerState> scaffoldKey;

  const MyDrawer({
    required this.firstName,
    required this.scaffoldKey,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    final Size screenSize = MediaQuery.sizeOf(context);

    final String fullName = <String>[firstName, auth.lastName]
        .map((String part) => part.trim())
        .where((String part) => part.isNotEmpty)
        .join(' ');
    final String email = auth.email.trim();
    final String initials = _initials(firstName, auth.lastName);

    void showLogOutMessage(String message) {
      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: AppColors.surfaceContainerLowest,
            shape: RoundedRectangleBorder(borderRadius: FoamRadius.allXl),
            contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: FoamText.titleLg(color: AppColors.onSurface),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: DecisionButton(
                        text: 'Cancel',
                        color: AppColors.surfaceContainerLowest,
                        fontSize: 15,
                        border: false,
                        onPressed: () => Navigator.pop(dialogContext),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DecisionButton(
                        text: 'Log Out',
                        color: AppColors.primary,
                        fontSize: 15,
                        border: true,
                        onPressed: () {
                          LogoutClass.logOut(
                            dialogContext,
                            scaffoldKey,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    }

    return Drawer(
      width: (screenSize.width * 0.8).clamp(0.0, 320.0).toDouble(),
      elevation: 0,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(FoamRadius.sheet),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header: avatar, name/email and close action.
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      shape: BoxShape.circle,
                    ),
                    child: SafeNetworkImage(
                      imageUrl: auth.avatarUrl,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      shape: BoxShape.circle,
                      fallbackBuilder: (_) => Center(
                        child: Text(
                          initials,
                          style: FoamText.titleMd(color: AppColors.primary),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          fullName.isEmpty ? 'Friend' : fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              FoamText.headlineMd(color: AppColors.onSurface),
                        ),
                        if (email.isNotEmpty)
                          Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FoamText.labelSm(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Semantics(
                    button: true,
                    label: 'Close navigation menu',
                    child: InkWell(
                      onTap: () => Navigator.pop(context),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surfaceContainerLowest,
                          border: Border.all(
                            color: AppColors.outlineVariant,
                          ),
                        ),
                        child: Icon(
                          Icons.close,
                          size: 20,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Divider(
                height: 1,
                thickness: 1,
                color: AppColors.outlineVariant,
              ),
              const SizedBox(height: 20),

              // Navigation items.
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DrawerNavItem(
                        label: 'Profile',
                        icon: Icons.person_outline_rounded,
                        isActive: true,
                        onTap: () => Navigator.pushReplacementNamed(
                          context,
                          ProfileScreen.id,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _DrawerNavItem(
                        label: 'Services',
                        icon: Icons.local_offer_outlined,
                        onTap: () => Navigator.of(context)
                            .popAndPushNamed(ServicesScreen.id),
                      ),
                      const SizedBox(height: 4),
                      _DrawerNavItem(
                        label: 'Billing & Subscription',
                        icon: Icons.credit_card_rounded,
                        onTap: () => Navigator.popAndPushNamed(
                          context,
                          BillingScreen.id,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Container(
                          height: 1,
                          color: AppColors.outlineVariant,
                        ),
                      ),
                      _DrawerNavItem(
                        label: 'Settings',
                        icon: Icons.settings_outlined,
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(height: 4),
                      _DrawerNavItem(
                        label: 'Help & Support',
                        icon: Icons.help_outline_rounded,
                        onTap: () => Navigator.popAndPushNamed(
                          context,
                          HelpScreen.id,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Appearance: light, dark or follow the device.
              const SizedBox(height: 12),
              const _ThemeModeSelector(),

              // Footer: log out CTA and version.
              const SizedBox(height: 16),
              Material(
                color: AppColors.primary,
                borderRadius: FoamRadius.allMd,
                child: InkWell(
                  borderRadius: FoamRadius.allMd,
                  onTap: () {
                    showLogOutMessage('Are you Sure?');
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 24,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            'Log Out',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FoamText.labelLg(
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.logout_rounded,
                          size: 18,
                          color: AppColors.onPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Foam · v$_appVersion',
                textAlign: TextAlign.center,
                style: FoamText.labelSm(
                  color: AppColors.onSurfaceVariant,
                ).copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _initials(String first, String last) {
  final String f = first.trim();
  final String l = last.trim();
  if (f.isNotEmpty && l.isNotEmpty) {
    return '${f[0]}${l[0]}'.toUpperCase();
  }
  if (f.isNotEmpty) return f[0].toUpperCase();
  if (l.isNotEmpty) return l[0].toUpperCase();
  return 'U';
}

class _DrawerNavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _DrawerNavItem({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color labelColor =
        isActive ? AppColors.primary : AppColors.onSurface;
    final Color chevronColor =
        isActive ? AppColors.primary : AppColors.onSurfaceVariant;

    return Material(
      color: isActive ? AppColors.primaryTint : Colors.transparent,
      borderRadius: FoamRadius.allXl,
      child: InkWell(
        onTap: onTap,
        borderRadius: FoamRadius.allXl,
        hoverColor: AppColors.primaryTint,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.surfaceContainerLowest
                      : AppColors.surfaceContainerLow,
                  borderRadius: FoamRadius.allLg,
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.titleMd(color: labelColor),
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: chevronColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeModeSelector extends StatelessWidget {
  const _ThemeModeSelector();

  @override
  Widget build(BuildContext context) {
    final ThemeProvider theme = context.watch<ThemeProvider>();

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: FoamRadius.allXl,
      ),
      child: Row(
        children: [
          _ThemeModeOption(
            icon: Icons.light_mode_outlined,
            label: 'Light',
            isSelected: theme.themeMode == ThemeMode.light,
            onTap: () => theme.setThemeMode(ThemeMode.light),
          ),
          _ThemeModeOption(
            icon: Icons.dark_mode_outlined,
            label: 'Dark',
            isSelected: theme.themeMode == ThemeMode.dark,
            onTap: () => theme.setThemeMode(ThemeMode.dark),
          ),
          _ThemeModeOption(
            icon: Icons.brightness_auto_outlined,
            label: 'System',
            isSelected: theme.themeMode == ThemeMode.system,
            onTap: () => theme.setThemeMode(ThemeMode.system),
          ),
        ],
      ),
    );
  }
}

class _ThemeModeOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeModeOption({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color color =
        isSelected ? AppColors.primary : AppColors.onSurfaceVariant;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: '$label theme',
        child: Material(
          color: isSelected
              ? AppColors.surfaceContainerLowest
              : Colors.transparent,
          borderRadius: FoamRadius.allLg,
          child: InkWell(
            onTap: onTap,
            borderRadius: FoamRadius.allLg,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FoamText.labelSm(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DecisionButton extends StatelessWidget {
  final String text;
  final Color color;
  final double fontSize;
  final bool border;
  final Function()? onPressed;

  const DecisionButton({
    super.key,
    required this.text,
    required this.color,
    required this.fontSize,
    required this.onPressed,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    final bool filled = border;

    return Material(
      color: color,
      borderRadius: FoamRadius.all,
      child: InkWell(
        onTap: onPressed,
        borderRadius: FoamRadius.all,
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: 14.0,
            horizontal: 12.0,
          ),
          decoration: BoxDecoration(
            border: Border.all(
              color: filled ? color : AppColors.outlineVariant,
            ),
            borderRadius: FoamRadius.all,
          ),
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: FoamText.labelLg(
              color: filled ? AppColors.onPrimary : AppColors.primary,
            ).copyWith(fontSize: fontSize),
          ),
        ),
      ),
    );
  }
}
