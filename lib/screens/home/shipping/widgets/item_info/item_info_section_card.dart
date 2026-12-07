import 'package:flutter/material.dart';

/// Konstanta palet visual resmi City Courier untuk halaman Informasi Barang.
class ItemInfoPalette {
  ItemInfoPalette._();

  static const Color primary = Color(0xFFFF5A00);
  static const Color primarySoft = Color(0xFFFFF4EE);
  static const Color primarySoftBorder = Color(0xFFFFD8C2);
  static const Color secondary = Color(0xFF111827);
  static const Color tertiary = Color(0xFF0095FC);
  static const Color neutralBg = Color(0xFFF8FAFC);
  static const Color darkBg = Color(0xFF0F172A);
  static const Color darkCard = Color(0xFF1E293B);
  static const Color borderLight = Color(0xFFE5E7EB);
  static const Color borderDark = Color(0xFF334155);
  static const Color mutedLight = Color(0xFF6B7280);
  static const Color mutedDark = Color(0xFF94A3B8);
  static const String fontFamily = 'Plus Jakarta Sans';
}

/// Kontainer kartu bersih untuk tiap section pada halaman Informasi Barang.
class ItemInfoSectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const ItemInfoSectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: isDarkMode ? ItemInfoPalette.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDarkMode
              ? ItemInfoPalette.borderDark
              : ItemInfoPalette.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkMode ? 0.14 : 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Header section konsisten dengan ikon kotak oranye lembut dan judul rapi.
class ItemInfoSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;

  const ItemInfoSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: isDarkMode
                ? ItemInfoPalette.primary.withValues(alpha: 0.16)
                : ItemInfoPalette.primarySoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDarkMode
                  ? ItemInfoPalette.primary.withValues(alpha: 0.35)
                  : ItemInfoPalette.primarySoftBorder,
            ),
          ),
          child: Icon(
            icon,
            size: 16,
            color: ItemInfoPalette.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: ItemInfoPalette.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isDarkMode ? Colors.white : ItemInfoPalette.secondary,
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

/// Kotak input sederhana dengan border tipis dan radius seragam.
class ItemInfoTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final Key? fieldKey;
  final String? suffixText;
  final bool isNumber;
  final TextAlign textAlign;
  final FontWeight fontWeight;

  const ItemInfoTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.fieldKey,
    this.suffixText,
    this.isNumber = false,
    this.textAlign = TextAlign.start,
    this.fontWeight = FontWeight.w500,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 41,
      decoration: BoxDecoration(
        color: isDarkMode ? ItemInfoPalette.darkBg : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDarkMode
              ? ItemInfoPalette.borderDark
              : ItemInfoPalette.borderLight,
        ),
      ),
      alignment: Alignment.center,
      child: TextField(
        key: fieldKey,
        controller: controller,
        keyboardType: isNumber
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        textAlign: textAlign,
        style: TextStyle(
          fontFamily: ItemInfoPalette.fontFamily,
          color: isDarkMode ? Colors.white : ItemInfoPalette.secondary,
          fontSize: isNumber ? 14 : 13.5,
          fontWeight: fontWeight,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: hintText,
          hintStyle: TextStyle(
            fontFamily: ItemInfoPalette.fontFamily,
            color: Colors.grey.shade400,
            fontSize: 13,
            fontWeight: FontWeight.w400,
          ),
          suffixIcon: suffixText != null
              ? UnconstrainedBox(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Text(
                      suffixText!,
                      style: TextStyle(
                        fontFamily: ItemInfoPalette.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isDarkMode
                            ? ItemInfoPalette.mutedDark
                            : ItemInfoPalette.mutedLight,
                      ),
                    ),
                  ),
                )
              : null,
          suffixIconConstraints: const BoxConstraints(minWidth: 28, minHeight: 24),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
        ),
      ),
    );
  }
}
