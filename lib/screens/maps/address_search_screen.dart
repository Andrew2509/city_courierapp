import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/address_model.dart';
import '../../providers/address_search_provider.dart';
import '../../services/maps/address_query_normalizer.dart';
import 'location_picker_screen.dart';

/// Halaman pencarian alamat detail (Photon + Backend + Nominatim dengan debounce,
/// location bias, detail wilayah lengkap, dan fallback input manual pada peta).
class AddressSearchScreen extends StatefulWidget {
  final double? biasLatitude;
  final double? biasLongitude;
  final String title;

  const AddressSearchScreen({
    super.key,
    this.biasLatitude,
    this.biasLongitude,
    this.title = 'Cari Alamat',
  });

  @override
  State<AddressSearchScreen> createState() => _AddressSearchScreenState();
}

class _AddressSearchScreenState extends State<AddressSearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openMapPicker({
    Address? initialAddress,
    bool openManualFallback = false,
  }) async {
    Address? safeAddress = initialAddress;
    if (safeAddress != null &&
        !AddressQueryNormalizer.hasValidCoordinates(
          safeAddress.latitude,
          safeAddress.longitude,
        )) {
      safeAddress = null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Koordinat lokasi belum tersedia. Tandai titik lokasi langsung pada peta.',
            ),
          ),
        );
      }
    }
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          initialAddress: safeAddress,
          openManualFallbackOnStart: openManualFallback,
        ),
      ),
    );
    if (result != null && mounted) {
      Navigator.pop(context, result);
    }
  }

  String _buildPrimaryTitle(Address address) {
    final poi = address.poiName?.trim();
    final street = address.streetName?.trim();
    final house = address.houseNumber?.trim();

    if (poi != null && poi.isNotEmpty) {
      return poi;
    }
    if (street != null && street.isNotEmpty) {
      if (house != null &&
          house.isNotEmpty &&
          !street.toLowerCase().contains('no.')) {
        return '$street No. $house';
      }
      return street;
    }
    return address.formattedAddress.isNotEmpty
        ? address.formattedAddress
        : 'Titik Lokasi';
  }

  String _buildDetailSubtitle(Address address) {
    final parts = <String>[];
    void addUnique(String? raw) {
      if (raw == null) return;
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return;
      if (!parts.any((p) => p.toLowerCase() == trimmed.toLowerCase())) {
        parts.add(trimmed);
      }
    }

    final hasPoiTitle =
        address.poiName != null && address.poiName!.trim().isNotEmpty;
    final street = address.streetName?.trim();
    final house = address.houseNumber?.trim();
    if (hasPoiTitle && street != null && street.isNotEmpty) {
      final streetLine =
          (house != null &&
              house.isNotEmpty &&
              !street.toLowerCase().contains('no.'))
          ? '$street No. $house'
          : street;
      addUnique(streetLine);
    }
    addUnique(address.neighbourhood);
    if (address.village != null && address.village!.trim().isNotEmpty) {
      final v = address.village!.trim();
      addUnique(
        v.toLowerCase().startsWith('kel') || v.toLowerCase().startsWith('desa')
            ? v
            : 'Kel. $v',
      );
    }
    if (address.district != null && address.district!.trim().isNotEmpty) {
      final d = address.district!.trim();
      addUnique(d.toLowerCase().startsWith('kec') ? d : 'Kec. $d');
    }
    addUnique(address.city);
    addUnique(address.province);
    addUnique(address.postalCode);

    return parts.isNotEmpty ? parts.join(', ') : address.formattedAddress;
  }

  Widget _buildResultTile(Address address) {
    final title = _buildPrimaryTitle(address);
    final detail = _buildDetailSubtitle(address);
    final category = address.category?.trim();
    final hasCoords = AddressQueryNormalizer.hasValidCoordinates(
      address.latitude,
      address.longitude,
    );

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 6,
      ),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4ED),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.location_on_outlined,
          color: Color(0xFFFF5A00),
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Color(0xFF111827),
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (category != null && category.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4ED),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  category,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFC2410C),
                  ),
                ),
              ),
              const SizedBox(height: 3),
            ],
            Text(
              detail,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
                height: 1.35,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (hasCoords) ...[
              const SizedBox(height: 2),
              Text(
                '${address.latitude.toStringAsFixed(5)}, ${address.longitude.toStringAsFixed(5)}',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ],
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: Color(0xFF94A3B8),
      ),
      onTap: () => _openMapPicker(initialAddress: address),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF111827),
        title: Text(
          widget.title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: Color(0xFF111827),
          ),
        ),
        actions: [
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                context.read<AddressSearchProvider>().clearSearch();
                _searchController.clear();
                setState(() {});
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF111827),
              ),
              decoration: InputDecoration(
                hintText: 'Cari nama kampus, gedung, rumah sakit, jalan, atau wilayah...',
                hintStyle: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF6B7280),
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFFFF5A00),
                ),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: Color(0xFFFF5A00),
                    width: 1.5,
                  ),
                ),
              ),
              onChanged: (value) {
                setState(() {});
                context.read<AddressSearchProvider>().searchAddress(
                  value,
                  latitude: widget.biasLatitude,
                  longitude: widget.biasLongitude,
                );
              },
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          Expanded(
            child: Consumer<AddressSearchProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: Color(0xFFFF5A00)),
                        SizedBox(height: 14),
                        Text(
                          'Mencari alamat detail...',
                          style: TextStyle(color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  );
                }

                if (provider.searchResults.isNotEmpty) {
                  return ListView.separated(
                    itemCount: provider.searchResults.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (context, index) =>
                        _buildResultTile(provider.searchResults[index]),
                  );
                }

                if (provider.errorMessage != null ||
                    _searchController.text.trim().length >= 3) {
                  final isNetErr = provider.isNetworkError;
                  final approx = provider.approximateResults;
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isNetErr
                                ? Icons.wifi_off_rounded
                                : Icons.location_searching_rounded,
                            size: 46,
                            color: isNetErr
                                ? const Color(0xFFDC2626)
                                : const Color(0xFFFF5A00),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            provider.errorMessage ??
                                'Alamat belum ditemukan? Kamu bisa menentukan titik lokasi langsung pada peta.',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF111827),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isNetErr
                                ? 'Periksa koneksi internet Anda lalu coba lagi, atau tandai titik lokasi langsung pada peta.'
                                : 'Contoh: Jalan Semolowaru, UNTAG Surabaya, RSUD, atau Kantor Kecamatan.',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF64748B),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (approx.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Lokasi paling mendekati:',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Material(
                              color: const Color(0xFFF8FAFC),
                              clipBehavior: Clip.antiAlias,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Column(
                                children: approx
                                    .take(3)
                                    .map(_buildResultTile)
                                    .toList(),
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          if (isNetErr)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: OutlinedButton.icon(
                                onPressed: () => context
                                    .read<AddressSearchProvider>()
                                    .searchAddress(
                                      _searchController.text,
                                      latitude: widget.biasLatitude,
                                      longitude: widget.biasLongitude,
                                      forceUpdate: true,
                                    ),
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Coba Lagi'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF111827),
                                  side: const BorderSide(
                                    color: Color(0xFFCBD5E1),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ElevatedButton.icon(
                            onPressed: () => _openMapPicker(),
                            icon: const Icon(Icons.map_outlined),
                            label: const Text('Pilih Lokasi pada Peta'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF5A00),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () =>
                                _openMapPicker(openManualFallback: true),
                            icon: const Icon(
                              Icons.edit_location_alt_outlined,
                              size: 18,
                            ),
                            label: const Text('Isi Alamat Manual'),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF0095FC),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Ketik minimal 3 karakter untuk mencari nama jalan, gang, perumahan, atau wilayah.',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () => _openMapPicker(),
                          icon: const Icon(
                            Icons.map_outlined,
                            color: Color(0xFFFF5A00),
                          ),
                          label: const Text(
                            'Pilih Titik Langsung di Peta',
                            style: TextStyle(color: Color(0xFF111827)),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFE2E8F0)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
