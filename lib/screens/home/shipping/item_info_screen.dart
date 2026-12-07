import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:city_courierapp/models/shipping/vehicle_capacity_config.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/dimensions_section.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/item_info_section_card.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/item_photos_section.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/package_details_section.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/save_item_button.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/shipping_weight_section.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/vehicle_selection_section.dart';
import 'package:city_courierapp/screens/home/shipping/widgets/item_info/weight_quantity_section.dart';

class ItemInfoScreen extends StatefulWidget {
  final String initialVehicle;
  final double? initialBerat;
  final double? initialPanjang;
  final double? initialLebar;
  final double? initialTinggi;
  final int? initialJumlah;
  final String? initialDeskripsi;
  final String? initialKategori;
  final String? initialCatatan;
  final List<String>? initialPhotoPaths;
  final bool showVehicleSelector;

  /// 'Barang' atau 'Dokumen', dipilih otomatis dari tombol layanan beranda.
  final String initialJenisKiriman;

  const ItemInfoScreen({
    super.key,
    this.initialVehicle = 'motor',
    this.initialJenisKiriman = 'Barang',
    this.initialBerat,
    this.initialPanjang,
    this.initialLebar,
    this.initialTinggi,
    this.initialJumlah,
    this.initialDeskripsi,
    this.initialKategori,
    this.initialCatatan,
    this.initialPhotoPaths,
    this.showVehicleSelector = true,
  });

  @override
  State<ItemInfoScreen> createState() => _ItemInfoScreenState();
}

class _ItemInfoScreenState extends State<ItemInfoScreen> {
  bool get isDarkMode => Theme.of(context).brightness == Brightness.dark;
  late String jenisKiriman; // 'Dokumen' or 'Barang'
  String? kategoriBarang = 'lainnya';
  late String selectedKendaraan;

  late final TextEditingController deskripsiController;
  late final TextEditingController panjangController;
  late final TextEditingController lebarController;
  late final TextEditingController tinggiController;
  late final TextEditingController beratController;
  late final TextEditingController catatanController;

  String _weightUnit = 'kg'; // 'kg' atau 'gram'
  int jumlahBarang = 1;

  // Daftar file foto barang nyata
  final List<File> _itemPhotos = [];
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    jenisKiriman =
        widget.initialJenisKiriman == 'Dokumen' ? 'Dokumen' : 'Barang';
    deskripsiController = TextEditingController(
      text: widget.initialDeskripsi ??
          (jenisKiriman == 'Dokumen' ? 'Dokumen' : 'Peralatan Rumah Tangga'),
    );
    panjangController = TextEditingController(
      text: widget.initialPanjang != null
          ? (widget.initialPanjang! % 1 == 0
              ? widget.initialPanjang!.toInt().toString()
              : widget.initialPanjang!.toString())
          : '30',
    );
    lebarController = TextEditingController(
      text: widget.initialLebar != null
          ? (widget.initialLebar! % 1 == 0
              ? widget.initialLebar!.toInt().toString()
              : widget.initialLebar!.toString())
          : '20',
    );
    tinggiController = TextEditingController(
      text: widget.initialTinggi != null
          ? (widget.initialTinggi! % 1 == 0
              ? widget.initialTinggi!.toInt().toString()
              : widget.initialTinggi!.toString())
          : '15',
    );
    beratController = TextEditingController(
      text: widget.initialBerat != null
          ? (widget.initialBerat! % 1 == 0
              ? widget.initialBerat!.toInt().toString()
              : widget.initialBerat!.toString())
          : '1.5',
    );
    catatanController = TextEditingController(
      text: widget.initialCatatan ?? '',
    );

    if (widget.initialJumlah != null) {
      jumlahBarang = widget.initialJumlah!;
    }
    if (widget.initialKategori != null) {
      kategoriBarang = widget.initialKategori;
    }

    if (widget.initialPhotoPaths != null) {
      for (final path in widget.initialPhotoPaths!) {
        final file = File(path);
        if (file.existsSync()) {
          _itemPhotos.add(file);
        }
      }
    }

    // Evaluasi awal kendaraan berdasarkan berat dan dimensi
    final normalizedInit = VehicleCapacityConfig.normalizeId(
      widget.initialVehicle,
    );
    final initialDetection = VehicleCapacityConfig.detect(
      weight: berat,
      length: panjang,
      width: lebar,
      height: tinggi,
    );
    final initSelectionValidation = VehicleCapacityConfig.validateSelection(
      vehicleId: normalizedInit,
      weight: berat,
      length: panjang,
      width: lebar,
      height: tinggi,
    );

    if (widget.initialBerat != null && initSelectionValidation.isValid) {
      selectedKendaraan = normalizedInit;
    } else if (initialDetection.isValid &&
        initialDetection.recommendedVehicle != null) {
      selectedKendaraan = initialDetection.recommendedVehicle!;
    } else {
      selectedKendaraan = normalizedInit;
    }

