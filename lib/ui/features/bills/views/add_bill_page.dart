import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../core/theme/app_colors.dart';

class AddBillSheet extends StatefulWidget {
  final DateTime selectedDate;
  final VoidCallback? onSuccess;

  const AddBillSheet({
    super.key,
    required this.selectedDate,
    this.onSuccess,
  });

  @override
  State<AddBillSheet> createState() => _AddBillSheetState();
}

class _AddBillSheetState extends State<AddBillSheet> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _nominalController = TextEditingController();
  final _catatanController = TextEditingController();
  final _categoryRepository = CategoryRepository();
  final _apiClient = ApiClient();

  List<CategoryModel> _categories = [];
  bool _isLoadingCategories = true;
  bool _isSaving = false;

  int? _selectedKategoriId;
  String? _selectedMetode;
  String? _selectedStatus;
  String? _selectedPengulangan;
  late DateTime _selectedDate;

  final _metodePembayaran = ['Qris', 'Bank', 'Dana', 'Gopay', 'Cash'];
  final _statusList = ['belum_dibayar', 'lunas'];
  final _pengulanganList = ['sekali_bayar', 'bulanan', 'tahunan'];

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.selectedDate;
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final categories = await _categoryRepository.getTagihanCategories();
    if (mounted) {
      setState(() {
        _categories = categories;
        _isLoadingCategories = false;
      });
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nominalController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
   
    // Ensure initialDate is not before firstDate
    final firstDate = DateTime(2020);
    final initialDate = _selectedDate.isBefore(firstDate) ? firstDate : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(2050),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _onSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_isSaving) return;

    setState(() => _isSaving = true);

    final nominalStr =
        _nominalController.text.replaceAll('.', '').replaceAll(',', '');
    final nominal = double.tryParse(nominalStr) ?? 0;
    final dateFormatted =
        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

    final response = await _apiClient.postAuthenticated(
      '/tagihan',
      body: {
        'id_kategori': _selectedKategoriId,
        'nama': _namaController.text,
        'nominal': nominal,
        'jatuh_tempo': dateFormatted,
        'status': _selectedStatus,
        'metode_pembayaran': _selectedMetode,
        'pengulangan': _selectedPengulangan,
        'catatan': _catatanController.text,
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
          description: const Text('Tagihan berhasil disimpan'),
          alignment: Alignment.topCenter,
          autoCloseDuration: const Duration(seconds: 3),
          borderRadius: BorderRadius.circular(12.0),
          closeButton:
              const ToastCloseButton(showType: CloseButtonShowType.none),
          dragToClose: true,
        );
        Navigator.pop(context);
        widget.onSuccess?.call();
      } else {
        toastification.show(
          context: context,
          type: ToastificationType.error,
          style: ToastificationStyle.flat,
          title: const Text('Gagal'),
          description: const Text('Gagal menyimpan tagihan'),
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

  @override
  Widget build(BuildContext context) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final dateStr =
        '${_selectedDate.day} ${months[_selectedDate.month - 1]} ${_selectedDate.year}';

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Tambah Tagihan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                dateStr,
                style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              // Kategori
              _buildKategoriDropdown(),
              const SizedBox(height: 14),
              // Nama
              TextFormField(
                controller: _namaController,
                style: const TextStyle(fontSize: 15, color: AppColors.onSurface),
                decoration: _inputDecoration(hint: 'Nama tagihan'),
                validator: (v) =>
                    (v == null || v.length < 3) ? 'Nama minimal 3 karakter' : null,
              ),
              const SizedBox(height: 14),
              // Nominal
              TextFormField(
                controller: _nominalController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  CurrencyTextInputFormatter.currency(
                    locale: 'id',
                    decimalDigits: 0,
                    symbol: '',
                  ),
                ],
                style: const TextStyle(fontSize: 15, color: AppColors.onSurface),
                decoration: _inputDecoration(hint: 'Nominal tagihan', prefix: 'Rp '),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Nominal wajib diisi' : null,
              ),
              const SizedBox(height: 14),
              // Metode Pembayaran
              _buildDropdown(
                value: _selectedMetode,
                items: _metodePembayaran,
                hint: 'Pilih Pembayaran',
                onChanged: (v) => setState(() => _selectedMetode = v),
                validator: (v) => v == null ? 'Metode wajib dipilih' : null,
              ),
              const SizedBox(height: 14),
              // Status + Pengulangan + Jatuh Tempo row
              Row(
                children: [
                  Expanded(
                    child: _buildDropdown(
                      value: _selectedStatus,
                      items: _statusList,
                      hint: 'Status',
                      onChanged: (v) => setState(() => _selectedStatus = v),
                      validator: (v) => v == null ? 'Wajib' : null,
                      labelBuilder: (v) => v == 'belum_dibayar' ? 'Belum' : 'Lunas',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildDropdown(
                      value: _selectedPengulangan,
                      items: _pengulanganList,
                      hint: 'Ulang',
                      onChanged: (v) => setState(() => _selectedPengulangan = v),
                      validator: (v) => v == null ? 'Wajib' : null,
                      labelBuilder: (v) {
                        switch (v) {
                          case 'sekali_bayar':
                            return 'Sekali';
                          case 'bulanan':
                            return 'Bulanan';
                          case 'tahunan':
                            return 'Tahunan';
                          default:
                            return v;
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Jatuh Tempo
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
                      Text(
                        'Jatuh tempo: $dateStr',
                        style: const TextStyle(
                            fontSize: 15, color: AppColors.onSurface),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Catatan
              TextFormField(
                controller: _catatanController,
                maxLines: 3,
                style: const TextStyle(fontSize: 15, color: AppColors.onSurface),
                decoration: _inputDecoration(hint: 'Catatan tagihan'),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Catatan wajib diisi' : null,
              ),
              const SizedBox(height: 20),
              // Save
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _onSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    disabledBackgroundColor:
                        AppColors.primary.withValues(alpha: 0.5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.onPrimary),
                        )
                      : const Text(
                          'Simpan Tagihan',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKategoriDropdown() {
    if (_isLoadingCategories) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        alignment: Alignment.center,
        child: const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return DropdownButtonFormField<int>(
      initialValue: _selectedKategoriId,
      hint: Text('Pilih Kategori',
          style: TextStyle(fontSize: 15, color: AppColors.outlineVariant)),
      items: _categories
          .map((cat) => DropdownMenuItem<int>(
                value: cat.id,
                child: Row(
                  children: [
                    if (cat.emoji != null && cat.emoji!.isNotEmpty) ...[
                      Text(cat.emoji!, style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 8),
                    ],
                    Text(cat.nama),
                  ],
                ),
              ))
          .toList(),
      onChanged: (v) => setState(() => _selectedKategoriId = v),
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
      icon: Icon(Icons.expand_more_rounded, color: AppColors.onSurfaceVariant),
    );
  }

  Widget _buildDropdown({
    required String? value,
    required List<String> items,
    required String hint,
    required ValueChanged<String?> onChanged,
    String? Function(String?)? validator,
    String Function(String)? labelBuilder,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      hint: Text(hint,
          style: TextStyle(fontSize: 14, color: AppColors.outlineVariant)),
      items: items
          .map((e) => DropdownMenuItem(
                value: e,
                child: Text(labelBuilder?.call(e) ?? e,
                    style: const TextStyle(fontSize: 14)),
              ))
          .toList(),
      onChanged: onChanged,
      validator: validator,
      style: const TextStyle(fontSize: 14, color: AppColors.onSurface),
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
          size: 20, color: AppColors.onSurfaceVariant),
    );
  }

  InputDecoration _inputDecoration({required String hint, String? prefix}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefix,
      prefixStyle: TextStyle(
          fontSize: 15, color: AppColors.onSurfaceVariant.withValues(alpha: 0.6)),
      hintStyle: TextStyle(fontSize: 15, color: AppColors.outlineVariant),
      filled: true,
      fillColor: AppColors.surfaceContainerLow,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
    );
  }
}
