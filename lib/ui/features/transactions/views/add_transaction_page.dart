import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../core/theme/app_colors.dart';
import 'scan_receipt_page.dart';

class AddTransactionPage extends StatefulWidget {
  const AddTransactionPage({super.key});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  final _totalController = TextEditingController();
  final _tujuanController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _categoryRepository = CategoryRepository();

  bool _isExpense = true;
  DateTime _selectedDate = DateTime.now();
  int? _selectedKategoriId;
  String? _selectedKategoriNama;
  String? _selectedMetode;
  String? _selectedStatus;

  List<CategoryModel> _fetchedKategori = [];
  bool _isLoadingKategori = true;

  // Pemasukan: tanggal, total, kategori, metode, status, deskripsi
  static const _kategoriPemasukan = {
    'gaji': '💰',
    'bonus': '🎁',
    'penjualan': '🛒',
    'investasi': '📈',
    'lain-lain': '📦',
  };

  final _metodePembayaran = ['Qris', 'Bank', 'Dana', 'Gopay', 'Cash'];

  List<String> get _statusList =>
      _isExpense ? ['Draft', 'Approved', 'Paid'] : ['Pending', 'Lunas'];

  @override
  void initState() {
    super.initState();
    _loadKategori();
  }

  Future<void> _loadKategori() async {
    final categories = await _categoryRepository.getCategories();
    if (mounted) {
      setState(() {
        _fetchedKategori = categories;
        _isLoadingKategori = false;
      });
    }
  }

  @override
  void dispose() {
    _totalController.dispose();
    _tujuanController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  final _apiClient = ApiClient();
  bool _isSaving = false;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _onSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_isSaving) return;

    setState(() => _isSaving = true);

