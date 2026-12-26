import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../models/artisan_model.dart';
import '../../providers/artisan_provider.dart';
import '../../providers/location_provider.dart';
import '../../repositories/artisan_repository.dart';
import '../../themes/app_colors.dart';
import '../../utils/extensions.dart';
import '../../utils/helpers.dart';
import '../../widgets/artisan_card.dart';
import 'artisan_details_screen.dart';

/// Map view showing nearby artisans as markers using OpenStreetMap.
class MapViewScreen extends StatefulWidget {
  const MapViewScreen({super.key});

  @override
  State<MapViewScreen> createState() => _MapViewScreenState();
}

class _MapViewScreenState extends State<MapViewScreen> {
  final MapController _mapController = MapController();
  ArtisanModel? _selectedArtisan;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadArtisans());
  }

  Future<void> _loadArtisans() async {
    final location = context.read<LocationProvider>();
    final artisanProvider = context.read<ArtisanProvider>();

    if (!location.hasLocation) {
      await location.fetchCurrentLocation();
    }
    await artisanProvider.search(
      filter: const ArtisanSearchFilter(onlyApproved: false),
    );
  }

  List<Marker> _buildMarkers(
    List<ArtisanModel> artisans,
    LocationProvider location,
  ) {
    final markers = <Marker>[];
    final centerLat = location.latitude ?? 6.5244;
    final centerLng = location.longitude ?? 3.3792;

    // Current user position marker
    if (location.hasLocation) {
      markers.add(
        Marker(
          point: LatLng(centerLat, centerLng),
          width: 44,
          height: 44,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue.withAlpha(60),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.blueAccent, width: 2),
            ),
            child: const Center(
              child: Icon(
                Icons.my_location,
                color: Colors.blueAccent,
                size: 22,
              ),
            ),
          ),
        ),
      );
    }

    // Registered Artisan markers with Name & Category Icon
    for (int i = 0; i < artisans.length; i++) {
      final artisan = artisans[i];
      final lat = artisan.latitude ?? (centerLat + ((i % 5) * 0.012 - 0.024));
      final lng =
          artisan.longitude ?? (centerLng + ((i / 5).floor() * 0.015 - 0.015));

      final isAvailable = artisan.isAvailable;
      final isSelected = _selectedArtisan?.uid == artisan.uid;
      final displayName = artisan.businessName.isNotEmpty
          ? artisan.businessName
          : artisan.fullName;
      final categoryIcon = Helpers.categoryIcon(
        artisan.categoryId.isNotEmpty ? artisan.categoryId : artisan.trade,
      );

      markers.add(
        Marker(
          point: LatLng(lat, lng),
          width: isSelected ? 140 : 120,
          height: isSelected ? 76 : 66,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () => setState(() => _selectedArtisan = artisan),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Name Tag Pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.primary.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.white : AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                // Category Icon Pin
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isAvailable ? AppColors.success : AppColors.warning,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    categoryIcon,
                    color: Colors.white,
                    size: isSelected ? 20 : 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Artisans Map')),
      body: Consumer2<ArtisanProvider, LocationProvider>(
        builder: (context, artisanProvider, location, _) {
          final artisans = artisanProvider.nearbyArtisans.isNotEmpty
              ? artisanProvider.nearbyArtisans
              : artisanProvider.searchResults;

          final initialTarget = location.hasLocation
              ? LatLng(location.latitude!, location.longitude!)
              : const LatLng(6.5244, 3.3792);

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: initialTarget,
                  initialZoom: 13.0,
                  onTap: (_, __) => setState(() => _selectedArtisan = null),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.artisanhub.artisan_hub',
                  ),
                  MarkerLayer(markers: _buildMarkers(artisans, location)),
                ],
              ),
              if (artisanProvider.isLoadingNearby || artisanProvider.isLoading)
                const Positioned(
                  top: 16,
                  left: 0,
                  right: 0,
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (_selectedArtisan != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16 + MediaQuery.paddingOf(context).bottom,
                  child: _ArtisanPreviewSheet(
                    artisan: _selectedArtisan!,
                    onClose: () => setState(() => _selectedArtisan = null),
                    onDetails: () {
                      final id = _selectedArtisan!.uid;
                      setState(() => _selectedArtisan = null);
                      context.push(ArtisanDetailsScreen(artisanId: id));
                    },
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final location = context.read<LocationProvider>();
          await location.fetchCurrentLocation();
          if (location.hasLocation) {
            _mapController.move(
              LatLng(location.latitude!, location.longitude!),
              13.0,
            );
            await _loadArtisans();
          }
        },
        child: const Icon(Icons.my_location),
      ),
    );
  }
}

class _ArtisanPreviewSheet extends StatelessWidget {
  const _ArtisanPreviewSheet({
    required this.artisan,
    required this.onClose,
    required this.onDetails,
  });

  final ArtisanModel artisan;
  final VoidCallback onClose;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ArtisanCard(artisan: artisan, onTap: onDetails),
          Container(
            color: Theme.of(context).cardColor,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Row(
              children: [
                TextButton(onPressed: onClose, child: const Text('Close')),
                const Spacer(),
                ElevatedButton(
                  onPressed: onDetails,
                  child: const Text('View Details'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
