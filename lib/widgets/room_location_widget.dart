import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/room_service.dart';
import '../services/maps_service.dart';
import 'package:url_launcher/url_launcher.dart';

class RoomLocationWidget extends StatefulWidget {
  final int roomId;
  final double mapHeight;
  
  const RoomLocationWidget({
    super.key,
    required this.roomId,
    this.mapHeight = 200,
  });

  @override
  State<RoomLocationWidget> createState() => _RoomLocationWidgetState();
}

class _RoomLocationWidgetState extends State<RoomLocationWidget> {
  final RoomService _service = RoomService();
  final MapController _mapController = MapController();
  final MapsService _mapsService = MapsService();
  
  RoomDetailWithLocation? _room;
  bool _loading = true;
  RoomAddress? _resolvedAddress; // Address from reverse geocode API

  @override
  void initState() {
    super.initState();
    _loadRoomInfo();
  }

  void _recenterToHotel() {
    if (_room == null) return;
    _mapController.move(LatLng(_room!.viDo, _room!.kinhDo), 15.0);
  }

  Future<void> _loadRoomInfo() async {
    print('🏨 Loading room info for ID: ${widget.roomId}');
    setState(() {
      _loading = true;
    });

    try {
      final room = await _service.fetchRoomById(widget.roomId);
      setState(() {
        _room = room;
        _loading = false;
      });

      if (room != null) {
        // Kiểm tra các trường vị trí (chỉ log, không hiển thị UI)
        final missing = <String>[];
        if (room.diaChi.chiTiet.trim().isEmpty) missing.add('chiTiet');
        if (room.diaChi.pho.trim().isEmpty) missing.add('pho');
        if (room.diaChi.phuong.trim().isEmpty) missing.add('phuong');
        if (room.diaChi.nuoc.trim().isEmpty) missing.add('nuoc');
        if (room.kinhDo == 0 || room.viDo == 0) missing.add('kinhDo/viDo');
        if (missing.isNotEmpty) {
          // ignore: avoid_print
          print('⚠️ Thiếu thông tin vị trí: ${missing.join(', ')}');
        }
        print('✅ Successfully loaded: ${room.tenPhong}');
      }

      // Try to resolve address via backend reverse-geocode API
      if (room != null) {
        final addr = await _mapsService.reverseGeocode(lat: room.viDo, lng: room.kinhDo);
        if (addr != null) {
          setState(() {
            _resolvedAddress = addr;
          });
        }
      }
    } catch (e) {
      print('❌ Error in widget: $e');
      setState(() {
        _loading = false;
      });
    }
  }

  void _showLocationInfo() {
    if (_room == null) return;
    
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📍 Thông tin vị trí',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text('🏨 Phòng: ${_room!.tenPhong}'),
            const SizedBox(height: 8),
            Text('📍 Địa chỉ: ${_room!.fullAddress}'),
            const SizedBox(height: 8),
            Text('🌍 Tọa độ: ${_room!.viDo.toStringAsFixed(6)}, ${_room!.kinhDo.toStringAsFixed(6)}'),
            const SizedBox(height: 8),
            Text('👥 Số người: ${_room!.soNguoiToiDa} người'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_room == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Không có thông tin vị trí',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

  final room = _room!;
  final displayAddress = _formatAddress(_resolvedAddress ?? room.diaChi);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tên phòng + số người
        Row(
          children: [
            Icon(
              Icons.room,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${room.tenPhong} (${room.soNguoiToiDa} người)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        // Địa chỉ
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.location_on,
              size: 20,
              color: theme.colorScheme.secondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                displayAddress,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),

        // Mô tả phòng (ẩn theo yêu cầu)
        // Đã bỏ phần hiển thị mô tả để giao diện gọn hơn theo yêu cầu người dùng.

        // Ẩn cảnh báo thiếu thông tin vị trí theo yêu cầu

        const SizedBox(height: 12),

        // Bản đồ OpenStreetMap
        Container(
          height: widget.mapHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.outline.withOpacity(0.2),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: LatLng(room.viDo, room.kinhDo),
                    initialZoom: 15.0,
                    minZoom: 3.0,
                    maxZoom: 18.0,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all,
                    ),
                  ),
                  children: [
                    // Tile layer - OpenStreetMap (single host per OSM policy)
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.whale_booking_app',
                      maxZoom: 19,
                    ),
                    // Marker layer
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(room.viDo, room.kinhDo),
                          width: 40,
                          height: 40,
                          child: GestureDetector(
                            onTap: _showLocationInfo,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(
                                Icons.room,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Zoom controls
                Positioned(
                  top: 10,
                  right: 10,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FloatingActionButton.small(
                        heroTag: "room_zoom_in_${widget.roomId}",
                        onPressed: () {
                          final zoom = _mapController.camera.zoom + 1;
                          _mapController.move(_mapController.camera.center, zoom);
                        },
                        child: const Icon(Icons.add),
                      ),
                      const SizedBox(width: 8),
                      FloatingActionButton.small(
                        heroTag: "room_zoom_out_${widget.roomId}",
                        onPressed: () {
                          final zoom = _mapController.camera.zoom - 1;
                          _mapController.move(_mapController.camera.center, zoom);
                        },
                        child: const Icon(Icons.remove),
                      ),
                      const SizedBox(width: 8),
                      // Recenter to hotel location
                      FloatingActionButton.small(
                        heroTag: "room_recenter_${widget.roomId}",
                        onPressed: _recenterToHotel,
                        tooltip: 'Quay về địa chỉ khách sạn',
                        child: const Icon(Icons.my_location),
                      ),
                      const SizedBox(width: 8),
                      // Directions button - open Google Maps for navigation
                      FloatingActionButton.small(
                        heroTag: "room_directions_${widget.roomId}",
                        backgroundColor: theme.colorScheme.primary,
                        onPressed: () => _openDirections(_room!.viDo, _room!.kinhDo),
                        child: const Icon(Icons.directions, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openDirections(double lat, double lng) async {
    // Prefer native Google Maps navigation intent on Android if available
    final native = Uri.parse('google.navigation:q=$lat,$lng&mode=d');
    try {
      if (await canLaunchUrl(native)) {
        await launchUrl(native, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    // Fallback to universal web URL
    final web = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving');
    try {
      await launchUrl(web, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không mở được Google Maps.')),
        );
      }
    }
  }

  String _formatAddress(RoomAddress a) {
    final parts = <String>[];
    if (a.chiTiet.trim().isNotEmpty) parts.add(a.chiTiet.trim());
    if (a.pho.trim().isNotEmpty) parts.add(a.pho.trim());
    if (a.phuong.trim().isNotEmpty) parts.add(a.phuong.trim());
    if (a.nuoc.trim().isNotEmpty) parts.add(a.nuoc.trim());
    return parts.isEmpty ? 'Chưa có địa chỉ' : parts.join(', ');
  }
}