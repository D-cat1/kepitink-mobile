import 'dart:convert';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/token_storage.dart';
import '../../../core/theme/app_colors.dart';

class ScanReceiptPage extends StatefulWidget {
  const ScanReceiptPage({super.key});

  @override
  State<ScanReceiptPage> createState() => _ScanReceiptPageState();
}

class _ScanReceiptPageState extends State<ScanReceiptPage>
    with SingleTickerProviderStateMixin {
  final _categoryRepository = CategoryRepository();
  final _apiClient = ApiClient();
  final _tokenStorage = TokenStorage();
  final _picker = ImagePicker();

  List<CategoryModel> _categories = [];
  List<Map<String, dynamic>> _scannedItems = [];
  bool _isScanning = false;
  bool _isSaving = false;
  int _savedCount = 0;

  CameraController? _cameraController;
  bool _isCameraReady = false;
  bool _isFlashOn = false;
  String? _capturedImagePath;

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _loadCategories();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      _cameraController = CameraController(
        cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await _cameraController!.initialize();
      if (mounted) setState(() => _isCameraReady = true);
    } catch (e) {
      // Camera not available, fallback to picker
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final categories = await _categoryRepository.getCategories();
    if (mounted) setState(() => _categories = categories);
  }

  Future<void> _capturePhoto() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    try {
      final image = await _cameraController!.takePicture();
      _scanImage(image.path);
    } catch (e) {
      _showError('Gagal mengambil foto');
    }
  }

  Future<void> _pickFromGallery() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (image != null) _scanImage(image.path);
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null) return;
    try {
      _isFlashOn = !_isFlashOn;
      await _cameraController!.setFlashMode(
        _isFlashOn ? FlashMode.torch : FlashMode.off,
      );
      setState(() {});
    } catch (_) {}
  }

  Future<void> _scanImage(String imagePath) async {
    setState(() {
      _isScanning = true;
      _capturedImagePath = imagePath;
    });

    try {
      final token = await _tokenStorage.getToken();
      final categoryNames = _categories.map((c) => c.nama).join(', ');

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://struk-scan.vercel.app/scan-setruk'),
      );
      request.headers.addAll({
        'Authorization': 'Bearer $token',
        'x-api-key': 'duar-awokwokwo',
      });
      request.fields['categories'] = categoryNames;
      request.files.add(await http.MultipartFile.fromPath(
        'receipt',
        imagePath,
        contentType: MediaType('image', 'jpeg'),
      ));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['success'] == true && json['data'] is List) {
          setState(() {
            _scannedItems = (json['data'] as List).map((e) {
              final map = Map<String, dynamic>.from(e);
              // Calculate unit price from total price / qty
              final qty = (map['qty'] as int?) ?? 1;
              final totalPrice = ((map['price'] as num?) ?? 0).toDouble();
              map['unit_price'] = qty > 0 ? totalPrice / qty : totalPrice;
              return map;
            }).toList();
          });
        } else {
          _showError('Gagal membaca struk');
        }
      } else {
        _showError('Server error: ${response.statusCode}');
      }
    } catch (e) {
      _showError('Gagal menghubungi server');
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  void _removeItem(int index) {
    setState(() => _scannedItems.removeAt(index));
  }

  void _decreaseQty(int index) {
    setState(() {
      final item = _scannedItems[index];
      final qty = (item['qty'] as int?) ?? 1;
      if (qty > 1) {
        final newQty = qty - 1;
        final unitPrice = (item['unit_price'] as double?) ?? 0;
        _scannedItems[index] = {...item, 'qty': newQty, 'price': unitPrice * newQty};
      } else {
        _scannedItems.removeAt(index);
      }
    });
  }

  void _increaseQty(int index) {
    setState(() {
      final item = _scannedItems[index];
      final qty = (item['qty'] as int?) ?? 1;
      final newQty = qty + 1;
      final unitPrice = (item['unit_price'] as double?) ?? 0;
      _scannedItems[index] = {...item, 'qty': newQty, 'price': unitPrice * newQty};
    });
  }

  Future<void> _saveAll() async {
    if (_scannedItems.isEmpty) return;
    setState(() {
      _isSaving = true;
      _savedCount = 0;
    });

    final today = DateTime.now();
    final dateFormatted =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    for (var i = 0; i < _scannedItems.length; i++) {
      final item = _scannedItems[i];
      final categoryName = item['category'] ?? '';
      final matchedCategory = _categories
          .where((c) => c.nama.toLowerCase() == categoryName.toLowerCase())
          .toList();
      final kategoriId =
          matchedCategory.isNotEmpty ? matchedCategory.first.id : null;

      final qty = (item['qty'] as int?) ?? 1;
      final price = ((item['price'] as num?) ?? 0).toDouble();
      // price from API is already total (price * qty)
      final total = price;

      await _apiClient.postAuthenticated('/pengeluaran', body: {
        'id_kategori': kategoriId ?? (_categories.isNotEmpty ? _categories.first.id : 1),
        'tanggal_pengeluaran': dateFormatted,
        'total': total,
        'description': 'Scan struk: ${item['item']} x$qty',
        'tujuan': item['item'] ?? 'Item struk',
        'metode_pembayaran': 'Cash',
        'status': 'paid',
      });

      if (mounted) setState(() => _savedCount = i + 1);
      // Small delay for animation effect
      await Future.delayed(const Duration(milliseconds: 200));
    }

    if (mounted) {
      setState(() => _isSaving = false);
      toastification.show(
        context: context,
        type: ToastificationType.success,
        style: ToastificationStyle.flat,
        title: const Text('Berhasil'),
        description: Text('${_scannedItems.length} item dari struk berhasil ditambahkan'),
        alignment: Alignment.topCenter,
        autoCloseDuration: const Duration(seconds: 3),
        borderRadius: BorderRadius.circular(12.0),
        closeButton: const ToastCloseButton(showType: CloseButtonShowType.none),
        dragToClose: true,
      );
      Navigator.of(context).pop(true);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    toastification.show(
      context: context,
      type: ToastificationType.error,
      style: ToastificationStyle.flat,
      title: const Text('Error'),
      description: Text(msg),
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 3),
      borderRadius: BorderRadius.circular(12.0),
      closeButton: const ToastCloseButton(showType: CloseButtonShowType.none),
      dragToClose: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainerLowest,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded, color: AppColors.onSurface),
        ),
        title: const Text('Pindai Struk',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
        centerTitle: true,
      ),
      body: _isScanning
          ? _buildScanningState()
          : _scannedItems.isEmpty
              ? _buildPickerState()
              : _buildResultState(),
    );
  }

  Widget _buildPickerState() {
    return Column(
      children: [
        // Camera preview
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: _isCameraReady && _cameraController != null
                  ? CameraPreview(_cameraController!)
                  : Container(
                      color: Colors.black,
                      child: const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
            ),
          ),
        ),
        // Bottom controls
        Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 32),
          color: AppColors.surfaceContainerLowest,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Gallery button
              GestureDetector(
                onTap: _pickFromGallery,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.photo_library_outlined, size: 22, color: AppColors.onSurfaceVariant),
                ),
              ),
              // Capture button
              GestureDetector(
                onTap: _capturePhoto,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.secondary, width: 4),
                  ),
                  child: Container(
                    margin: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
              ),
              // Flash button
              GestureDetector(
                onTap: _toggleFlash,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _isFlashOn
                        ? AppColors.secondary.withValues(alpha: 0.2)
                        : AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _isFlashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    size: 22,
                    color: _isFlashOn ? AppColors.secondary : AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScanningState() {
    return Column(
      children: [
        // Image preview with scan line
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Captured image
                  if (_capturedImagePath != null)
                    Image.file(
                      File(_capturedImagePath!),
                      fit: BoxFit.cover,
                    )
                  else
                    Container(color: Colors.black),
                  // Dark overlay
                  Container(color: Colors.black.withValues(alpha: 0.3)),
                  // Scan line animation
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      return Positioned(
                        left: 20,
                        right: 20,
                        top: _pulseController.value * (MediaQuery.of(context).size.height * 0.5),
                        child: Container(
                          height: 3,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                AppColors.secondary,
                                AppColors.secondary,
                                Colors.transparent,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.secondary.withValues(alpha: 0.5),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        // Bottom info
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text('Menganalisis struk...', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
              const SizedBox(height: 8),
              Text('Mohon tunggu sebentar', style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
              const SizedBox(height: 16),
              SizedBox(
                width: 120,
                child: LinearProgressIndicator(
                  backgroundColor: AppColors.surfaceContainerLow,
                  valueColor: AlwaysStoppedAnimation(AppColors.secondary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultState() {
    final totalAll = _scannedItems.fold<double>(0, (sum, item) {
      final price = ((item['price'] as num?) ?? 0).toDouble();
      return sum + price;
    });

    return Column(
      children: [
        // Summary
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${_scannedItems.length} item', style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
                Text('Total: Rp${_formatNumber(totalAll.toInt())}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
              ]),
              if (_isSaving)
                Text('${_savedCount}/${_scannedItems.length}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.secondary))
            ],
          ),
        ),
        // Items list
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _scannedItems.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = _scannedItems[index];
              final isSaved = _isSaving && index < _savedCount;
              return AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: isSaved ? 0.4 : 1.0,
                child: _buildItemCard(item, index, isSaved),
              );
            },
          ),
        ),
        // Save button
        Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveAll,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: _isSaving
                  ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary)),
                      const SizedBox(width: 10),
                      Text('Menyimpan $_savedCount/${_scannedItems.length}...'),
                    ])
                  : const Text('Simpan Semua', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildItemCard(Map<String, dynamic> item, int index, bool isSaved) {
    final name = item['item'] ?? '';
    final qty = (item['qty'] as int?) ?? 1;
    final price = ((item['price'] as num?) ?? 0).toDouble();
    final unitPrice = ((item['unit_price'] as num?) ?? price).toDouble();
    final category = item['category'] ?? '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isSaved ? AppColors.surfaceContainerLow : AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.onSurface.withValues(alpha: 0.04)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.onSurface), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              if (!_isSaving) ...[
                GestureDetector(
                  onTap: () => _removeItem(index),
                  child: Icon(Icons.close_rounded, size: 18, color: AppColors.error.withValues(alpha: 0.7)),
                ),
              ] else if (isSaved) ...[
                Icon(Icons.check_circle_rounded, size: 20, color: const Color(0xFF2E7D32)),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              // Category chip (tappable)
              GestureDetector(
                onTap: _isSaving ? null : () => _changeCategory(index),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(category, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
                      if (!_isSaving) ...[
                        const SizedBox(width: 3),
                        Icon(Icons.edit_outlined, size: 10, color: AppColors.onSurfaceVariant),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(qty > 1 ? 'Rp${_formatNumber(unitPrice.toInt())} x$qty = Rp${_formatNumber(price.toInt())}' : 'Rp${_formatNumber(price.toInt())}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.onSurfaceVariant)),
              const Spacer(),
              if (!_isSaving)
                // Qty controls
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => _decreaseQty(index),
                      child: Container(
                        width: 26, height: 26,
                        decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(6)),
                        child: const Icon(Icons.remove, size: 14, color: AppColors.onSurfaceVariant),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text('$qty', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
                    ),
                    GestureDetector(
                      onTap: () => _increaseQty(index),
                      child: Container(
                        width: 26, height: 26,
                        decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(6)),
                        child: const Icon(Icons.add, size: 14, color: AppColors.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _changeCategory(int index) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(width: 36, height: 4, decoration: BoxDecoration(
                color: AppColors.outlineVariant, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              Text('Pilih Kategori', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
              const SizedBox(height: 12),
              ...(_categories.map((cat) => ListTile(
                leading: cat.emoji != null && cat.emoji!.isNotEmpty
                    ? Text(cat.emoji!, style: const TextStyle(fontSize: 20))
                    : Icon(Icons.category_outlined, color: cat.color),
                title: Text(cat.nama),
                onTap: () {
                  setState(() {
                    _scannedItems[index] = {
                      ..._scannedItems[index],
                      'category': cat.nama,
                    };
                  });
                  Navigator.pop(ctx);
                },
              ))),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  String _formatNumber(int number) {
    final str = number.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return buffer.toString();
  }
}
