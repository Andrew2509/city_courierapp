import 'package:flutter/material.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/item_info_section_card.dart';

/// Section 1: Jenis & Detail Paket (Jenis Kiriman, Kategori Barang, Deskripsi Barang).
class PackageDetailsSection extends StatelessWidget {
  final String jenisKiriman;
  final String? kategoriBarang;
  final TextEditingController deskripsiController;
  final ValueChanged<String> onJenisKirimanChanged;
  final ValueChanged<String?> onKategoriChanged;

  const PackageDetailsSection({
    super.key,
    required this.jenisKiriman,
    required this.kategoriBarang,
    required this.deskripsiController,
    required this.onJenisKirimanChanged,
    required this.onKategoriChanged,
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
            icon: Icons.inventory_2_outlined,
            title: 'Jenis & Detail Paket',
          ),
          const SizedBox(height: 12),

          Text(
            'Jenis Kiriman',
            style: TextStyle(
              fontFamily: ItemInfoPalette.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 6),
          _buildJenisKirimanToggle(isDarkMode),

          if (jenisKiriman == 'Barang') ...[
            const SizedBox(height: 12),
            Text(
              'Kategori Barang',
              style: TextStyle(
                fontFamily: ItemInfoPalette.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: labelColor,
              ),
            ),
            const SizedBox(height: 6),
            _buildKategoriDropdown(isDarkMode),

            const SizedBox(height: 12),
            Text(
              'Nama / Deskripsi Barang',
              style: TextStyle(
                fontFamily: ItemInfoPalette.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: labelColor,
              ),
            ),
            const SizedBox(height: 6),
            ItemInfoTextField(
              fieldKey: const Key('field_deskripsi_barang'),
              controller: deskripsiController,
              hintText: 'Contoh: Peralatan Rumah Tangga',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildJenisKirimanToggle(bool isDarkMode) {
    Widget buildSegment(String label) {
      final isActive = jenisKiriman == label;
      return Expanded(
        child: GestureDetector(
          onTap: () => onJenisKirimanChanged(label),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: isActive ? ItemInfoPalette.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: ItemInfoPalette.fontFamily,
                color: isActive
                    ? Colors.white
                    : (isDarkMode ? Colors.grey.shade400 : const Color(0xFF4B5563)),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDarkMode ? ItemInfoPalette.darkBg : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          buildSegment('Dokumen'),
          buildSegment('Barang'),
        ],
      ),
    );
  }

  Widget _buildKategoriDropdown(bool isDarkMode) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDarkMode ? ItemInfoPalette.darkBg : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDarkMode
              ? ItemInfoPalette.borderDark
              : ItemInfoPalette.borderLight,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          key: const Key('dropdown_kategori_barang'),
          value: kategoriBarang,
          isExpanded: true,
          dropdownColor: isDarkMode ? ItemInfoPalette.darkCard : Colors.white,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: isDarkMode
                ? ItemInfoPalette.mutedDark
                : ItemInfoPalette.mutedLight,
            size: 20,
          ),
          style: TextStyle(
            fontFamily: ItemInfoPalette.fontFamily,
            color: isDarkMode ? Colors.white : ItemInfoPalette.secondary,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
          items: const [
            DropdownMenuItem(value: '', child: Text('Pilih Kategori')),
            DropdownMenuItem(value: 'pakaian', child: Text('Pakaian & Fashion')),
            DropdownMenuItem(value: 'elektronik', child: Text('Elektronik')),
            DropdownMenuItem(value: 'makanan', child: Text('Makanan & Minuman')),
            DropdownMenuItem(value: 'kosmetik', child: Text('Kosmetik / Farmasi')),
            DropdownMenuItem(value: 'lainnya', child: Text('Lainnya')),
          ],
          onChanged: onKategoriChanged,
        ),
      ),
    );
  }
}
