import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../core/theme/app_colors.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  final _categoryRepository = CategoryRepository();
  List<CategoryModel> _categories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    final categories = await _categoryRepository.getCategories();
    if (mounted) {
      setState(() {
        _categories = categories;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Add category button
          GestureDetector(
            onTap: () => _showAddCategorySheet(),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.onSurface.withValues(alpha: 0.08),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded,
                      size: 18, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(
                    'Tambah Kategori',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Category list
          Expanded(
            child: _categories.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada kategori',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      return _buildCategoryTile(_categories[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTile(CategoryModel cat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.onSurface.withValues(alpha: 0.04),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: cat.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: cat.emoji != null && cat.emoji!.isNotEmpty
                  ? Text(cat.emoji!, style: const TextStyle(fontSize: 18))
                  : Icon(Icons.category_outlined, size: 20, color: cat.color),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cat.nama,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurface,
                  ),
                ),
                if (cat.deskripsi != null && cat.deskripsi!.isNotEmpty)
                  Text(
                    cat.deskripsi!,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          // Three dot menu
          GestureDetector(
            onTap: () => _showOptionsSheet(cat),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Icons.more_horiz_rounded,
                size: 20,
                color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showOptionsSheet(CategoryModel cat) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                  cat.nama,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                // Delete option
                ListTile(
                  leading: Icon(Icons.delete_outline_rounded,
                      color: AppColors.error),
                  title: Text(
                    'Hapus Kategori',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppColors.error,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmDelete(cat);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmDelete(CategoryModel cat) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Hapus Kategori'),
        content: Text('Yakin ingin menghapus "${cat.nama}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _categoryRepository.deleteCategory(cat.id);
      if (mounted) {
        if (success) {
          setState(() {
            _categories.removeWhere((c) => c.id == cat.id);
          });
          toastification.show(
            context: context,
            type: ToastificationType.success,
            style: ToastificationStyle.flat,
            title: const Text('Berhasil'),
            description: Text('"${cat.nama}" berhasil dihapus'),
            alignment: Alignment.topCenter,
            autoCloseDuration: const Duration(seconds: 3),
            borderRadius: BorderRadius.circular(12.0),
            closeButton: const ToastCloseButton(showType: CloseButtonShowType.none),
            dragToClose: true,
          );
        } else {
          toastification.show(
            context: context,
            type: ToastificationType.error,
            style: ToastificationStyle.flat,
            title: const Text('Gagal'),
            description: const Text('Gagal menghapus kategori'),
            alignment: Alignment.topCenter,
            autoCloseDuration: const Duration(seconds: 3),
            borderRadius: BorderRadius.circular(12.0),
            closeButton: const ToastCloseButton(showType: CloseButtonShowType.none),
            dragToClose: true,
          );
        }
      }
    }
  }

  void _showAddCategorySheet() {
    final namaController = TextEditingController();
    final deskripsiController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String selectedEmoji = '';
    String selectedColor = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Color? parsedColor;
            if (selectedColor.isNotEmpty) {
              final hex = selectedColor.replaceFirst('#', '');
              parsedColor = Color(int.parse('FF$hex', radix: 16));
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 12,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
                        'Tambah Kategori Pengeluaran',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Emoji + Color picker combined
                      _buildEmojiColorPicker(
                        selectedEmoji,
                        selectedColor,
                        parsedColor,
                        (emoji) => setSheetState(() => selectedEmoji = emoji),
                        (color) => setSheetState(() => selectedColor = color),
                      ),
                      const SizedBox(height: 16),
                      // Nama
                      TextFormField(
                        controller: namaController,
                        style: const TextStyle(
                            fontSize: 15, color: AppColors.onSurface),
                        decoration: _sheetInputDecoration('Nama kategori pengeluaran'),
                        validator: (v) =>
                            (v == null || v.isEmpty) ? 'Nama wajib diisi' : null,
                      ),
                      const SizedBox(height: 16),
                      // Deskripsi
                      TextFormField(
                        controller: deskripsiController,
                        maxLines: 3,
                        style: const TextStyle(
                            fontSize: 15, color: AppColors.onSurface),
                        decoration:
                            _sheetInputDecoration('Deskripsi dari kategori ini'),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Deskripsi wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 20),
                      // Save
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (formKey.currentState?.validate() ?? false) {
                              final result =
                                  await _categoryRepository.createCategory(
                                nama: namaController.text,
                                deskripsi: deskripsiController.text,
                                emoji: selectedEmoji.isEmpty ? null : selectedEmoji,
                                warna: selectedColor.isEmpty ? null : selectedColor,
                              );
                              if (mounted) {
                                Navigator.pop(ctx);
                                if (result != null) {
                                  setState(() => _categories.add(result));
                                  toastification.show(
                                    context: context,
                                    type: ToastificationType.success,
                                    style: ToastificationStyle.flat,
                                    title: const Text('Berhasil'),
                                    description: const Text('Kategori berhasil ditambahkan'),
                                    alignment: Alignment.topCenter,
                                    autoCloseDuration: const Duration(seconds: 3),
                                    borderRadius: BorderRadius.circular(12.0),
                                    closeButton: const ToastCloseButton(
                                        showType: CloseButtonShowType.none),
                                    dragToClose: true,
                                  );
                                } else {
                                  _loadCategories();
                                }
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Simpan',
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
          },
        );
      },
    );
  }

  Widget _buildEmojiColorPicker(
    String selectedEmoji,
    String selectedColor,
    Color? parsedColor,
    ValueChanged<String> onEmojiChanged,
    ValueChanged<String> onColorChanged,
  ) {
    const colors = [
      '#ef4444', '#f97316', '#f59e0b', '#eab308', '#84cc16', '#22c55e',
      '#10b981', '#14b8a6', '#06b6d4', '#0ea5e9', '#3b82f6', '#6366f1',
      '#8b5cf6', '#a855f7', '#d946ef', '#ec4899', '#f43f5e', '#78716c',
    ];

    return GestureDetector(
      onTap: () {
        // Open emoji input with keyboard
        final controller = TextEditingController(text: selectedEmoji);
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: AppColors.surfaceContainerLowest,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          builder: (ctx) {
            String tempColor = selectedColor;
            return StatefulBuilder(
              builder: (ctx, setPickerState) {

                return Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 12,
                    bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
                        'Ikon & Warna',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Emoji input field (uses system emoji keyboard)
                      TextField(
                        controller: controller,
                        autofocus: true,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 32),
                        maxLength: 2,
                        decoration: InputDecoration(
                          hintText: '?',
                          hintStyle: TextStyle(
                            fontSize: 32,
                            color: AppColors.outlineVariant,
                          ),
                          counterText: '',
                          filled: true,
                          fillColor: AppColors.surfaceContainerLow,
                          contentPadding: const EdgeInsets.symmetric(
                              vertical: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Color grid
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: colors.map((c) {
                          final hex = c.replaceFirst('#', '');
                          final color =
                              Color(int.parse('FF$hex', radix: 16));
                          final isSelected = c == tempColor;
                          return GestureDetector(
                            onTap: () {
                              setPickerState(() => tempColor = c);
                              onColorChanged(c);
                            },
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(17),
                                border: isSelected
                                    ? Border.all(
                                        color: AppColors.onSurface,
                                        width: 2.5)
                                    : Border.all(
                                        color: color, width: 1.5),
                              ),
                              child: isSelected
                                  ? Icon(Icons.check_rounded,
                                      size: 16, color: AppColors.onSurface)
                                  : null,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      // Done button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            onEmojiChanged(controller.text);
                            Navigator.pop(ctx);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.onSurface,
                            foregroundColor: AppColors.surfaceContainerLowest,
                            padding:
                                const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Selesai',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Preview circle
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: parsedColor?.withValues(alpha: 0.15) ??
                    AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  selectedEmoji.isEmpty ? '?' : selectedEmoji,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                selectedEmoji.isEmpty && selectedColor.isEmpty
                    ? 'Pilih emoji & warna'
                    : [
                        if (selectedEmoji.isNotEmpty) selectedEmoji,
                        if (selectedColor.isNotEmpty) selectedColor,
                      ].join(' · '),
                style: TextStyle(
                  fontSize: 14,
                  color: (selectedEmoji.isEmpty && selectedColor.isEmpty)
                      ? AppColors.outlineVariant
                      : AppColors.onSurface,
                ),
              ),
            ),
            Icon(Icons.edit_outlined,
                size: 18, color: AppColors.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  InputDecoration _sheetInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 15, color: AppColors.outlineVariant),
      filled: true,
      fillColor: AppColors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
    );
  }
}