    if (_isExpense) {
      // POST /api/pengeluaran
      final totalStr =
          _totalController.text.replaceAll('.', '').replaceAll(',', '');
      final total = double.tryParse(totalStr) ?? 0;
      final dateFormatted =
          '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

      final response = await _apiClient.postAuthenticated(
        '/pengeluaran',
        body: {
          'id_kategori': _selectedKategoriId,
          'tanggal_pengeluaran': dateFormatted,
          'total': total,
          'description': _deskripsiController.text.isEmpty
              ? null
              : _deskripsiController.text,
          'tujuan': _tujuanController.text,
          'metode_pembayaran': _selectedMetode,
          'status': _selectedStatus?.toLowerCase(),
        },
      );

      if (mounted) {
        setState(() => _isSaving = false);
        if (response.statusCode == 200 || response.statusCode == 201) {
          toastification.show(
            context: context,
            type: ToastificationType.success,
            style: ToastificationStyle.flat,
            title: const Text('Berhasil'),
            description: const Text('Pengeluaran berhasil disimpan'),
            alignment: Alignment.topCenter,
            autoCloseDuration: const Duration(seconds: 3),
            borderRadius: BorderRadius.circular(12.0),
            closeButton:
                const ToastCloseButton(showType: CloseButtonShowType.none),
            dragToClose: true,
          );
          Navigator.of(context).pop(true);
        } else {
          toastification.show(
            context: context,
            type: ToastificationType.error,
            style: ToastificationStyle.flat,
            title: const Text('Gagal'),
            description: const Text('Gagal menyimpan pengeluaran'),
            alignment: Alignment.topCenter,
            autoCloseDuration: const Duration(seconds: 3),
            borderRadius: BorderRadius.circular(12.0),
            closeButton:
                const ToastCloseButton(showType: CloseButtonShowType.none),
            dragToClose: true,
          );
        }
      }
    } else {
     
      final totalStr =
          _totalController.text.replaceAll('.', '').replaceAll(',', '');
      final total = double.tryParse(totalStr) ?? 0;
      final dateFormatted =
          '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

      final response = await _apiClient.postAuthenticated(
        '/pemasukan',
        body: {
          'tanggal': dateFormatted,
          'jenis': _selectedKategoriNama?.toLowerCase(),
          'total': total,
          'metode_pembayaran': _selectedMetode,
          'status': _selectedStatus?.toLowerCase(),
          'deskripsi': _deskripsiController.text,
        },
      );

      if (mounted) {
        setState(() => _isSaving = false);
        if (response.statusCode == 200 || response.statusCode == 201) {
          toastification.show(
            context: context,
            type: ToastificationType.success,
            style: ToastificationStyle.flat,
            title: const Text('Berhasil'),
            description: const Text('Pemasukan berhasil disimpan'),
            alignment: Alignment.topCenter,
            autoCloseDuration: const Duration(seconds: 3),
            borderRadius: BorderRadius.circular(12.0),
            closeButton:
                const ToastCloseButton(showType: CloseButtonShowType.none),
            dragToClose: true,
          );
          Navigator.of(context).pop(true);
        } else {
          toastification.show(
            context: context,
            type: ToastificationType.error,
            style: ToastificationStyle.flat,
            title: const Text('Gagal'),
            description: const Text('Gagal menyimpan pemasukan'),
            alignment: Alignment.topCenter,
            autoCloseDuration: const Duration(seconds: 3),
            borderRadius: BorderRadius.circular(12.0),
            closeButton:
                const ToastCloseButton(showType: CloseButtonShowType.none),
            dragToClose: true,
          );
        }
      }
    }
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
        title: Text(
          _isExpense ? 'Pengeluaran Baru' : 'Pemasukan Baru',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type toggle
              _buildTypeToggle(),
              const SizedBox(height: 28),
              // Amount
              _buildAmountField(),
              const SizedBox(height: 24),
              // Tujuan (only for pengeluaran)
              if (_isExpense) ...[
                _buildTextField(
                  label: 'Tujuan',
                  controller: _tujuanController,
                  hint: 'Masukan tujuan',
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Tujuan wajib diisi' : null,
                ),
                const SizedBox(height: 20),
              ],
              // Date
              _buildDatePicker(),
              const SizedBox(height: 20),
              // Category
              if (_isExpense)
                _buildKategoriFromApi()
              else
                _buildPemasukanKategori(),
              const SizedBox(height: 20),
              // Payment method
              _buildDropdown(
                label: 'Metode Pembayaran',
                value: _selectedMetode,
                items: _metodePembayaran,
                hint: 'Pilih Pembayaran',
                onChanged: (v) => setState(() => _selectedMetode = v),
                validator: (v) =>
                    v == null ? 'Metode pembayaran wajib dipilih' : null,
              ),
              const SizedBox(height: 20),
              // Status
              _buildDropdown(
                label: 'Status',
                value: _selectedStatus,
                items: _statusList,
                hint: 'Pilih Status',
                onChanged: (v) => setState(() => _selectedStatus = v),
                validator: (v) => v == null ? 'Status wajib dipilih' : null,
              ),
              const SizedBox(height: 20),
              // Description
              _buildTextField(
                label: 'Deskripsi',
                controller: _deskripsiController,
                hint: _isExpense
                    ? 'Deskripsi pengeluaran'
                    : 'Deskripsi pemasukan',
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              // Buttons
              _buildButtons(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeToggle() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        children: [
          _buildToggleItem('Pengeluaran', _isExpense, () {
            setState(() {
              _isExpense = true;
              _selectedKategoriId = null;
              _selectedKategoriNama = null;
              _selectedStatus = null;
            });
          }),
          _buildToggleItem('Pemasukan', !_isExpense, () {
            setState(() {
              _isExpense = false;
              _selectedKategoriId = null;
              _selectedKategoriNama = null;
              _selectedStatus = null;
            });
          }),
        ],
      ),
    );
  }

  Widget _buildToggleItem(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color:
                active ? AppColors.surfaceContainerLowest : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color:
                    active ? AppColors.onSurface : AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAmountField() {
    final formatter = CurrencyTextInputFormatter.currency(
      locale: 'id',
      decimalDigits: 0,
      symbol: '',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Total'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _totalController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            formatter,
          ],
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
          decoration: InputDecoration(
            prefixText: 'Rp ',
            prefixStyle: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            hintText: '0',
            hintStyle: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.outlineVariant,
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          validator: (v) {
            if (v == null || v.isEmpty) return 'Total wajib diisi';
            final cleaned = v.replaceAll('.', '').replaceAll(',', '');
            if (double.tryParse(cleaned) == null) {
              return 'Total tidak valid';
            }
            return null;
          },
        ),
        Divider(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ],
    );
  }

