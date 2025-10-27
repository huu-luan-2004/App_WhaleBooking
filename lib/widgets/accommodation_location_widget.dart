import 'package:flutter/material.dart';
import '../services/accommodation_service.dart';
import 'openstreet_map_widget.dart';

class AccommodationLocationWidget extends StatefulWidget {
  final int? accommodationId;
  final double mapHeight;
  
  const AccommodationLocationWidget({
    super.key,
    this.accommodationId,
    this.mapHeight = 200,
  });

  @override
  State<AccommodationLocationWidget> createState() => _AccommodationLocationWidgetState();
}

class _AccommodationLocationWidgetState extends State<AccommodationLocationWidget> {
  final AccommodationService _service = AccommodationService();
  AccommodationWithLocation? _accommodation;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAccommodationInfo();
  }

  Future<void> _loadAccommodationInfo() async {
    if (widget.accommodationId == null) {
      setState(() {
        _loading = false;
        _error = 'Không có thông tin cơ sở lưu trú';
      });
      return;
    }

    print('🏨 Loading accommodation info for ID: ${widget.accommodationId}');
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final accommodation = await _service.fetchAccommodationById(widget.accommodationId!);
      setState(() {
        _accommodation = accommodation;
        _loading = false;
        if (accommodation == null) {
          _error = 'Không tìm thấy thông tin cơ sở lưu trú ID: ${widget.accommodationId}';
        } else {
          print('✅ Successfully loaded: ${accommodation.tenCoSo}');
        }
      });
    } catch (e) {
      print('❌ Error in widget: $e');
      setState(() {
        _error = 'Lỗi tải thông tin: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(
              Icons.error_outline,
              color: theme.colorScheme.error,
              size: 48,
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    if (_accommodation == null) {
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Card chứa thông tin địa chỉ
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.outline.withOpacity(0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tên cơ sở
              Row(
                children: [
                  Icon(
                    Icons.business,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _accommodation!.tenCoSo,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Địa chỉ chi tiết
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _accommodation!.fullAddress,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              
              // Tọa độ (tùy chọn)
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.my_location,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Tọa độ: ${_accommodation!.viDo.toStringAsFixed(4)}, ${_accommodation!.kinhDo.toStringAsFixed(4)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Bản đồ OpenStreetMap
        OpenStreetMapWidget(
          accommodationId: widget.accommodationId,
          height: widget.mapHeight,
          showControls: true,
        ),
      ],
    );
  }
}