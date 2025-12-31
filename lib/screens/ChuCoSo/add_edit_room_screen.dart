import 'package:hotel_booking_app/config/api_config.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:hotel_booking_app/services/token_storage.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:hotel_booking_app/services/maps_service.dart';

class AddEditRoomScreen extends StatefulWidget {
  final int accommodationId;
  final Map<String, dynamic>? room;
  final bool isEdit;

  const AddEditRoomScreen({
    Key? key,
    required this.accommodationId,
    this.room,
    this.isEdit = false,
  }) : super(key: key);

  @override
  State<AddEditRoomScreen> createState() => _AddEditRoomScreenState();
}

class _AddEditRoomScreenState extends State<AddEditRoomScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _maxGuestsController = TextEditingController();
  final _sizeController = TextEditingController();
  final _descriptionController = TextEditingController();
  // Address controllers
  final _addrDetailController = TextEditingController(); // chiTiet
  final _addrStreetController = TextEditingController(); // pho
  final _addrWardController = TextEditingController(); // phuong
  final _addrCountryController = TextEditingController(); // nuoc
  // Map + location state
  final MapController _mapController = MapController();
  final MapsService _mapsService = MapsService();
  LatLng? _selectedLatLng; // viDo (lat), kinhDo (lng)
  
  String _selectedType = 'standard';
  String _selectedStatus = 'available';
  List<String> _selectedAmenities = [];
  bool _isLoading = false;
  final List<File> _selectedImages = [];
  final ImagePicker _imagePicker = ImagePicker();

  final List<String> _roomTypes = [
    'standard',
    'deluxe',
    'suite',
    'family',
    'single',
    'double'
  ];

  final Map<String, String> _typeLabels = {
    'standard': 'Tiêu chuẩn',
    'deluxe': 'Cao cấp',
    'suite': 'Suite',
    'family': 'Gia đình',
    'single': 'Đơn',
    'double': 'Đôi'
  };

  final List<String> _roomStatuses = [
    'available',
    'occupied',
    'maintenance'
  ];

  final Map<String, String> _statusLabels = {
    'available': 'Còn trống',
    'occupied': 'Đã đặt',
    'maintenance': 'Bảo trì'
  };

  final List<String> _allAmenities = [
    'WiFi',
    'Điều hòa',
    'TV',
    'Minibar',
    'Tủ lạnh',
    'Két sắt',
    'Bồn tắm',
    'Vòi sen',
    'Máy sấy tóc',
    'Bàn làm việc',
    'Ban công',
    'View biển',
    'View núi',
    'Dịch vụ phòng 24/7'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.isEdit && widget.room != null) {
      _populateFields();
    }
  }

  void _populateFields() {
    final room = widget.room!;
    _nameController.text = room['name'] ?? '';
    _priceController.text = room['price']?.toString() ?? '';
    _maxGuestsController.text = room['maxGuests']?.toString() ?? '';
    _sizeController.text = room['size']?.toString() ?? '';
    _descriptionController.text = room['description'] ?? '';
    _selectedType = room['type'] ?? 'standard';
    _selectedStatus = room['status'] ?? 'available';
    
    if (room['amenities'] != null) {
      _selectedAmenities = List<String>.from(room['amenities']);
    }

    // Populate address/location if provided
    final diaChi = room['diaChi'];
    if (diaChi is Map<String, dynamic>) {
      _addrDetailController.text = (diaChi['chiTiet'] ?? '').toString();
      _addrStreetController.text = (diaChi['pho'] ?? '').toString();
      _addrWardController.text = (diaChi['phuong'] ?? '').toString();
      _addrCountryController.text = (diaChi['nuoc'] ?? '').toString();
      final kinhDo = diaChi['kinhDo'];
      final viDo = diaChi['viDo'];
      if (kinhDo is num && viDo is num) {
        _selectedLatLng = LatLng(viDo.toDouble(), kinhDo.toDouble());
      }
    } else {
      final kinhDo = room['kinhDo'];
      final viDo = room['viDo'];
      if (kinhDo is num && viDo is num) {
        _selectedLatLng = LatLng(viDo.toDouble(), kinhDo.toDouble());
      }
    }
  }

  Future<void> _pickImages() async {
    try {
      final List<XFile> images = await _imagePicker.pickMultiImage(
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      
      if (images.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(
            images.map((image) => File(image.path)).toList(),
          );
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi chọn hình ảnh: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  Future<void> _saveRoom() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        throw Exception('Không tìm thấy token xác thực');
      }

      final request = http.MultipartRequest(
        widget.isEdit ? 'PUT' : 'POST',
        Uri.parse(widget.isEdit
            ? '${ApiConfig.apiBase}/rooms/${widget.room!['id']}'
            : '${ApiConfig.apiBase}/rooms'),
      );

      request.headers.addAll({
        'Authorization': 'Bearer $token',
      });

      // Add form fields
      request.fields['accommodationId'] = widget.accommodationId.toString();
      request.fields['name'] = _nameController.text.trim();
      request.fields['type'] = _selectedType;
      request.fields['price'] = _priceController.text.trim();
      request.fields['maxGuests'] = _maxGuestsController.text.trim();
      request.fields['size'] = _sizeController.text.trim();
      request.fields['description'] = _descriptionController.text.trim();
      request.fields['status'] = _selectedStatus;
      request.fields['amenities'] = jsonEncode(_selectedAmenities);

      // Address + location fields (optional)
      if (_selectedLatLng != null) {
        request.fields['viDo'] = _selectedLatLng!.latitude.toString();
        request.fields['kinhDo'] = _selectedLatLng!.longitude.toString();
      }
      request.fields['chiTiet'] = _addrDetailController.text.trim();
      request.fields['pho'] = _addrStreetController.text.trim();
      request.fields['phuong'] = _addrWardController.text.trim();
      request.fields['nuoc'] = _addrCountryController.text.trim();

      // Add images
      MediaType _inferImageMediaType(String path) {
        final ext = path.toLowerCase().split('.').last;
        switch (ext) {
          case 'jpg':
          case 'jpeg':
            return MediaType('image', 'jpeg');
          case 'png':
            return MediaType('image', 'png');
          case 'webp':
            return MediaType('image', 'webp');
          case 'gif':
            return MediaType('image', 'gif');
          case 'bmp':
            return MediaType('image', 'bmp');
          case 'heic':
            return MediaType('image', 'heic');
          case 'heif':
            return MediaType('image', 'heif');
          case 'tif':
          case 'tiff':
            return MediaType('image', 'tiff');
          default:
            return MediaType('image', 'jpeg');
        }
      }

      for (int i = 0; i < _selectedImages.length; i++) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'images',
            _selectedImages[i].path,
            contentType: _inferImageMediaType(_selectedImages[i].path),
          ),
        );
      }

      final response = await request.send();
      final responseData = await response.stream.bytesToString();
      final json = jsonDecode(responseData);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (json['success'] == true) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.isEdit
                  ? 'Cập nhật phòng thành công!'
                  : 'Thêm phòng mới thành công!'),
              backgroundColor: Colors.green,
            ),
          );
          return;
        }
      }

      throw Exception(json['message'] ?? 'Có lỗi xảy ra');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          widget.isEdit ? 'Chỉnh sửa phòng' : 'Thêm phòng mới',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary,
                theme.colorScheme.secondary,
                isDark ? const Color(0xFF7C3AED) : const Color(0xFFEC4899),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        foregroundColor: theme.colorScheme.onPrimary,
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            )
          else
            IconButton(
              onPressed: _saveRoom,
              icon: const Icon(Icons.save),
            ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFF0F172A), const Color(0xFF1E293B)]
                : [const Color(0xFFF1F5F9), const Color(0xFFFFFFFF)],
          ),
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Basic information
              _buildSectionCard(
                'Thông tin cơ bản',
                [
                  _buildTextField(
                    controller: _nameController,
                    label: 'Tên phòng',
                    icon: Icons.hotel,
                    validator: (value) {
                      if (value?.isEmpty ?? true) {
                        return 'Vui lòng nhập tên phòng';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  Row(
                    children: [
                      Expanded(child: _buildTypeDropdown()),
                      const SizedBox(width: 16),
                      Expanded(child: _buildStatusDropdown()),
                    ],
                  ),
                ],
                theme,
              ),
              const SizedBox(height: 24),

              // Room details
              _buildSectionCard(
                'Chi tiết phòng',
                [
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _priceController,
                          label: 'Giá phòng (VNĐ)',
                          icon: Icons.money,
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value?.isEmpty ?? true) {
                              return 'Vui lòng nhập giá phòng';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildTextField(
                          controller: _maxGuestsController,
                          label: 'Số khách tối đa',
                          icon: Icons.people,
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value?.isEmpty ?? true) {
                              return 'Vui lòng nhập số khách';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  _buildTextField(
                    controller: _sizeController,
                    label: 'Diện tích (m²)',
                    icon: Icons.square_foot,
                    keyboardType: TextInputType.number,
                  ),
                ],
                theme,
              ),
              const SizedBox(height: 24),

              // Address + Map picker
              _buildSectionCard(
                'Địa chỉ',
                [
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _addrDetailController,
                          label: 'Chi tiết (số nhà, tên cơ sở)',
                          icon: Icons.place,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildTextField(
                          controller: _addrStreetController,
                          label: 'Phố/Đường',
                          icon: Icons.alt_route,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _addrWardController,
                          label: 'Phường/Xã',
                          icon: Icons.maps_home_work,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildTextField(
                          controller: _addrCountryController,
                          label: 'Quốc gia',
                          icon: Icons.flag,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildMapPicker(theme),
                ],
                theme,
              ),
              const SizedBox(height: 24),

              // Amenities
              _buildSectionCard(
                'Tiện nghi',
                [_buildAmenitiesSelector()],
                theme,
              ),
              const SizedBox(height: 24),

              // Images
              _buildSectionCard(
                'Hình ảnh phòng',
                [_buildImagePicker()],
                theme,
              ),
              const SizedBox(height: 24),

              // Description
              _buildSectionCard(
                'Mô tả',
                [
                  _buildTextField(
                    controller: _descriptionController,
                    label: 'Mô tả phòng',
                    icon: Icons.description,
                    maxLines: 4,
                  ),
                ],
                theme,
              ),
              const SizedBox(height: 32),

              // Save button
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveRoom,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 2,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.isEdit ? 'Cập nhật' : 'Thêm mới',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard(String title, List<Widget> children, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildMapPicker(ThemeData theme) {
    final center = _selectedLatLng ?? const LatLng(16.0544, 108.2022); // Da Nang, VN default
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Ghim vị trí trên bản đồ:',
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _selectedLatLng == null ? null : _fillAddressFromPin,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Điền địa chỉ từ ghim'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    _mapController.move(center, 15.0);
                  },
                  icon: const Icon(Icons.my_location),
                  label: const Text('Quay về ghim'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.2)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 13.0,
                    minZoom: 3.0,
                    maxZoom: 18.0,
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
                    onTap: (tapPos, latLng) {
                      setState(() {
                        _selectedLatLng = latLng;
                      });
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                      subdomains: const ['a', 'b', 'c'],
                      userAgentPackageName: 'com.example.whale_booking_app',
                      maxZoom: 19,
                    ),
                    if (_selectedLatLng != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _selectedLatLng!,
                            width: 40,
                            height: 40,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(Icons.room, color: Colors.white, size: 24),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: Row(
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'room_add_zoom_in',
                        onPressed: () {
                          final zoom = _mapController.camera.zoom + 1;
                          _mapController.move(_mapController.camera.center, zoom);
                        },
                        child: const Icon(Icons.add),
                      ),
                      const SizedBox(width: 8),
                      FloatingActionButton.small(
                        heroTag: 'room_add_zoom_out',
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
        ),
        const SizedBox(height: 8),
        if (_selectedLatLng != null)
          Text(
            'Tọa độ: ${_selectedLatLng!.latitude.toStringAsFixed(6)}, ${_selectedLatLng!.longitude.toStringAsFixed(6)}',
            style: theme.textTheme.bodySmall,
          ),
      ],
    );
  }

  Future<void> _fillAddressFromPin() async {
    if (_selectedLatLng == null) return;
    try {
      final addr = await _mapsService.reverseGeocode(lat: _selectedLatLng!.latitude, lng: _selectedLatLng!.longitude);
      if (addr != null && mounted) {
        setState(() {
          _addrDetailController.text = addr.chiTiet;
          _addrStreetController.text = addr.pho;
          _addrWardController.text = addr.phuong;
          _addrCountryController.text = addr.nuoc;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã điền địa chỉ từ ghim.')),
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Không tìm thấy địa chỉ phù hợp.')),
          );
        }
      }
    } catch (_) {}
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
            width: 2,
          ),
        ),
      ),
    );
  }

  Widget _buildTypeDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedType,
      decoration: InputDecoration(
        labelText: 'Loại phòng',
        prefixIcon: const Icon(Icons.category),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      items: _roomTypes.map((type) {
        return DropdownMenuItem<String>(
          value: type,
          child: Text(_typeLabels[type] ?? type),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedType = value!;
        });
      },
    );
  }

  Widget _buildStatusDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedStatus,
      decoration: InputDecoration(
        labelText: 'Trạng thái',
        prefixIcon: const Icon(Icons.info),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      items: _roomStatuses.map((status) {
        return DropdownMenuItem<String>(
          value: status,
          child: Text(_statusLabels[status] ?? status),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedStatus = value!;
        });
      },
    );
  }

  Widget _buildAmenitiesSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Chọn tiện nghi phòng:',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _allAmenities.map((amenity) {
            final isSelected = _selectedAmenities.contains(amenity);
            return FilterChip(
              label: Text(amenity),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedAmenities.add(amenity);
                  } else {
                    _selectedAmenities.remove(amenity);
                  }
                });
              },
              selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
              checkmarkColor: Theme.of(context).colorScheme.primary,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Chọn hình ảnh phòng (tối đa 5 ảnh):',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: _selectedImages.length < 5 ? _pickImages : null,
              icon: const Icon(Icons.add_photo_alternate, size: 18),
              label: const Text('Thêm ảnh'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        
        if (_selectedImages.isNotEmpty) ...[
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _selectedImages.length,
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.only(right: 12),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          _selectedImages[index],
                          width: 120,
                          height: 120,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => _removeImage(index),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ] else ...[
          Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
                style: BorderStyle.solid,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate,
                  size: 32,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'Chưa có hình ảnh nào',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _maxGuestsController.dispose();
    _sizeController.dispose();
    _descriptionController.dispose();
    _addrDetailController.dispose();
    _addrStreetController.dispose();
    _addrWardController.dispose();
    _addrCountryController.dispose();
    super.dispose();
  }
}