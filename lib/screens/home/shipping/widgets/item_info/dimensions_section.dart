import 'package:flutter/material.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/item_info_section_card.dart';

/// Section 3: Dimensi Barang (Panjang, Lebar, Tinggi dalam satuan cm).
class DimensionsSection extends StatelessWidget {
  final TextEditingController panjangController;
  final TextEditingController lebarController;
  final TextEditingController tinggiController;

  const DimensionsSection({
    super.key,
    required this.panjangController,
    required this.lebarController,
    required this.tinggiController,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final labelColor =
        isDarkMode ? ItemInfoPalette.mutedDark : ItemInfoPalette.mutedLight;

    Widget buildDimField({
      required String label,
      required TextEditingController controller,
      required Key fieldKey,
    }) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: ItemInfoPalette.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: labelColor,
              ),
            ),
            const SizedBox(height: 6),
            ItemInfoTextField(
              fieldKey: fieldKey,
              controller: controller,
              hintText: '0',
              suffixText: 'cm',
              isNumber: true,
              fontWeight: FontWeight.w700,
            ),
          ],
        ),
      );
    }

    return ItemInfoSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ItemInfoSectionHeader(
            icon: Icons.view_in_ar_outlined,
            title: 'Dimensi Barang',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              buildDimField(
                label: 'Panjang',
                controller: panjangController,
                fieldKey: const Key('field_panjang'),
              ),
              const SizedBox(width: 10),
              buildDimField(
                label: 'Lebar',
                controller: lebarController,
                fieldKey: const Key('field_lebar'),
              ),
              const SizedBox(width: 10),
              buildDimField(
                label: 'Tinggi',
                controller: tinggiController,
                fieldKey: const Key('field_tinggi'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