  Widget _buildDatePicker() {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final dateStr =
        '${_selectedDate.day} ${months[_selectedDate.month - 1]} ${_selectedDate.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Tanggal'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickDate,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today_outlined,
                    size: 18, color: AppColors.onSurfaceVariant),
                const SizedBox(width: 10),
                Text(dateStr,
                    style: const TextStyle(
                        fontSize: 15, color: AppColors.onSurface)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required String hint,
    required ValueChanged<String?> onChanged,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          hint: Text(hint,
              style: TextStyle(fontSize: 15, color: AppColors.outlineVariant)),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
          validator: validator,
          style: const TextStyle(fontSize: 15, color: AppColors.onSurface),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surfaceContainerLow,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
          dropdownColor: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          icon: Icon(Icons.expand_more_rounded,
              color: AppColors.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(fontSize: 15, color: AppColors.onSurface),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle:
                TextStyle(fontSize: 15, color: AppColors.outlineVariant),
            filled: true,
            fillColor: AppColors.surfaceContainerLow,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildButtons() {
    return Row(
      children: [
        // Pindai Struk (only for pengeluaran)
        if (_isExpense)
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                final result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const ScanReceiptPage()),
                );
                if (result == true && mounted) {
                  Navigator.of(context).pop(true);
                }
              },
              icon: const Icon(Icons.document_scanner_outlined, size: 18),
              label: const Text('Pindai Struk'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.onSurface,
                side: BorderSide(
                    color: AppColors.onSurface.withValues(alpha: 0.15)),
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        if (_isExpense) const SizedBox(width: 12),
        // Simpan
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _isSaving ? null : _onSave,
            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.onPrimary),
                  )
                : const Icon(Icons.check_rounded, size: 18),
            label: Text(_isSaving ? 'Menyimpan...' : 'Simpan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 20),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPemasukanKategori() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Kategori'),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedKategoriNama,
          hint: Text('Pilih Kategori',
              style: TextStyle(fontSize: 15, color: AppColors.outlineVariant)),
          items: _kategoriPemasukan.entries
              .map((e) => DropdownMenuItem<String>(
                    value: e.key,
                    child: Row(
                      children: [
                        Text(e.value, style: const TextStyle(fontSize: 16)),
                        const SizedBox(width: 8),
                        Text('${e.key[0].toUpperCase()}${e.key.substring(1)}'),
                      ],
                    ),
                  ))
              .toList(),
          onChanged: (v) => setState(() => _selectedKategoriNama = v),
          validator: (v) => v == null ? 'Kategori wajib dipilih' : null,
          style: const TextStyle(fontSize: 15, color: AppColors.onSurface),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surfaceContainerLow,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
          dropdownColor: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          icon:
              Icon(Icons.expand_more_rounded, color: AppColors.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildKategoriFromApi() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Kategori'),
        const SizedBox(height: 8),
        _isLoadingKategori
            ? Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : DropdownButtonFormField<int>(
                initialValue: _selectedKategoriId,
                hint: Text('Pilih Kategori',
                    style: TextStyle(
                        fontSize: 15, color: AppColors.outlineVariant)),
                items: _fetchedKategori
                    .map((cat) => DropdownMenuItem<int>(
                          value: cat.id,
                          child: Row(
                            children: [
                              if (cat.emoji != null && cat.emoji!.isNotEmpty) ...[
                                Text(cat.emoji!,
                                    style: const TextStyle(fontSize: 16)),
                                const SizedBox(width: 8),
                              ],
                              Text(cat.nama),
                            ],
                          ),
                        ))
                    .toList(),
                onChanged: (v) {
                  setState(() {
                    _selectedKategoriId = v;
                    _selectedKategoriNama =
                        _fetchedKategori.where((c) => c.id == v).firstOrNull?.nama;
                  });
                },
                validator: (v) => v == null ? 'Kategori wajib dipilih' : null,
                style: const TextStyle(
                    fontSize: 15, color: AppColors.onSurface),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surfaceContainerLow,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
                dropdownColor: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(12),
                icon: Icon(Icons.expand_more_rounded,
                    color: AppColors.onSurfaceVariant),
              ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.onSurfaceVariant,
      ),
    );
  }
}
