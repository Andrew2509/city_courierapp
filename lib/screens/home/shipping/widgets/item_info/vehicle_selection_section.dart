import 'package:flutter/material.dart';
import 'package:city_courierapp/models/shipping/vehicle_capacity_config.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/item_info_section_card.dart';

/// Section 5: Pilihan Kendaraan dengan Banner Rekomendasi Otomatis + Satu Dropdown 5 Armada.
class VehicleSelectionSection extends StatelessWidget {
  final String selectedVehicleId;
  final VehicleDetectionResult detectionResult;
  final double beratAktual;
  final double beratPengiriman;
  final double panjang;
  final double lebar;
  final double tinggi;
  final ValueChanged<String> onVehicleSelected;
  final ValueChanged<VehicleSelectionValidation> onVehicleRejected;
  final bool wrapInCard;
  final bool enforceCapacityValidation;

  const VehicleSelectionSection({
    super.key,
    required this.selectedVehicleId,
    required this.detectionResult,
    required this.beratAktual,
    required this.beratPengiriman,
    required this.panjang,
    required this.lebar,
    required this.tinggi,
    required this.onVehicleSelected,
    required this.onVehicleRejected,
    this.wrapInCard = true,
    this.enforceCapacityValidation = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final selectedSpec = VehicleCapacityConfig.resolve(selectedVehicleId);
    final labelColor =
        isDarkMode ? ItemInfoPalette.mutedDark : ItemInfoPalette.mutedLight;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ItemInfoSectionHeader(
          icon: Icons.two_wheeler_outlined,
          title: 'Pilihan Kendaraan',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isDarkMode
                  ? ItemInfoPalette.primary.withValues(alpha: 0.16)
                  : ItemInfoPalette.primarySoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Deteksi Otomatis',
              style: TextStyle(
                fontFamily: ItemInfoPalette.fontFamily,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: ItemInfoPalette.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        _buildRecommendationBanner(isDarkMode),

        const SizedBox(height: 12),
        Text(
          'Jenis Kendaraan',
          style: TextStyle(
            fontFamily: ItemInfoPalette.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: labelColor,
          ),
        ),
        const SizedBox(height: 6),

        VehicleDropdown(
          selectedSpec: selectedSpec,
          detectionResult: detectionResult,
          beratAktual: beratAktual,
          beratPengiriman: beratPengiriman,
          panjang: panjang,
          lebar: lebar,
          tinggi: tinggi,
          enforceCapacityValidation: enforceCapacityValidation,
          onVehicleSelected: onVehicleSelected,
          onVehicleRejected: onVehicleRejected,
        ),
      ],
    );

    if (!wrapInCard) {
      return content;
    }

    return ItemInfoSectionCard(child: content);
  }

  Widget _buildRecommendationBanner(bool isDarkMode) {
    final isOver = detectionResult.isOverCapacity;
    final recommendedSpec = detectionResult.recommendedVehicle != null
        ? VehicleCapacityConfig.resolve(detectionResult.recommendedVehicle)
        : null;

    final Color bgColor;
    final Color borderColor;
    final Color iconColor;
    final Color titleColor;
    final Color bodyColor;
    final IconData iconData;
    final String bannerTitle;
    final String bannerSubtitle;

    if (isOver || recommendedSpec == null) {
      bgColor = isDarkMode
          ? Colors.red.shade900.withValues(alpha: 0.22)
          : const Color(0xFFFEF2F2);
      borderColor =
          isDarkMode ? Colors.red.shade800 : const Color(0xFFFECACA);
      iconColor = const Color(0xFFDC2626);
      titleColor = isDarkMode ? Colors.red.shade200 : const Color(0xFF991B1B);
      bodyColor = isDarkMode ? Colors.red.shade300 : const Color(0xFFB91C1C);
      iconData = Icons.warning_amber_rounded;
      bannerTitle = 'Membutuhkan Penanganan / Kendaraan Khusus';
      bannerSubtitle = detectionResult.message;
    } else {
      bgColor = isDarkMode
          ? Colors.green.shade900.withValues(alpha: 0.22)
          : const Color(0xFFECFDF5);
      borderColor =
          isDarkMode ? Colors.green.shade800 : const Color(0xFFBBF7D0);
      iconColor = const Color(0xFF16A34A);
      titleColor =
          isDarkMode ? Colors.green.shade200 : const Color(0xFF14532D);
      bodyColor = isDarkMode ? Colors.green.shade300 : const Color(0xFF166534);
      iconData = Icons.check_circle;
      bannerTitle = '${recommendedSpec.name} Direkomendasikan';
      bannerSubtitle = recommendedSpec.id == 'motor'
          ? 'Sesuai dengan ukuran dan berat barang Anda.'
          : detectionResult.message;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(iconData, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bannerTitle,
                  style: TextStyle(
                    fontFamily: ItemInfoPalette.fontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  bannerSubtitle,
                  style: TextStyle(
                    fontFamily: ItemInfoPalette.fontFamily,
                    fontSize: 11.5,
                    height: 1.3,
                    color: bodyColor,
                  ),
                ),
                if (isOver && detectionResult.exceededReasons.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  ...detectionResult.exceededReasons.map(
                    (reason) => Padding(
                      padding: const EdgeInsets.only(bottom: 1),
                      child: Text(
                        '• $reason',
                        style: TextStyle(
                          fontFamily: ItemInfoPalette.fontFamily,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: titleColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dropdown tunggal Jenis Kendaraan sesuai screenshot referensi,
/// membuka daftar pilihan 5 armada lengkap dengan validasi kapasitas.
class VehicleDropdown extends StatelessWidget {
  final VehicleCapacityLimit selectedSpec;
  final VehicleDetectionResult detectionResult;
  final double beratAktual;
  final double beratPengiriman;
  final double panjang;
  final double lebar;
  final double tinggi;
  final ValueChanged<String> onVehicleSelected;
  final ValueChanged<VehicleSelectionValidation> onVehicleRejected;
  final bool enforceCapacityValidation;

  const VehicleDropdown({
    super.key,
    required this.selectedSpec,
    required this.detectionResult,
    required this.beratAktual,
    required this.beratPengiriman,
    required this.panjang,
    required this.lebar,
    required this.tinggi,
    required this.onVehicleSelected,
    required this.onVehicleRejected,
    this.enforceCapacityValidation = true,
  });

  void _openVehicleMenu(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDarkMode ? ItemInfoPalette.darkCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: isDarkMode
                          ? Colors.grey.shade700
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  'Pilih Jenis Kendaraan',
                  style: TextStyle(
                    fontFamily: ItemInfoPalette.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color:
                        isDarkMode ? Colors.white : ItemInfoPalette.secondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sesuaikan armada dengan berat dan dimensi barang Anda.',
                  style: TextStyle(
                    fontFamily: ItemInfoPalette.fontFamily,
                    fontSize: 12,
                    color: isDarkMode
                        ? ItemInfoPalette.mutedDark
                        : ItemInfoPalette.mutedLight,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: VehicleCapacityConfig.gridOrder.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final spec = VehicleCapacityConfig.gridOrder[index];
                      final fits = !enforceCapacityValidation ||
                          spec.fits(
                            weight: beratPengiriman,
                            length: panjang,
                            width: lebar,
                            height: tinggi,
                          );
                      final isSelected = selectedSpec.id == spec.id;
                      final isRecommended = !detectionResult.isOverCapacity &&
                          detectionResult.recommendedVehicle == spec.id;

                      return InkWell(
                        key: Key('item_info_vehicle_${spec.id}'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          if (enforceCapacityValidation) {
                            final validation =
                                VehicleCapacityConfig.validateSelection(
                              vehicleId: spec.id,
                              weight: beratAktual,
                              length: panjang,
                              width: lebar,
                              height: tinggi,
                            );
                            if (!validation.isValid) {
                              onVehicleRejected(validation);
                              return;
                            }
                          }
                          onVehicleSelected(spec.id);
                        },
                        child: Opacity(
                          opacity: fits ? 1.0 : 0.62,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? (isDarkMode
                                      ? ItemInfoPalette.primary
                                          .withValues(alpha: 0.14)
                                      : ItemInfoPalette.primarySoft)
                                  : (isDarkMode
                                      ? ItemInfoPalette.darkBg
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? ItemInfoPalette.primary
                                    : (isDarkMode
                                        ? ItemInfoPalette.borderDark
                                        : ItemInfoPalette.borderLight),
                                width: isSelected ? 1.6 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? ItemInfoPalette.primary
                                        : (isDarkMode
                                            ? ItemInfoPalette.darkCard
                                            : const Color(0xFFF8FAFC)),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    spec.icon,
                                    size: 22,
                                    color: isSelected
                                        ? Colors.white
                                        : ItemInfoPalette.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            spec.name,
                                            style: TextStyle(
                                              fontFamily:
                                                  ItemInfoPalette.fontFamily,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: isSelected
                                                  ? ItemInfoPalette.primary
                                                  : (isDarkMode
                                                      ? Colors.white
                                                      : ItemInfoPalette
                                                          .secondary),
                                            ),
                                          ),
                                          if (isRecommended)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFDCFCE7),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                'Direkomendasikan',
                                                style: TextStyle(
                                                  fontFamily: ItemInfoPalette
                                                      .fontFamily,
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF15803D),
                                                ),
                                              ),
                                            )
                                          else if (!fits)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFEE2E2),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                'Melebihi Batas',
                                                style: TextStyle(
                                                  fontFamily: ItemInfoPalette
                                                      .fontFamily,
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFFB91C1C),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Maks. ${spec.maxWeightLabel} • Dimensi: ${spec.dimensionsSpacedLabel}',
                                        style: TextStyle(
                                          fontFamily:
                                              ItemInfoPalette.fontFamily,
                                          fontSize: 11,
                                          color: isDarkMode
                                              ? ItemInfoPalette.mutedDark
                                              : ItemInfoPalette.mutedLight,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(
                                    Icons.check_circle,
                                    color: ItemInfoPalette.primary,
                                    size: 20,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final muted =
        isDarkMode ? ItemInfoPalette.mutedDark : ItemInfoPalette.mutedLight;
    final bool isOver = detectionResult.isOverCapacity;

    return InkWell(
      key: const Key('vehicle_dropdown_button'),
      onTap: () => _openVehicleMenu(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isDarkMode ? ItemInfoPalette.darkBg : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOver
                ? Colors.red.shade300
                : (isDarkMode
                    ? ItemInfoPalette.borderDark
                    : ItemInfoPalette.borderLight),
          ),
        ),
        child: Row(
          children: [
            // Ikon & Nama Kendaraan Terpilih
            Icon(
              selectedSpec.icon,
              size: 26,
              color: ItemInfoPalette.primary,
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
              child: Text(
                selectedSpec.name,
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

            // Pembatas Vertikal Tipis
            Container(
              width: 1,
              height: 36,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              color: isDarkMode
                  ? ItemInfoPalette.borderDark
                  : ItemInfoPalette.borderLight,
            ),

            // Kapasitas Maks. Berat & Dimensi
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shopping_bag_outlined, size: 13, color: muted),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Maks. ${selectedSpec.maxWeightLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: ItemInfoPalette.fontFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: isDarkMode
                                ? Colors.grey.shade300
                                : const Color(0xFF4B5563),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(Icons.view_in_ar_outlined, size: 13, color: muted),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Dimensi: ${selectedSpec.dimensionsSpacedLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: ItemInfoPalette.fontFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: isDarkMode
                                ? Colors.grey.shade300
                                : const Color(0xFF4B5563),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 6),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: muted,
            ),
          ],
        ),
      ),
    );
  }
}
