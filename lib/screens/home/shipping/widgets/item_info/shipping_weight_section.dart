import 'package:flutter/material.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/item_info_section_card.dart';

/// Section 4: Perhitungan Berat Pengiriman (Berat Aktual, Berat Volumetrik, Berat Pengiriman).
class ShippingWeightSection extends StatelessWidget {
  final double beratAktual;
  final double beratVolumetrik;
  final double beratPengiriman;
  final double volumeCm3;

  const ShippingWeightSection({
    super.key,
    required this.beratAktual,
    required this.beratVolumetrik,
    required this.beratPengiriman,
    required this.volumeCm3,
  });

  String _formatWeight(double val) {
    if (val <= 0) return '0 kg';
    return val % 1 == 0 ? '${val.toInt()} kg' : '${val.toStringAsFixed(1)} kg';
  }

  String _formatVolumeNumber(double val) {
    if (val <= 0) return '0';
    final rounded = val.round().toString();
    return rounded.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  void _showFormulaDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rumus Berat Pengiriman'),
        content: const Text(
          'Berat pengiriman mengambil nilai terbesar antara:\n'
          '• Berat Aktual (hasil timbangan)\n'
          '• Berat Volumetrik = (P × L × T) ÷ 6.000\n\n'
          'Aturan ini sesuai standar ekspedisi City Courier.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final bool isVolumetricHigher = beratVolumetrik > beratAktual;
    final Color neutralTileBg =
        isDarkMode ? ItemInfoPalette.darkBg : const Color(0xFFF8FAFC);
    final Color neutralTileBorder =
        isDarkMode ? ItemInfoPalette.borderDark : const Color(0xFFE5E7EB);
    final Color labelColor =
        isDarkMode ? ItemInfoPalette.mutedDark : ItemInfoPalette.mutedLight;
    final Color valueColor =
        isDarkMode ? Colors.white : ItemInfoPalette.secondary;

    return ItemInfoSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _showFormulaDialog(context),
            borderRadius: BorderRadius.circular(8),
            child: ItemInfoSectionHeader(
              icon: Icons.calculate_outlined,
              title: 'Perhitungan Berat Pengiriman',
              trailing: Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: labelColor,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Status Perbandingan Aktual vs Volumetrik
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isVolumetricHigher
                  ? (isDarkMode
                      ? Colors.orange.shade900.withValues(alpha: 0.25)
                      : const Color(0xFFFFF7ED))
                  : (isDarkMode
                      ? Colors.blue.shade900.withValues(alpha: 0.25)
                      : const Color(0xFFE0F2FE)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isVolumetricHigher ? 'Volumetrik Lebih Besar' : 'Aktual Lebih Besar',
              style: TextStyle(
                fontFamily: ItemInfoPalette.fontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isVolumetricHigher
                    ? const Color(0xFFEA580C)
                    : ItemInfoPalette.tertiary,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Tiga Kartu Informasi Berat dalam Satu Baris
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 300;
              final tilePadding = EdgeInsets.symmetric(
                horizontal: isCompact ? 6 : 8,
                vertical: 9,
              );

              final actualTile = Expanded(
                child: Container(
                  padding: tilePadding,
                  decoration: BoxDecoration(
                    color: neutralTileBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: neutralTileBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Berat Aktual',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: ItemInfoPalette.fontFamily,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                          color: labelColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatWeight(beratAktual),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: ItemInfoPalette.fontFamily,
                          fontSize: isCompact ? 13 : 14.5,
                          fontWeight: FontWeight.w700,
                          color: valueColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );

              final volumetricTile = Expanded(
                child: Container(
                  padding: tilePadding,
                  decoration: BoxDecoration(
                    color: neutralTileBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: neutralTileBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Berat Volumetrik',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: ItemInfoPalette.fontFamily,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                          color: labelColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatWeight(beratVolumetrik),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: ItemInfoPalette.fontFamily,
                          fontSize: isCompact ? 13 : 14.5,
                          fontWeight: FontWeight.w700,
                          color: valueColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_formatVolumeNumber(volumeCm3)} cm³',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: ItemInfoPalette.fontFamily,
                          fontSize: 9.5,
                          color: labelColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );

              final shippingTile = Expanded(
                child: Container(
                  padding: tilePadding,
                  decoration: BoxDecoration(
                    color: isDarkMode
                        ? ItemInfoPalette.primary.withValues(alpha: 0.14)
                        : ItemInfoPalette.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDarkMode
                          ? ItemInfoPalette.primary.withValues(alpha: 0.4)
                          : ItemInfoPalette.primarySoftBorder,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Berat Pengiriman',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: ItemInfoPalette.fontFamily,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: ItemInfoPalette.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatWeight(beratPengiriman),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: ItemInfoPalette.fontFamily,
                          fontSize: isCompact ? 13.5 : 15,
                          fontWeight: FontWeight.w800,
                          color: ItemInfoPalette.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'MAX',
                        style: TextStyle(
                          fontFamily: ItemInfoPalette.fontFamily,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: ItemInfoPalette.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              );

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    actualTile,
                    const SizedBox(width: 8),
                    volumetricTile,
                    const SizedBox(width: 8),
                    shippingTile,
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
