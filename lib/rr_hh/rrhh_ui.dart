import 'package:flutter/material.dart';

class RrhhUi {
  static const Color background = Color(0xFFF3F4F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFEEF0F7);
  static const Color primary = Color(0xFF1F2E4D);
  static const Color primaryDark = Color(0xFF1F2E4D);
  static const Color accent = Color(0xFFC5CEDD);
  static const Color border = Color(0xFFE1E4EE);
  static const Color textPrimary = Color(0xFF1B1D2E);
  static const Color textMuted = Color(0xFF6B7084);

  static PreferredSizeWidget appBar(String title) {
    return AppBar(
      title: Text(title),
      backgroundColor: surface,
      foregroundColor: textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    );
  }

  static BoxDecoration cardDecoration({
    Color? color,
    bool highlighted = false,
  }) {
    return BoxDecoration(
      color: color ?? surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: highlighted ? accent : border,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x12000000),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    );
  }

  static InputDecoration inputDecoration(
    String label, {
    IconData? icon,
    String? helper,
  }) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
      prefixIcon: icon == null ? null : Icon(icon, color: primary),
      filled: true,
      fillColor: surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: primary, width: 1.4),
      ),
    );
  }

  static ButtonStyle primaryButtonStyle = ElevatedButton.styleFrom(
    backgroundColor: primary,
    foregroundColor: Colors.white,
    elevation: 0,
    minimumSize: const Size(double.infinity, 52),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
  );

  static ButtonStyle secondaryButtonStyle = OutlinedButton.styleFrom(
    foregroundColor: primaryDark,
    side: const BorderSide(color: border),
    backgroundColor: surface,
    minimumSize: const Size(double.infinity, 52),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
  );

  static Color statusColor(String status) {
    switch (status) {
      case 'Vigente':
        return const Color(0xFF2E8B57);
      case 'Finiquito en proceso':
      case 'Por finiquitar':
        return const Color(0xFFE59B2F);
      case 'Por renovar':
        return const Color(0xFF6B5BB8);
      case 'Finiquitado':
        return const Color(0xFFC75A5A);
      case 'Vencido':
        return const Color(0xFFD96A43);
      default:
        return textMuted;
    }
  }

  static Color statusTint(String status) {
    switch (status) {
      case 'Vigente':
        return const Color(0xFFE5F4EC);
      case 'Finiquito en proceso':
      case 'Por finiquitar':
        return const Color(0xFFFFF1D9);
      case 'Por renovar':
        return const Color(0xFFEDEAFE);
      case 'Finiquitado':
        return const Color(0xFFFBE5E5);
      case 'Vencido':
        return const Color(0xFFFCE8DF);
      default:
        return surfaceSoft;
    }
  }
}
