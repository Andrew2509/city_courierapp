import 'dart:io';
import 'package:flutter/material.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/item_info_section_card.dart';

/// Section 6: Foto Barang (counter 0/3 Foto, tombol Tambah Foto, daftar aturan & thumbnail).
class ItemPhotosSection extends StatelessWidget {
  final List<File> photos;
  final VoidCallback onAddPhotoTap;
  final ValueChanged<File> onPhotoPreviewTap;
  final ValueChanged<int> onRemovePhotoAt;

  const ItemPhotosSection({
    super.key,
    required this.photos,
    required this.onAddPhotoTap,
    required this.onPhotoPreviewTap,
    required this.onRemovePhotoAt,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final muted =
        isDarkMode ? ItemInfoPalette.mutedDark : ItemInfoPalette.mutedLight;

    return ItemInfoSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ItemInfoSectionHeader(
            icon: Icons.camera_alt_outlined,
            title: 'Foto Barang',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: isDarkMode
                    ? ItemInfoPalette.darkBg
                    : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isDarkMode
                      ? ItemInfoPalette.borderDark
                      : const Color(0xFFE5E7EB),
                ),
              ),
              child: Text(
                '${photos.length}/3 Foto',
                style: TextStyle(
                  fontFamily: ItemInfoPalette.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: photos.isNotEmpty ? ItemInfoPalette.primary : muted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (photos.isEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildAddPhotoBox(isDarkMode, width: 118),
                const SizedBox(width: 14),
                Expanded(child: _buildRulesList(muted)),
              ],
            )
          else ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (photos.length < 3) ...[
                    _buildAddPhotoBox(isDarkMode, width: 92),
                    const SizedBox(width: 10),
                  ],
                  ...List.generate(photos.length, (index) {
                    final photoFile = photos[index];
                    return Container(
                      width: 80,
                      height: 76,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDarkMode
                              ? ItemInfoPalette.borderDark
                              : ItemInfoPalette.borderLight,
                        ),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          GestureDetector(
                            onTap: () => onPhotoPreviewTap(photoFile),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: Image.file(
                                photoFile,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              key: Key('btn_remove_photo_$index'),
                              onTap: () => onRemovePhotoAt(index),
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _buildRulesList(muted),
          ],
        ],
      ),
    );
  }

  Widget _buildAddPhotoBox(bool isDarkMode, {required double width}) {
    return GestureDetector(
      key: const Key('btn_add_photo'),
      onTap: onAddPhotoTap,
      child: Container(
        width: width,
        height: 76,
        decoration: BoxDecoration(
          color: isDarkMode
              ? ItemInfoPalette.primary.withValues(alpha: 0.14)
              : ItemInfoPalette.primarySoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDarkMode
                ? ItemInfoPalette.primary.withValues(alpha: 0.38)
                : ItemInfoPalette.primarySoftBorder,
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_a_photo,
              color: ItemInfoPalette.primary,
              size: 22,
            ),
            SizedBox(height: 5),
            Text(
              'Tambah Foto',
              style: TextStyle(
                fontFamily: ItemInfoPalette.fontFamily,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: ItemInfoPalette.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRulesList(Color textColor) {
    Widget bullet(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text(
            text,
            style: TextStyle(
              fontFamily: ItemInfoPalette.fontFamily,
              fontSize: 11.5,
              height: 1.35,
              color: textColor,
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        bullet('• Maks. 3 foto barang'),
        bullet('• Ukuran maks. 5MB per foto'),
        bullet('• Format: JPG, PNG'),
      ],
    );
  }
}