    panjangController.addListener(_onDimensionOrWeightChanged);
    lebarController.addListener(_onDimensionOrWeightChanged);
    tinggiController.addListener(_onDimensionOrWeightChanged);
    beratController.addListener(_onDimensionOrWeightChanged);
  }

  void _onDimensionOrWeightChanged() {
    final result = detectionResult;
    if (result.isValid && result.recommendedVehicle != null) {
      selectedKendaraan = result.recommendedVehicle!;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    panjangController.removeListener(_onDimensionOrWeightChanged);
    lebarController.removeListener(_onDimensionOrWeightChanged);
    tinggiController.removeListener(_onDimensionOrWeightChanged);
    beratController.removeListener(_onDimensionOrWeightChanged);
    deskripsiController.dispose();
    panjangController.dispose();
    lebarController.dispose();
    tinggiController.dispose();
    beratController.dispose();
    catatanController.dispose();
    super.dispose();
  }

  double get panjang =>
      double.tryParse(panjangController.text.replaceAll(',', '.')) ?? 0.0;
  double get lebar =>
      double.tryParse(lebarController.text.replaceAll(',', '.')) ?? 0.0;
  double get tinggi =>
      double.tryParse(tinggiController.text.replaceAll(',', '.')) ?? 0.0;
  double get _rawBerat =>
      double.tryParse(beratController.text.replaceAll(',', '.')) ?? 0.0;
  double get berat => _weightUnit == 'gram' ? (_rawBerat / 1000.0) : _rawBerat;

  /// Berat aktual barang (kg)
  double get beratAktual => berat;

  /// Berat volumetrik: (Panjang × Lebar × Tinggi) ÷ 6000
  double get beratVolumetrik => VehicleCapacityConfig.calculateVolumetricWeight(
        length: panjang,
        width: lebar,
        height: tinggi,
      );

  /// Berat pengiriman yang digunakan: MAX(Berat Aktual, Berat Volumetrik)
  double get beratPengiriman => VehicleCapacityConfig.calculateShippingWeight(
        actualWeight: beratAktual,
        volumetricWeight: beratVolumetrik,
      );

  /// Alias untuk kompatibilitas ke belakang
  double get beratVolume => beratVolumetrik;

  /// Rumus volume: Panjang × Lebar × Tinggi (dalam satuan cm³)
  double get volumeCm3 => VehicleCapacityConfig.calculateVolumeCm3(
        length: panjang,
        width: lebar,
        height: tinggi,
      );

  /// Konversi volume ke satuan Liter (1 Liter = 1.000 cm³)
  double get volumeLiter => VehicleCapacityConfig.convertCm3ToLiter(volumeCm3);

  /// Deteksi otomatis jenis kendaraan secara real-time
  VehicleDetectionResult get detectionResult => VehicleCapacityConfig.detect(
        weight: beratAktual,
        length: panjang,
        width: lebar,
        height: tinggi,
      );

  void _handleUnitChanged(String newUnit) {
    if (_weightUnit == newUnit) return;
    final currentRaw = _rawBerat;
    setState(() {
      if (currentRaw > 0) {
        final converted = newUnit == 'gram'
            ? (currentRaw * 1000).roundToDouble()
            : (currentRaw / 1000.0);
        beratController.text = converted % 1 == 0
            ? converted.toInt().toString()
            : converted.toString();
      }
      _weightUnit = newUnit;
    });
  }

  // --- FUNGSI AMBIL FOTO (KAMERA / GALERI) ---
  Future<void> _pickImage(ImageSource source) async {
    if (_itemPhotos.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maksimal 3 foto barang.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        final lowerPath = pickedFile.path.toLowerCase();
        final bool hasExt = lowerPath.contains('.');
        final bool isAllowedFormat = !hasExt ||
            lowerPath.endsWith('.jpg') ||
            lowerPath.endsWith('.jpeg') ||
            lowerPath.endsWith('.png');
        if (!isAllowedFormat) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Format foto harus JPG atau PNG.'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }

        final file = File(pickedFile.path);
        final fileSize = await file.length();
        // Cek ukuran file max 5 MB (5 * 1024 * 1024 bytes)
        if (fileSize > 5 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ukuran foto melebihi batas 5MB.'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }

        if (mounted) {
          setState(() {
            _itemPhotos.add(file);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengambil foto: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showImageSourcePicker(BuildContext context, bool dark) {
    if (_itemPhotos.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maksimal 3 foto barang telah tercapai.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: dark ? ItemInfoPalette.darkCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color:
                          dark ? Colors.grey.shade700 : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  'Tambah Foto Barang',
                  style: TextStyle(
                    fontFamily: ItemInfoPalette.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: dark ? Colors.white : Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih sumber foto (${_itemPhotos.length}/3 foto)',
                  style: TextStyle(
                    fontFamily: ItemInfoPalette.fontFamily,
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ItemInfoPalette.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: ItemInfoPalette.primary,
                      size: 22,
                    ),
                  ),
                  title: Text(
                    'Ambil Foto dari Kamera',
                    style: TextStyle(
                      fontFamily: ItemInfoPalette.fontFamily,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: dark ? Colors.white : Colors.grey.shade800,
                    ),
                  ),
                  subtitle: Text(
                    'Gunakan kamera untuk memotret barang langsung',
                    style: TextStyle(
                      fontFamily: ItemInfoPalette.fontFamily,
                      fontSize: 11,
                      color:
                          dark ? Colors.grey.shade400 : Colors.grey.shade500,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                ),
                const Divider(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ItemInfoPalette.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.photo_library,
                      color: ItemInfoPalette.primary,
                      size: 22,
                    ),
                  ),
                  title: Text(
                    'Pilih dari Galeri',
                    style: TextStyle(
                      fontFamily: ItemInfoPalette.fontFamily,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: dark ? Colors.white : Colors.grey.shade800,
                    ),
                  ),
                  subtitle: Text(
                    'Pilih foto yang sudah tersimpan di perangkat',
                    style: TextStyle(
                      fontFamily: ItemInfoPalette.fontFamily,
                      fontSize: 11,
                      color:
                          dark ? Colors.grey.shade400 : Colors.grey.shade500,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPhotoPreview(File photoFile) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                photoFile,
                fit: BoxFit.contain,
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSave() {
    if (detectionResult.isOverCapacity) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(VehicleCapacityConfig.messageOverCapacity),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    final selectionValidation = VehicleCapacityConfig.validateSelection(
      vehicleId: selectedKendaraan,
      weight: beratAktual,
      length: panjang,
      width: lebar,
      height: tinggi,
    );
    if (!selectionValidation.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            selectionValidation.message ??
                VehicleCapacityConfig.messageOverCapacity,
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    if (jenisKiriman == 'Barang' &&
        (kategoriBarang == null || kategoriBarang!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih kategori barang terlebih dahulu'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (jenisKiriman == 'Barang' &&
        kategoriBarang == 'lainnya' &&
        deskripsiController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama atau deskripsi barang tidak boleh kosong'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (berat <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Berat barang harus lebih besar dari 0 kg'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (jenisKiriman == 'Barang' &&
        (panjang <= 0 || lebar <= 0 || tinggi <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Panjang, lebar, dan tinggi paket harus lebih dari 0 cm',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    String finalDeskripsi = deskripsiController.text.trim();
    if (jenisKiriman == 'Dokumen') {
      finalDeskripsi = finalDeskripsi.isEmpty ? 'Dokumen' : finalDeskripsi;
    } else if (kategoriBarang != 'lainnya' &&
        (finalDeskripsi.isEmpty ||
            finalDeskripsi == 'Peralatan Rumah Tangga')) {
      switch (kategoriBarang) {
        case 'pakaian':
          finalDeskripsi = 'Pakaian & Fashion';
          break;
        case 'elektronik':
          finalDeskripsi = 'Elektronik';
          break;
        case 'makanan':
          finalDeskripsi = 'Makanan & Minuman';
          break;
        case 'kosmetik':
          finalDeskripsi = 'Kosmetik / Farmasi';
          break;
        default:
          finalDeskripsi = 'Peralatan Rumah Tangga';
      }
    }

    Navigator.pop(context, {
      'status': 'tersimpan',
      'deskripsi': finalDeskripsi,
      'kategori': kategoriBarang,
      'catatan': catatanController.text.trim(),
      'berat': beratAktual,
      'beratAktual': beratAktual,
      'panjang': panjang,
      'lebar': lebar,
      'tinggi': tinggi,
      'volumeCm3': volumeCm3,
      'volumeLiter': volumeLiter,
      'beratVolume': beratVolumetrik,
      'beratVolumetrik': beratVolumetrik,
      'beratPengiriman': beratPengiriman,
      'shippingWeight': beratPengiriman,
      'jumlahBarang': jumlahBarang,
      'vehicleType': selectedKendaraan,
      'photoPaths': _itemPhotos.map((f) => f.path).toList(),
      'detectionStatus': detectionResult.status.name,
      'detectionMessage': detectionResult.message,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor:
            isDarkMode ? ItemInfoPalette.darkBg : ItemInfoPalette.neutralBg,
        body: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Jenis & Detail Paket
                    PackageDetailsSection(
                      jenisKiriman: jenisKiriman,
                      kategoriBarang: kategoriBarang,
                      deskripsiController: deskripsiController,
                      onJenisKirimanChanged: (value) {
                        setState(() {
                          jenisKiriman = value;
                        });
                      },
                      onKategoriChanged: (value) {
                        setState(() {
                          kategoriBarang = value;
                        });
                      },
                    ),

                    if (jenisKiriman == 'Barang') ...[
                      const SizedBox(height: 12),

                      // 2. Berat & Jumlah
                      WeightQuantitySection(
                        beratController: beratController,
                        weightUnit: _weightUnit,
                        jumlahBarang: jumlahBarang,
                        onUnitChanged: _handleUnitChanged,
                        onDecrementQuantity: () {
                          if (jumlahBarang > 1) {
                            setState(() {
                              jumlahBarang--;
                            });
                          }
                        },
                        onIncrementQuantity: () {
                          setState(() {
                            jumlahBarang++;
                          });
                        },
                      ),

                      const SizedBox(height: 12),

                      // 3. Dimensi Barang
                      DimensionsSection(
                        panjangController: panjangController,
                        lebarController: lebarController,
                        tinggiController: tinggiController,
                      ),

                      const SizedBox(height: 12),

                      // 4. Perhitungan Berat Pengiriman
                      ShippingWeightSection(
                        beratAktual: beratAktual,
                        beratVolumetrik: beratVolumetrik,
                        beratPengiriman: beratPengiriman,
                        volumeCm3: volumeCm3,
                      ),
                    ],

                    // 5. Pilihan Kendaraan (Dropdown 5 Armada + Banner Rekomendasi)
                    if (widget.showVehicleSelector) ...[
                      const SizedBox(height: 12),
                      VehicleSelectionSection(
                        selectedVehicleId: selectedKendaraan,
                        detectionResult: detectionResult,
                        beratAktual: beratAktual,
                        beratPengiriman: beratPengiriman,
                        panjang: panjang,
                        lebar: lebar,
                        tinggi: tinggi,
                        onVehicleSelected: (vehicleId) {
                          setState(() {
                            selectedKendaraan = vehicleId;
                          });
                        },
                        onVehicleRejected: (validation) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  validation.message ??
                                      VehicleCapacityConfig.messageOverCapacity,
                                ),
                                backgroundColor: detectionResult.isOverCapacity
                                    ? Colors.red
                                    : Colors.orange,
                              ),
                            );
                        },
                      ),
                    ],

                    // 6. Foto Barang
                    const SizedBox(height: 12),
                    ItemPhotosSection(
                      photos: _itemPhotos,
                      onAddPhotoTap: () =>
                          _showImageSourcePicker(context, isDarkMode),
                      onPhotoPreviewTap: _showPhotoPreview,
                      onRemovePhotoAt: (index) {
                        setState(() {
                          _itemPhotos.removeAt(index);
                        });
                      },
                    ),

                    // 7. Catatan Tambahan (Opsional, menjaga kompatibilitas fitur catatan kurir)
                    const SizedBox(height: 12),
                    ItemInfoSectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const ItemInfoSectionHeader(
                            icon: Icons.edit_note_outlined,
                            title: 'Catatan Tambahan (Opsional)',
                          ),
                          const SizedBox(height: 10),
                          ItemInfoTextField(
                            fieldKey: const Key('field_catatan'),
                            controller: catatanController,
                            hintText:
                                'Tambahkan catatan untuk kurir atau petugas...',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 7. Tombol Simpan Detail Barang (Sticky di bawah dengan SafeArea, tidak menutupi konten)
            SaveItemButton(
              isOverCapacity: detectionResult.isOverCapacity,
              onPressed: _handleSave,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: topPadding + 10,
        bottom: 14,
        left: 8,
        right: 16,
      ),
      color: ItemInfoPalette.primary,
      child: Row(
        children: [
          IconButton(
            key: const Key('btn_back_item_info'),
            onPressed: () => Navigator.pop(context),
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            icon: const Icon(
              Icons.arrow_back,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 4),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Informasi Barang',
                  style: TextStyle(
                    fontFamily: ItemInfoPalette.fontFamily,
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Detail spesifikasi & kalkulasi pengiriman',
                  style: TextStyle(
                    fontFamily: ItemInfoPalette.fontFamily,
                    color: Color(0xE6FFFFFF),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

extension ColorsExtension on Colors {
  static MaterialColor get slate =>
      const MaterialColor(0xFF0F172A, <int, Color>{
        50: Color(0xFFF8FAFC),
        100: Color(0xFFF1F5F9),
        200: Color(0xFFE2E8F0),
        300: Color(0xFFCBD5E1),
        400: Color(0xFF94A3B8),
        500: Color(0xFF64748B),
        600: Color(0xFF475569),
        700: Color(0xFF334155),
        800: Color(0xFF1E293B),
        900: Color(0xFF0F172A),
      });
}
