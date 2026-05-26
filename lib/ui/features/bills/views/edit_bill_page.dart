import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/models/bill_model.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/repositories/bill_repository.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../core/theme/app_colors.dart';

class EditBillPage extends StatefulWidget {
  final BillModel bill;
  const EditBillPage({super.key, required this.bill});

  @override
  State<EditBillPage> createState() => _EditBillPageState();
}

class _EditBillPageState extends State<EditBillPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _nominalController = TextEditingController();
  final _catatanController = TextEditingController();
  final _categoryRepository = CategoryRepository();
  final _billRepository = BillRepository();

  late DateTime _selectedDate;
  int? _selectedKategoriId;
  String? _selectedMetode;
  String? _selectedStatus;
  String? _selectedPengulangan;

  List<CategoryModel> _categories = [];
  bool _isLoadingKategori = true;
  bool _isSaving = false;

  final _metodePembayaran = ['Qris', 'Bank', 'Dana', 'Gopay', 'Cash'];
  final _statusList = ['belum_dibayar', 'lunas', 'terlambat'];
  final _pengulanganList = ['sekali_bayar', 'bulanan', 'tahunan'];

  @override
  void initState() {
    super.initState();
    final b = widget.bill;
    _namaController.text = b.nama;
    _nominalController.text = b.nominal.toInt().toString();
    _catatanController.text = b.catatan ?? '';
    _selectedDate = b.jatuhTempo;
    _selectedKategoriId = b.kategoriId;
    _selectedMetode = b.metodePembayaran;
    _selectedStatus = b.status;
    _selectedPengulangan = b.pengulangan;
    _loadKategori();
  }

  Future<void> _loadKategori() async {
    final categories = await _categoryRepository.getTagihanCategories();
    if (mounted) {
      setState(() {
        _categories = categories;
        _isLoadingKategori = false;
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
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2050),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _onSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final nominalStr = _nominalController.text.replaceAll('.', '').replaceAll(',', '');
    final nominal = double.tryParse(nominalStr) ?? 0;
    final dateFormatted =
        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

    final success = await _billRepository.updateBill(widget.bill.id, {
      'id_kategori': _selectedKategoriId,
      'nama': _namaController.text,
      'nominal': nominal,
      'jatuh_tempo': dateFormatted,
      'status': _selectedStatus,
      'metode_pembayaran': _selectedMetode,
      'pengulangan': _selectedPengulangan,
      'catatan': _catatanController.text,
    });

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        toastification.show(
          context: context,
          type: ToastificationType.success,
          style: ToastificationStyle.flat,
          title: const Text('Berhasil'),
          description: const Text('Tagihan berhasil diperbarui'),
          alignment: Alignment.topCenter,
          autoCloseDuration: const Duration(seconds: 3),
          borderRadius: BorderRadius.circular(12.0),
          closeButton: const ToastCloseButton(showType: CloseButtonShowType.none),
          dragToClose: true,
        );
        Navigator.of(context).pop(true);
      } else {
        toastification.show(
          context: context,
          type: ToastificationType.error,
          style: ToastificationStyle.flat,
          title: const Text('Gagal'),
          description: const Text('Gagal memperbarui tagihan'),
          alignment: Alignment.topCenter,
          autoCloseDuration: const Duration(seconds: 3),
          borderRadius: BorderRadius.circular(12.0),
          closeButton: const ToastCloseButton(showType: CloseButtonShowType.none),
          dragToClose: true,
        );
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
        title: const Text('Edit Tagihan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildKategoriDropdown(),
              const SizedBox(height: 20),
              _buildTextField(label: 'Nama', controller: _namaController, hint: 'Nama tagihan',
                  validator: (v) => (v == null || v.length < 3) ? 'Nama minimal 3 karakter' : null),
              const SizedBox(height: 20),
              _buildAmountField(),
              const SizedBox(height: 20),
              _buildDropdown(label: 'Metode Pembayaran', value: _selectedMetode, items: _metodePembayaran,
                  hint: 'Pilih', onChanged: (v) => setState(() => _selectedMetode = v)),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: _buildDropdown(label: 'Status', value: _selectedStatus, items: _statusList,
                    hint: 'Status', onChanged: (v) => setState(() => _selectedStatus = v),
                    labelBuilder: (v) => v == 'belum_dibayar' ? 'Belum' : v == 'lunas' ? 'Lunas' : 'Terlambat')),
                const SizedBox(width: 12),
                Expanded(child: _buildDropdown(label: 'Pengulangan', value: _selectedPengulangan, items: _pengulanganList,
                    hint: 'Ulang', onChanged: (v) => setState(() => _selectedPengulangan = v),
                    labelBuilder: (v) => v == 'sekali_bayar' ? 'Sekali' : v == 'bulanan' ? 'Bulanan' : 'Tahunan')),
              ]),
              const SizedBox(height: 20),
              _buildDatePicker(),
              const SizedBox(height: 20),
              _buildTextField(label: 'Catatan', controller: _catatanController, hint: 'Catatan tagihan', maxLines: 3,
                  validator: (v) => (v == null || v.isEmpty) ? 'Catatan wajib diisi' : null),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _onSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: _isSaving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary))
                      : const Text('Simpan Perubahan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKategoriDropdown() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildLabel('Kategori'),
      const SizedBox(height: 8),
      _isLoadingKategori
          ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
          : DropdownButtonFormField<int>(
              value: _selectedKategoriId,
              hint: Text('Pilih Kategori', style: TextStyle(fontSize: 15, color: AppColors.outlineVariant)),
              items: _categories.map((cat) => DropdownMenuItem<int>(
                value: cat.id,
                child: Row(children: [
                  if (cat.emoji != null && cat.emoji!.isNotEmpty) ...[Text(cat.emoji!, style: const TextStyle(fontSize: 16)), const SizedBox(width: 8)],
                  Text(cat.nama),
                ]),
              )).toList(),
              onChanged: (v) => setState(() => _selectedKategoriId = v),
              validator: (v) => v == null ? 'Kategori wajib dipilih' : null,
              style: const TextStyle(fontSize: 15, color: AppColors.onSurface),
              decoration: _inputDeco(),
              dropdownColor: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
              icon: Icon(Icons.expand_more_rounded, color: AppColors.onSurfaceVariant),
            ),
    ]);
  }

  Widget _buildAmountField() {
    final formatter = CurrencyTextInputFormatter.currency(locale: 'id', decimalDigits: 0, symbol: '');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildLabel('Nominal'),
      const SizedBox(height: 8),
      TextFormField(
        controller: _nominalController,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, formatter],
        style: const TextStyle(fontSize: 15, color: AppColors.onSurface),
        decoration: InputDecoration(
          prefixText: 'Rp ', prefixStyle: TextStyle(fontSize: 15, color: AppColors.onSurfaceVariant.withValues(alpha: 0.6)),
          hintText: '0', hintStyle: TextStyle(fontSize: 15, color: AppColors.outlineVariant),
          filled: true, fillColor: AppColors.surfaceContainerLow,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        ),
        validator: (v) => (v == null || v.isEmpty) ? 'Nominal wajib diisi' : null,
      ),
    ]);
  }

  Widget _buildDatePicker() {
    final months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    final dateStr = '${_selectedDate.day} ${months[_selectedDate.month - 1]} ${_selectedDate.year}';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildLabel('Jatuh Tempo'),
      const SizedBox(height: 8),
      GestureDetector(
        onTap: _pickDate,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.onSurfaceVariant),
            const SizedBox(width: 10),
            Text(dateStr, style: const TextStyle(fontSize: 15, color: AppColors.onSurface)),
          ]),
        ),
      ),
    ]);
  }

  Widget _buildDropdown({required String label, required String? value, required List<String> items,
      required String hint, required ValueChanged<String?> onChanged, String Function(String)? labelBuilder}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildLabel(label),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        value: value,
        hint: Text(hint, style: TextStyle(fontSize: 14, color: AppColors.outlineVariant)),
        items: items.map((e) => DropdownMenuItem(value: e, child: Text(labelBuilder?.call(e) ?? e, style: const TextStyle(fontSize: 14)))).toList(),
        onChanged: onChanged,
        validator: (v) => v == null ? 'Wajib dipilih' : null,
        style: const TextStyle(fontSize: 14, color: AppColors.onSurface),
        decoration: _inputDeco(),
        dropdownColor: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        icon: Icon(Icons.expand_more_rounded, size: 20, color: AppColors.onSurfaceVariant),
      ),
    ]);
  }

  Widget _buildTextField({required String label, required TextEditingController controller,
      required String hint, int maxLines = 1, String? Function(String?)? validator}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildLabel(label),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller, maxLines: maxLines,
        style: const TextStyle(fontSize: 15, color: AppColors.onSurface),
        decoration: InputDecoration(
          hintText: hint, hintStyle: TextStyle(fontSize: 15, color: AppColors.outlineVariant),
          filled: true, fillColor: AppColors.surfaceContainerLow,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        ),
        validator: validator,
      ),
    ]);
  }

  InputDecoration _inputDeco() => InputDecoration(
    filled: true, fillColor: AppColors.surfaceContainerLow,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
  );

  Widget _buildLabel(String text) => Text(text,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurfaceVariant));
}
