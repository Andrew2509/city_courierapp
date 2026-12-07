import 'package:flutter/material.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/item_info_section_card.dart';

/// Tombol utama Simpan Detail Barang di bagian bawah layar dengan safe area.
class SaveItemButton extends StatelessWidget {
  final bool isOverCapacity;
  final VoidCallback onPressed;

  const SaveItemButton({
    super.key,
    required this.isOverCapacity,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      decoration: BoxDecoration(
        color: isDarkMode ? ItemInfoPalette.darkBg : ItemInfoPalette.neutralBg,
      ),
      child: Material(
        color: isOverCapacity
            ? Colors.grey.shade400
            : ItemInfoPalette.primary,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: const Key('btn_save_item_info'),
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            alignment: Alignment.center,
            child: Text(
              isOverCapacity
                  ? 'Kapasitas Melebihi Batas'
                  : 'Simpan Detail Barang',
              style: const TextStyle(
                fontFamily: ItemInfoPalette.fontFamily,
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
