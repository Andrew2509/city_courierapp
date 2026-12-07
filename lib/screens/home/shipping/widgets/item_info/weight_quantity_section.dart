import 'package:flutter/material.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/item_info_section_card.dart';

/// Section 2: Berat & Jumlah (input berat dengan pilihan Kg/Gram & stepper jumlah barang).
class WeightQuantitySection extends StatelessWidget {
  final TextEditingController beratController;
  final String weightUnit; // 'kg' atau 'gram'
  final int jumlahBarang;
  final ValueChanged<String> onUnitChanged;
  final VoidCallback onDecrementQuantity;
  final VoidCallback onIncrementQuantity;

  const WeightQuantitySection({
    super.key,
    required this.beratController,
    required this.weightUnit,
    required this.jumlahBarang,
    required this.onUnitChanged,
    required this.onDecrementQuantity,
    required this.onIncrementQuantity,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final labelColor =
        isDarkMode ? ItemInfoPalette.mutedDark : ItemInfoPalette.mutedLight;

    return ItemInfoSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ItemInfoSectionHeader(
            icon: Icons.scale_outlined,
            title: 'Berat & Jumlah',
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Kolom Kiri: Input Berat + Pilihan Kg / Gram
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Berat',
                            style: TextStyle(
                              fontFamily: ItemInfoPalette.fontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: labelColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildUnitPill('kg', 'Kg', isDarkMode),
                                  const SizedBox(width: 4),
                                  _buildUnitPill('gram', 'Gram', isDarkMode),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ItemInfoTextField(
                        fieldKey: const Key('field_berat'),
                        controller: beratController,
                        hintText: '0',
                        suffixText: weightUnit == 'gram' ? 'Gram' : 'Kg',
                        isNumber: true,
                        fontWeight: FontWeight.w700,
                      ),
                    ],
                  ),
                ),

                // Pembatas Vertikal Tipis
                Container(
                  width: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: isDarkMode
                      ? ItemInfoPalette.borderDark
                      : ItemInfoPalette.borderLight,
                ),

                // Kolom Kanan: Jumlah Barang
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          'Jumlah Barang',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: ItemInfoPalette.fontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: labelColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color:
                              isDarkMode ? ItemInfoPalette.darkBg : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDarkMode
                                ? ItemInfoPalette.borderDark
                                : ItemInfoPalette.borderLight,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            InkWell(
                              key: const Key('btn_qty_minus'),
                              onTap: onDecrementQuantity,
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  Icons.remove_circle_outline,
                                  size: 20,
                                  color: jumlahBarang > 1
                                      ? (isDarkMode
                                          ? Colors.grey.shade300
                                          : const Color(0xFF4B5563))
                                      : Colors.grey.shade400,
                                ),
                              ),
                            ),
                            Text(
                              jumlahBarang.toString(),
                              style: TextStyle(
                                fontFamily: ItemInfoPalette.fontFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isDarkMode
                                    ? Colors.white
                                    : ItemInfoPalette.secondary,
                              ),
                            ),
                            InkWell(
                              key: const Key('btn_qty_plus'),
                              onTap: onIncrementQuantity,
                              borderRadius: BorderRadius.circular(16),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.add_circle,
                                  size: 20,
                                  color: ItemInfoPalette.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnitPill(String unitValue, String label, bool isDarkMode) {
    final selected = weightUnit == unitValue;
    return GestureDetector(
      key: Key('weight_unit_$unitValue'),
      onTap: () => onUnitChanged(unitValue),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: selected
              ? ItemInfoPalette.primary
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: ItemInfoPalette.fontFamily,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? Colors.white
                : (isDarkMode
                    ? ItemInfoPalette.mutedDark
                    : ItemInfoPalette.mutedLight),
          ),
        ),
      ),
    );
  }
}
