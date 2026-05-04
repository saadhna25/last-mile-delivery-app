import 'package:flutter/material.dart';

class AppColors {
  static const Color background    = Color(0xFF2D1B6E);
  static const Color cardPurple    = Color(0xFF3D2490);
  static const Color buttonPurple  = Color(0xFF4C2FAB);
  static const Color accentPurple  = Color(0xFF7C5CBF);
  static const Color mapDark       = Color(0xFF1E1050);
  static const Color toastDark     = Color(0xFF1A0D45);

  static const Color lavender      = Color(0xFFEDE8FF);
  static const Color textPrimary   = Color(0xFFF0ECFF);
  static const Color textMuted     = Color(0xFFC4B5F4);
  static const Color textSubtle    = Color(0xFF9B88CC);
  static const Color textFaded     = Color(0xFF6B5B9A);

  static const Color green         = Color(0xFF86EFAC);
  static const Color greenBg       = Color(0x2686EFAC);
  static const Color greenBorder   = Color(0x4086EFAC);

  static const Color cardBg        = Color(0x14FFFFFF);
  static const Color cardBorder    = Color(0x1FFFFFFF);
  static const Color driverCardBg  = Color(0x664C2FAB);
  static const Color driverBorder  = Color(0x26C4B5F4);

  static const Color statusOnWayBg      = Color(0x2686EFAC);
  static const Color statusOnWayFg      = Color(0xFF86EFAC);
  static const Color statusOnWayBorder  = Color(0x4086EFAC);
  static const Color statusPackedBg     = Color(0x407C5CBF);
  static const Color statusPackedFg     = Color(0xFFC4B5F4);
  static const Color statusPackedBorder = Color(0x40C4B5F4);
  static const Color statusDeliveredBg     = Color(0x266B5B9A);
  static const Color statusDeliveredFg     = Color(0xFF6B5B9A);
  static const Color statusDeliveredBorder = Color(0x336B5B9A);

  // Legacy aliases
  static const Color primary       = buttonPurple;
  static const Color accent        = green;
  static const Color accentLight   = Color(0xFFA7F3C8);
  static const Color accentBg      = Color(0x1A86EFAC);
  static const Color surface       = cardPurple;
  static const Color surfaceElevated = mapDark;
  static const Color textSecondary = textMuted;
  static const Color error         = Color(0xFFFF6B6B);
  static const Color border        = cardBorder;
  static const Color divider       = Color(0x0FFFFFFF);
  static const Color pending       = Color(0xFFF6C142);
  static const Color pendingBg     = Color(0x33F6C142);
  static const Color assigned      = accentPurple;
  static const Color assignedBg    = Color(0x337C5CBF);
  static const Color pickedUp      = green;
  static const Color pickedUpBg    = greenBg;
  static const Color inTransit     = green;
  static const Color inTransitBg   = greenBg;
  static const Color delivered     = textFaded;
  static const Color deliveredBg   = Color(0x1A6B5B9A);
}

class AppTheme {
  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Satoshi',
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accentPurple,
        brightness: Brightness.dark,
        primary: AppColors.buttonPurple,
        secondary: AppColors.green,
        surface: AppColors.cardPurple,
        background: AppColors.background,
        error: AppColors.error,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Satoshi',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.buttonPurple,
          foregroundColor: AppColors.textPrimary,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: 'Satoshi',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.cardBorder),
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lavender.withOpacity(0.12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accentPurple, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        hintStyle: const TextStyle(color: AppColors.textSubtle, fontSize: 15, fontFamily: 'Satoshi'),
        labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14, fontFamily: 'Satoshi'),
        prefixIconColor: AppColors.accentPurple,
        suffixIconColor: AppColors.accentPurple,
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.cardBorder, width: 1),
        ),
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.divider, thickness: 0.5),
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: AppColors.textPrimary, fontFamily: 'Satoshi'),
        bodyLarge: TextStyle(color: AppColors.textPrimary, fontFamily: 'Satoshi'),
        bodyMedium: TextStyle(color: AppColors.textMuted, fontFamily: 'Satoshi'),
        bodySmall: TextStyle(color: AppColors.textSubtle, fontFamily: 'Satoshi'),
      ),
      iconTheme: const IconThemeData(color: AppColors.textMuted),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.toastDark,
        contentTextStyle: const TextStyle(color: AppColors.textMuted, fontFamily: 'Satoshi'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.greenBorder),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.green : AppColors.textFaded,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.greenBg : AppColors.cardBg,
        ),
      ),
    );
  }
}

class AppConstants {
  static const String baseUrl = 'http://10.0.2.2:3000/api';
  static const int locationUpdateIntervalSeconds = 30;
  static const String googleMapsApiKey = 'AIzaSyC-z-uV3rDo2xJMzNzp6FhtIJaQHrsip7E';

  static const Map<String, String> statusLabels = {
    'pending': 'Pending',
    'assigned': 'Driver Assigned',
    'pickedUp': 'Package Picked Up',
    'inTransit': 'In Transit',
    'delivered': 'Delivered',
  };

  static const Map<String, String> statusDescriptions = {
    'pending': 'Waiting for a driver to accept',
    'assigned': 'A driver is heading to pickup',
    'pickedUp': 'Package picked up, en route',
    'inTransit': 'On the way to destination',
    'delivered': 'Successfully delivered',
  };
}
