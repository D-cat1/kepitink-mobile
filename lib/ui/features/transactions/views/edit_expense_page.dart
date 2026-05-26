import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/expense_model.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/repositories/expense_repository.dart';
import '../../../core/theme/app_colors.dart';

class EditExpensePage extends StatefulWidget {
  final ExpenseModel expense;

  const EditExpensePage({super.key, required this.expense});

  @override
  State<EditExpensePage> createState() => _EditExpensePageState();
}

class _EditExpensePageState extends State<EditExpensePage> {
  final _formKey = GlobalKey<FormState>();
  final _totalController = TextEditingController();
  final _tujuanController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _categoryRepository = CategoryRepository();
  final _expenseRepository = ExpenseRepository();

  late DateTime _selectedDate;
  int? _selectedKategoriId;
  String? _selectedMetode;
  String? _selectedStatus;

  List<CategoryModel> _categories = [];
  bool _isLoadingKategori = true;
  bool _isSaving = false;

  final _metodePembayaran = ['Qris', 'Bank', 'Dana', 'Gopay', 'Cash'];
  final _statusList = ['draft', 'approved', 'paid'];

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    _totalController.text = e.total.toInt().toString();
    _tujuanController.text = e.tujuan;
    _deskripsiController.text = e.description ?? '';
    _selectedDate = e.tanggalPengeluaran;
    _selectedKategoriId = e.idKategori;
    _selectedMetode = e.metodePembayaran;
    _selectedStatus = e.status.toLowerCase();
    _loadKategori();
  }

  Future<void> _loadKategori() async {
    final categories = await _categoryRepository.getCategories();
    if (mounted) {
      setState(() {
        _categories = categories;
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

    final totalStr =
        _totalController.text.replaceAll('.', '').replaceAll(',', '');
    final total = double.tryParse(totalStr) ?? 0;
    final dateFormatted =
        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

    final success = await _expenseRepository.updateExpense(
      widget.expense.id,
      {
        'id_kategori': _selectedKategoriId,
        'tanggal_pengeluaran': dateFormatted,
        'total': total,
        'description': _deskripsiController.text.isEmpty
            ? null
            : _deskripsiController.text,
        'tujuan': _tujuanController.text,
        'metode_pembayaran': _selectedMetode,
        'status': _selectedStatus,
      },
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        toastification.show(
          context: context,
          type: ToastificationType.success,
          style: ToastificationStyle.flat,
          title: const Text('Berhasil'),
          description: const Text('Pengeluaran berhasil diperbarui'),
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
          description: const Text('Gagal memperbarui pengeluaran'),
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
        title: const Text(
          'Edit Pengeluaran',
          style: TextStyle(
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
              // Amount
              _buildAmountField(),
              const SizedBox(height: 24),
              // Tujuan
              _buildTextField(
                label: 'Tujuan',
                controller: _tujuanController,
                hint: 'Masukan tujuan',
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Tujuan wajib diisi' : null,
              ),
              const SizedBox(height: 20),
              // Date
              _buildDatePicker(),
              const SizedBox(height: 20),
              // Category
              _buildKategoriDropdown(),
              const SizedBox(height: 20),
              // Payment method
              _buildDropdown(
                label: 'Metode Pembayaran',
                value: _selectedMetode,
                items: _metodePembayaran,
                hint: 'Pilih Pembayaran',
                onChanged: (v) => setState(() => _selectedMetode = v),
                validator: (v) => v == null ? 'Wajib dipilih' : null,
              ),
              const SizedBox(height: 20),
              // Status
              _buildDropdown(
                label: 'Status',
                value: _selectedStatus,
                items: _statusList,
                hint: 'Pilih Status',
                onChanged: (v) => setState(() => _selectedStatus = v),
                validator: (v) => v == null ? 'Wajib dipilih' : null,
                labelBuilder: (v) {
                  switch (v) {
                    case 'draft':
                      return 'Draft';
                    case 'approved':
                      return 'Approved';
                    case 'paid':
                      return 'Paid';
                    default:
                      return v;
                  }
                },
              ),
              const SizedBox(height: 20),
              // Description
              _buildTextField(
                label: 'Deskripsi (opsional)',
                controller: _deskripsiController,
                hint: 'Deskripsi pengeluaran',
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              // Save button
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
                          'Simpan Perubahan',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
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
                    style:
                        const TextStyle(fontSize: 15, color: AppColors.onSurface)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKategoriDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Kategori'),
        const SizedBox(height: 8),
        _isLoadingKategori
            ? const Center(
                child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2)))
            : DropdownButtonFormField<int>(
                value: _selectedKategoriId,
                hint: Text('Pilih Kategori',
                    style: TextStyle(
                        fontSize: 15, color: AppColors.outlineVariant)),
                items: _categories
                    .map((cat) => DropdownMenuItem<int>(
                          value: cat.id,
                          child: Row(
                            children: [
                              if (cat.emoji != null &&
                                  cat.emoji!.isNotEmpty) ...[
                                Text(cat.emoji!,
                                    style: const TextStyle(fontSize: 16)),
                                const SizedBox(width: 8),
                              ],
                              Text(cat.nama),
                            ],
                          ),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _selectedKategoriId = v),
                validator: (v) => v == null ? 'Kategori wajib dipilih' : null,
                style:
                    const TextStyle(fontSize: 15, color: AppColors.onSurface),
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

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required String hint,
    required ValueChanged<String?> onChanged,
    String? Function(String?)? validator,
    String Function(String)? labelBuilder,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          hint: Text(hint,
              style: TextStyle(fontSize: 15, color: AppColors.outlineVariant)),
          items: items
              .map((e) => DropdownMenuItem(
                    value: e,
                    child: Text(labelBuilder?.call(e) ?? e),
                  ))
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
