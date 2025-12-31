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

class AddEditAccommodationScreen extends StatefulWidget {
  final Map<String, dynamic>? accommodation;
  final bool isEdit;

  const AddEditAccommodationScreen({
    Key? key,
    this.accommodation,
    this.isEdit = false,
  }) : super(key: key);

  @override
  State<AddEditAccommodationScreen> createState() => _AddEditAccommodationScreenState();
}

class _AddEditAccommodationScreenState extends State<AddEditAccommodationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceFromController = TextEditingController();
  final _priceToController = TextEditingController();
  // Address breakdown controllers
  final _addrDetailController = TextEditingController(); // chiTiet
  final _addrStreetController = TextEditingController(); // pho
  final _addrWardController = TextEditingController(); // phuong
  final _addrCountryController = TextEditingController(); // nuoc
  // Map state
  final MapController _mapController = MapController();
  final MapsService _mapsService = MapsService();
  LatLng? _selectedLatLng; // viDo (lat), kinhDo (lng)
  
  String _selectedType = 'hotel';
  bool _isLoading = false;
  File? _selectedImage;
  final ImagePicker _imagePicker = ImagePicker();

  final List<String> _accommodationTypes = [
    'hotel',
    'resort',
    'homestay',
    'apartment',
    'villa',
    'motel',
    'hostel'
  ];

  final Map<String, String> _typeLabels = {
    'hotel': 'Khách sạn',
    'resort': 'Resort',
    'homestay': 'Homestay',
    'apartment': 'Căn hộ',
    'villa': 'Villa',
    'motel': 'Motel',
    'hostel': 'Hostel'
  };

  @override
  void initState() {
    super.initState();
    if (widget.isEdit && widget.accommodation != null) {
      _populateFields();
    }
  }

  void _populateFields() {
    final accommodation = widget.accommodation!;
    _nameController.text = accommodation['name'] ?? '';
    _addressController.text = accommodation['address'] ?? '';
    _phoneController.text = accommodation['phone'] ?? '';
    _emailController.text = accommodation['email'] ?? '';
    _descriptionController.text = accommodation['description'] ?? '';
    _priceFromController.text = accommodation['priceFrom']?.toString() ?? '';
    _priceToController.text = accommodation['priceTo']?.toString() ?? '';
    _selectedType = accommodation['type'] ?? 'hotel';

    // Populate address/location if provided
    final diaChi = accommodation['diaChi'];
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
      final kinhDo = accommodation['kinhDo'];
      final viDo = accommodation['viDo'];
      if (kinhDo is num && viDo is num) {
        _selectedLatLng = LatLng(viDo.toDouble(), kinhDo.toDouble());
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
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

  Future<void> _saveAccommodation() async {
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
            ? '${ApiConfig.apiBase}/cosoluutru/${widget.accommodation!['id']}'
            : '${ApiConfig.apiBase}/cosoluutru'),
      );

      // Let MultipartRequest set its own multipart Content-Type with boundary
      request.headers.addAll({
        'Authorization': 'Bearer $token',
      });

      // Add form fields (support both EN + VI keys to match backend)
      request.fields['name'] = _nameController.text.trim();
      request.fields['tenCoSo'] = _nameController.text.trim();
      request.fields['address'] = _addressController.text.trim();
      request.fields['phone'] = _phoneController.text.trim();
      request.fields['email'] = _emailController.text.trim();
      request.fields['description'] = _descriptionController.text.trim();
      request.fields['type'] = _selectedType;
      request.fields['loaiCoSo'] = _selectedType;
      
      if (_priceFromController.text.isNotEmpty) {
        request.fields['priceFrom'] = _priceFromController.text.trim();
      }
      if (_priceToController.text.isNotEmpty) {
        request.fields['priceTo'] = _priceToController.text.trim();
      }

      // Address + location fields (optional)
      if (_selectedLatLng != null) {
        request.fields['viDo'] = _selectedLatLng!.latitude.toString();
        request.fields['kinhDo'] = _selectedLatLng!.longitude.toString();
      }
      request.fields['chiTiet'] = _addrDetailController.text.trim();
      request.fields['pho'] = _addrStreetController.text.trim();
      request.fields['phuong'] = _addrWardController.text.trim();
      request.fields['nuoc'] = _addrCountryController.text.trim();

      // Add image if selected
      if (_selectedImage != null) {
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

        request.files.add(
          await http.MultipartFile.fromPath(
            'image',
            _selectedImage!.path,
            contentType: _inferImageMediaType(_selectedImage!.path),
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
                  ? 'Cập nhật cơ sở thành công!'
                  : 'Thêm cơ sở mới thành công!'),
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
          widget.isEdit ? 'Chỉnh sửa cơ sở' : 'Thêm cơ sở mới',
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
              onPressed: _saveAccommodation,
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
              // Image picker
              _buildImagePicker(theme),
              const SizedBox(height: 24),
              
              // Basic information
              _buildSectionCard(
                'Thông tin cơ bản',
                [
                  _buildTextField(
                    controller: _nameController,
                    label: 'Tên cơ sở',
                    icon: Icons.business,
                    validator: (value) {
                      if (value?.isEmpty ?? true) {
                        return 'Vui lòng nhập tên cơ sở';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  _buildDropdown(),
                  const SizedBox(height: 16),
                  
                  _buildTextField(
                    controller: _addressController,
                    label: 'Địa chỉ',
                    icon: Icons.location_on,
                    maxLines: 2,
                    validator: (value) {
                      if (value?.isEmpty ?? true) {
                        return 'Vui lòng nhập địa chỉ';
                      }
                      return null;
                    },
                  ),
                ],
                theme,
              ),
              const SizedBox(height: 24),

              // Address details + Map picker
              _buildSectionCard(
                'Địa chỉ chi tiết',
                [
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _addrDetailController,
                          label: 'Chi tiết (tên cơ sở, số nhà)',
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

              // Contact information
              _buildSectionCard(
                'Thông tin liên hệ',
                [
                  _buildTextField(
                    controller: _phoneController,
                    label: 'Số điện thoại',
                    icon: Icons.phone,
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value?.isEmpty ?? true) {
                        return 'Vui lòng nhập số điện thoại';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  _buildTextField(
                    controller: _emailController,
                    label: 'Email',
                    icon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value?.isEmpty ?? true) {
                        return 'Vui lòng nhập email';
                      }
                      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value!)) {
                        return 'Email không hợp lệ';
                      }
                      return null;
                    },
                  ),
                ],
                theme,
              ),
              const SizedBox(height: 24),

              // Price range
              _buildSectionCard(
                'Khoảng giá',
                [
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _priceFromController,
                          label: 'Giá từ (VNĐ)',
                          icon: Icons.money,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildTextField(
                          controller: _priceToController,
                          label: 'Giá đến (VNĐ)',
                          icon: Icons.money,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                ],
                theme,
              ),
              const SizedBox(height: 24),

              // Description
              _buildSectionCard(
                'Mô tả',
                [
                  _buildTextField(
                    controller: _descriptionController,
                    label: 'Mô tả cơ sở',
                    icon: Icons.description,
                    maxLines: 4,
                    validator: (value) {
                      if (value?.isEmpty ?? true) {
                        return 'Vui lòng nhập mô tả';
                      }
                      return null;
                    },
                  ),
                ],
                theme,
              ),
              const SizedBox(height: 32),

              // Save button
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveAccommodation,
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

  Widget _buildImagePicker(ThemeData theme) {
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
            'Hình ảnh cơ sở',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3),
                  style: BorderStyle.solid,
                ),
              ),
              child: _selectedImage != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        _selectedImage!,
                        fit: BoxFit.cover,
                      ),
                    )
                  : widget.isEdit && widget.accommodation?['image'] != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            widget.accommodation!['image'],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _buildImagePlaceholder(theme);
                            },
                          ),
                        )
                      : _buildImagePlaceholder(theme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePlaceholder(ThemeData theme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate,
          size: 48,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
        ),
        const SizedBox(height: 8),
        Text(
          'Chọn hình ảnh',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildMapPicker(ThemeData theme) {
    final center = _selectedLatLng ?? const LatLng(16.0544, 108.2022); // Da Nang, VN default
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header and actions stacked to avoid overflow on small screens
        Text(
          'Ghim vị trí trên bản đồ:',
          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _selectedLatLng == null ? null : _fillAddressFromPin,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Điền địa chỉ từ ghim'),
              style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
            ),
            OutlinedButton.icon(
              onPressed: () {
                _mapController.move(center, 15.0);
              },
              icon: const Icon(Icons.my_location),
              label: const Text('Quay về ghim'),
              style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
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
                        heroTag: 'acc_add_zoom_in',
                        onPressed: () {
                          final zoom = _mapController.camera.zoom + 1;
                          _mapController.move(_mapController.camera.center, zoom);
                        },
                        child: const Icon(Icons.add),
                      ),
                      const SizedBox(width: 8),
                      FloatingActionButton.small(
                        heroTag: 'acc_add_zoom_out',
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
          // Also fill the combined address field
          final parts = <String>[];
          if (addr.chiTiet.isNotEmpty) parts.add(addr.chiTiet);
          if (addr.pho.isNotEmpty) parts.add(addr.pho);
          if (addr.phuong.isNotEmpty) parts.add(addr.phuong);
          if (addr.nuoc.isNotEmpty) parts.add(addr.nuoc);
          _addressController.text = parts.join(', ');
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

  Widget _buildDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedType,
      decoration: InputDecoration(
        labelText: 'Loại cơ sở',
        prefixIcon: const Icon(Icons.category),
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
      items: _accommodationTypes.map((type) {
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
      validator: (value) {
        if (value?.isEmpty ?? true) {
          return 'Vui lòng chọn loại cơ sở';
        }
        return null;
      },
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _descriptionController.dispose();
    _priceFromController.dispose();
    _priceToController.dispose();
    _addrDetailController.dispose();
    _addrStreetController.dispose();
    _addrWardController.dispose();
    _addrCountryController.dispose();
    super.dispose();
  }
}