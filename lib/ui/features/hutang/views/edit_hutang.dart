import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/models/hutang_model.dart';
import '../../../../data/repositories/hutang_repository.dart';
import '../../../core/theme/app_colors.dart';

class EditHutangPage extends StatefulWidget {
  final HutangModel hutang;
  const EditHutangPage({super.key, required this.hutang});

  @override
  State<EditHutangPage> createState() => _EditHutangPageState();
}

class _EditHutangPageState extends State<EditHutangPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _jumlahController;
  late final TextEditingController _catatanController;
  final _repository = HutangRepository();

  late DateTime _selectedDate;
  late String? _selectedMetode;
  late String _selectedStatus;
  bool _isSaving = false;

  final _metodePembayaran = ['Qris', 'Bank', 'Dana', 'Gopay', 'Cash'];
  final _statusList = ['belum_lunas', 'lunas', 'terlambat'];
  final _statusLabels = {
    'belum_lunas': 'Belum Lunas',
    'lunas': 'Lunas',
    'terlambat': 'Terlambat',
  };

  @override
  void initState() {
    super.initState();
    _jumlahController = TextEditingController(
      text: _formatNumber(widget.hutang.jumlah.toInt()),
    );
    _catatanController = TextEditingController(
      text: widget.hutang.catatan ?? '',
    );
    _selectedDate = widget.hutang.tanggalPinjaman;
    _selectedMetode = widget.hutang.metodePembayaran;
    _selectedStatus = widget.hutang.status;
  }

  @override
  void dispose() {
    _jumlahController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _onSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_isSaving) return;

    setState(() => _isSaving = true);

    final jumlahStr =
        _jumlahController.text.replaceAll('.', '').replaceAll(',', '');
    final jumlah = double.tryParse(jumlahStr) ?? 0;

    final body = {
      'jumlah': jumlah,
      'tanggal_pinjaman': _selectedDate.toIso8601String().split('T')[0],
      'metode_pembayaran': _selectedMetode,
      'status': _selectedStatus,
      if (_catatanController.text.isNotEmpty)
        'catatan': _catatanController.text,
    };

    final success = await _repository.updateHutang(widget.hutang.id, body);

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        toastification.show(
          context: context,
          type: ToastificationType.success,
          style: ToastificationStyle.flat,
          title: const Text('Berhasil'),
          description: const Text('Hutang berhasil diperbarui'),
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
          description: const Text('Gagal memperbarui hutang'),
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
          'Edit Hutang',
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
              // Info nama (read-only)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded,
                        size: 18, color: AppColors.onSurfaceVariant),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.hutang.nama,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Amount
              _buildAmountField(),
              const SizedBox(height: 24),
              // Date
              _buildDatePicker(),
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
              _buildStatusDropdown(),
              const SizedBox(height: 20),
              // Catatan
              _buildTextField(
                label: 'Catatan',
                controller: _catatanController,
                hint: 'Catatan tambahan (opsional)',
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              // Button
              _buildSaveButton(),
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
        _buildLabel('Jumlah'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _jumlahController,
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
            if (v == null || v.isEmpty) return 'Jumlah wajib diisi';
            final cleaned = v.replaceAll('.', '').replaceAll(',', '');
            if (double.tryParse(cleaned) == null) {
              return 'Jumlah tidak valid';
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
        _buildLabel('Tanggal Pinjaman'),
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

  Widget _buildStatusDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Status'),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedStatus,
          hint: Text('Pilih Status',
              style: TextStyle(fontSize: 15, color: AppColors.outlineVariant)),
          items: _statusList
              .map((e) => DropdownMenuItem(
                    value: e,
                    child: Text(_statusLabels[e] ?? e),
                  ))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _selectedStatus = v);
          },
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

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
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

  String _formatNumber(int number) {
    final str = number.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }
}
