import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/accommodation_service.dart';

class OpenStreetMapWidget extends StatefulWidget {
  final int? accommodationId; // Nếu có ID, chỉ hiển thị 1 marker cụ thể
  final double height;
  final bool showControls;
  
  const OpenStreetMapWidget({
    super.key,
    this.accommodationId,
    this.height = 300,
    this.showControls = true,
  });

  @override
  State<OpenStreetMapWidget> createState() => _OpenStreetMapWidgetState();
}

class _OpenStreetMapWidgetState extends State<OpenStreetMapWidget> {
  final AccommodationService _service = AccommodationService();
  final MapController _mapController = MapController();
  
  List<Marker> _markers = [];
  LatLng _initialCenter = const LatLng(21.0278, 105.8342); // Hà Nội mặc định
  double _initialZoom = 12.0;
  
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMarkers();
  }

  Future<void> _loadMarkers() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (widget.accommodationId != null) {
        // Hiển thị 1 cơ sở cụ thể
        final accommodation = await _service.fetchAccommodationById(widget.accommodationId!);
        if (accommodation != null) {
          await _setSingleAccommodationMarker(accommodation);
        } else {
          setState(() {
            _error = 'Không tìm thấy thông tin cơ sở lưu trú';
            _loading = false;
          });
        }
      } else {
        // Hiển thị tất cả cơ sở
        final accommodations = await _service.fetchAccommodationsWithLocation();
        await _setMultipleAccommodationMarkers(accommodations);
      }
    } catch (e) {
      setState(() {
        _error = 'Lỗi tải bản đồ: $e';
        _loading = false;
      });
    }
  }

  Future<void> _setSingleAccommodationMarker(AccommodationWithLocation accommodation) async {
    final marker = Marker(
      point: LatLng(accommodation.viDo, accommodation.kinhDo),
      width: 40,
      height: 40,
      child: GestureDetector(
        onTap: () => _showMarkerInfo(accommodation.tenCoSo, accommodation.fullAddress),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.blue,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: const Icon(
            Icons.location_on,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );

    setState(() {
      _markers = [marker];
      _initialCenter = LatLng(accommodation.viDo, accommodation.kinhDo);
      _initialZoom = 15.0;
      _loading = false;
    });

    // Animate to location
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mapController.move(LatLng(accommodation.viDo, accommodation.kinhDo), 15.0);
    });
  }

  Future<void> _setMultipleAccommodationMarkers(List<AccommodationWithLocation> accommodations) async {
    if (accommodations.isEmpty) {
      setState(() {
        _error = 'Không có cơ sở lưu trú nào';
        _loading = false;
      });
      return;
    }

    final markers = <Marker>[];
    double minLat = accommodations.first.viDo;
    double maxLat = accommodations.first.viDo;
    double minLng = accommodations.first.kinhDo;
    double maxLng = accommodations.first.kinhDo;

    for (final accommodation in accommodations) {
      markers.add(Marker(
        point: LatLng(accommodation.viDo, accommodation.kinhDo),
        width: 35,
        height: 35,
        child: GestureDetector(
          onTap: () => _showMarkerInfo(accommodation.tenCoSo, accommodation.fullAddress),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(17.5),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Icon(
              Icons.hotel,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ));

      // Tính bounds
      minLat = minLat < accommodation.viDo ? minLat : accommodation.viDo;
      maxLat = maxLat > accommodation.viDo ? maxLat : accommodation.viDo;
      minLng = minLng < accommodation.kinhDo ? minLng : accommodation.kinhDo;
      maxLng = maxLng > accommodation.kinhDo ? maxLng : accommodation.kinhDo;
    }

    // Tính center và zoom level
    final centerLat = (minLat + maxLat) / 2;
    final centerLng = (minLng + maxLng) / 2;
    
    setState(() {
      _markers = markers;
      _initialCenter = LatLng(centerLat, centerLng);
      _initialZoom = 10.0;
      _loading = false;
    });

    // Fit bounds if multiple markers
    if (accommodations.length > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds(
              LatLng(minLat, minLng),
              LatLng(maxLat, maxLng),
            ),
            padding: const EdgeInsets.all(50),
          ),
        );
      });
    }
  }

  void _showMarkerInfo(String title, String address) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(address),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.3)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            if (_loading)
              Container(
                color: theme.colorScheme.surface,
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_error != null)
              Container(
                color: theme.colorScheme.surface,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 48,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: _loadMarkers,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              )
            else
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _initialCenter,
                  initialZoom: _initialZoom,
                  minZoom: 3.0,
                  maxZoom: 18.0,
                  interactionOptions: InteractionOptions(
                    flags: widget.showControls ? InteractiveFlag.all : InteractiveFlag.none,
                  ),
                ),
                children: [
                  // Tile layer - OpenStreetMap
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.whale_booking_app',
                    maxZoom: 19,
                  ),
                  // Markers layer
                  MarkerLayer(markers: _markers),
                ],
              ),
            
            // Zoom controls
            if (widget.showControls)
              Positioned(
                top: 10,
                right: 10,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FloatingActionButton.small(
                      heroTag: "zoom_in_${widget.accommodationId ?? 'all'}_${widget.hashCode}",
                      onPressed: () {
                        final zoom = _mapController.camera.zoom + 1;
                        _mapController.move(_mapController.camera.center, zoom);
                      },
                      child: const Icon(Icons.add),
                    ),
                    const SizedBox(width: 8),
                    FloatingActionButton.small(
                      heroTag: "zoom_out_${widget.accommodationId ?? 'all'}_${widget.hashCode}",
                      onPressed: () {
                        final zoom = _mapController.camera.zoom - 1;
                        _mapController.move(_mapController.camera.center, zoom);
                      },
                      child: const Icon(Icons.remove),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}