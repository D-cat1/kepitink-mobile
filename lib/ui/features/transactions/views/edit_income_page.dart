import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/models/income_model.dart';
import '../../../../data/services/api_client.dart';
import '../../../core/theme/app_colors.dart';

class EditIncomePage extends StatefulWidget {
  final IncomeModel income;

  const EditIncomePage({super.key, required this.income});

  @override
  State<EditIncomePage> createState() => _EditIncomePageState();
}

class _EditIncomePageState extends State<EditIncomePage> {
  final _formKey = GlobalKey<FormState>();
  final _totalController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _apiClient = ApiClient();

  late DateTime _selectedDate;
  String? _selectedJenis;
  String? _selectedMetode;
  String? _selectedStatus;
  bool _isSaving = false;

  static const _kategoriPemasukan = {
    'gaji': '💰',
    'bonus': '🎁',
    'penjualan': '🛒',
    'investasi': '📈',
    'lain-lain': '📦',
  };

  final _metodePembayaran = ['Qris', 'Bank', 'Dana', 'Gopay', 'Cash'];
  final _statusList = ['pending', 'lunas'];

  @override
  void initState() {
    super.initState();
    final i = widget.income;
    _totalController.text = i.total.toInt().toString();
    _deskripsiController.text = i.deskripsi ?? '';
    _selectedDate = i.tanggal;
    _selectedJenis = i.jenis.toLowerCase();
    _selectedMetode = i.metodePembayaran;
    _selectedStatus = i.status.toLowerCase();
  }

  @override
  void dispose() {
    _totalController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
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

    final response = await _apiClient.putAuthenticated(
      '/pemasukan/${widget.income.id}',
      body: {
        'tanggal': dateFormatted,
        'jenis': _selectedJenis,
        'total': total,
        'metode_pembayaran': _selectedMetode,
        'status': _selectedStatus,
        'deskripsi': _deskripsiController.text,
      },
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (response.statusCode == 200) {
        toastification.show(
          context: context,
          type: ToastificationType.success,
          style: ToastificationStyle.flat,
          title: const Text('Berhasil'),
          description: const Text('Pemasukan berhasil diperbarui'),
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
          description: const Text('Gagal memperbarui pemasukan'),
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
          'Edit Pemasukan',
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
              _buildAmountField(),
              const SizedBox(height: 24),
              _buildDatePicker(),
              const SizedBox(height: 20),
              _buildJenisDropdown(),
              const SizedBox(height: 20),
              _buildDropdown(
                label: 'Metode Pembayaran',
                value: _selectedMetode,
                items: _metodePembayaran,
                hint: 'Pilih Pembayaran',
                onChanged: (v) => setState(() => _selectedMetode = v),
                validator: (v) => v == null ? 'Wajib dipilih' : null,
              ),
              const SizedBox(height: 20),
              _buildDropdown(
                label: 'Status',
                value: _selectedStatus,
                items: _statusList,
                hint: 'Pilih Status',
                onChanged: (v) => setState(() => _selectedStatus = v),
                validator: (v) => v == null ? 'Wajib dipilih' : null,
                labelBuilder: (v) =>
                    v == 'lunas' ? 'Lunas' : 'Pending',
              ),
              const SizedBox(height: 20),
              _buildTextField(
                label: 'Deskripsi',
                controller: _deskripsiController,
                hint: 'Deskripsi pemasukan',
                maxLines: 3,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Deskripsi wajib diisi' : null,
              ),
              const SizedBox(height: 32),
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
          validator: (v) =>
              (v == null || v.isEmpty) ? 'Total wajib diisi' : null,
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

  Widget _buildJenisDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Kategori'),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _selectedJenis,
          hint: Text('Pilih Kategori',
              style: TextStyle(fontSize: 15, color: AppColors.outlineVariant)),
          items: _kategoriPemasukan.entries
              .map((e) => DropdownMenuItem<String>(
                    value: e.key,
                    child: Row(
                      children: [
                        Text(e.value, style: const TextStyle(fontSize: 16)),
                        const SizedBox(width: 8),
                        Text(
                            '${e.key[0].toUpperCase()}${e.key.substring(1)}'),
                      ],
                    ),
                  ))
              .toList(),
          onChanged: (v) => setState(() => _selectedJenis = v),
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
