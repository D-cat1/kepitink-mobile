import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/models/bill_model.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/repositories/bill_repository.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../core/theme/app_colors.dart';
import 'edit_bill_page.dart';

class BillsListPage extends StatefulWidget {
  final VoidCallback onAddBill;
  final String periode;
  const BillsListPage({
    super.key,
    required this.periode,
    required this.onAddBill,
  });

  @override
  State<BillsListPage> createState() => _BillsListPageState();
}

class _BillsListPageState extends State<BillsListPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _categoryRepository = CategoryRepository();
  final _billRepository = BillRepository();
  final _scrollController = ScrollController();

  List<CategoryModel> _categories = [];
  bool _isLoadingCategories = true;

  List<BillModel> _bills = [];
  bool _isLoadingBills = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  int _lastPage = 1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _loadBills();
    _loadCategories();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMoreBills();
    }
  }

  Future<void> _loadBills() async {
    setState(() => _isLoadingBills = true);
    final response = await _billRepository.getBills(
      page: 1,
      periode: widget.periode,
    );
    if (mounted) {
      setState(() {
        _bills = response.bills;
        _currentPage = response.currentPage;
        _lastPage = response.lastPage;
        _isLoadingBills = false;
      });
    }
  }

  Future<void> _loadMoreBills() async {
    if (_isLoadingMore || _currentPage >= _lastPage) return;
    setState(() => _isLoadingMore = true);
    final response = await _billRepository.getBills(page: _currentPage + 1);
    if (mounted) {
      setState(() {
        _bills.addAll(response.bills);
        _currentPage = response.currentPage;
        _lastPage = response.lastPage;
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoadingCategories = true);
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
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Tab bar + buttons
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(child: _buildTabBar()),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _tabController.index == 0
                    ? widget.onAddBill
                    : _showAddCategorySheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.onSurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 16,
                    color: AppColors.surfaceContainerLowest,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Content
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [_buildBillsList(), _buildCategoriesList()],
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(3),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: AppColors.onSurface,
        unselectedLabelColor: AppColors.onSurfaceVariant,
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        labelPadding: EdgeInsets.zero,
        tabs: const [
          Tab(height: 34, child: Text('Tagihan')),
          Tab(height: 34, child: Text('Kategori')),
        ],
      ),
    );
  }

  Widget _buildBillsList() {
    if (_isLoadingBills) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_bills.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: AppColors.outlineVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada tagihan',
              style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadBills,
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        itemCount: _bills.length + (_isLoadingMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == _bills.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }
          return GestureDetector(
            onTap: () => _showBillDetail(_bills[index]),
            child: _buildBillCard(_bills[index]),
          );
        },
      ),
    );
  }

  Widget _buildBillCard(BillModel bill) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final date = bill.jatuhTempo;
    final dateStr = '${date.day} ${months[date.month - 1]} ${date.year}';

    String pengulanganLabel;
    switch (bill.pengulangan) {
      case 'bulanan':
        pengulanganLabel = 'Bulanan';
        break;
      case 'tahunan':
        pengulanganLabel = 'Tahunan';
        break;
      default:
        pengulanganLabel = 'Sekali';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.onSurface.withValues(alpha: 0.04)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: bill.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: bill.emoji.isNotEmpty
                  ? Text(bill.emoji, style: const TextStyle(fontSize: 20))
                  : Icon(
                      Icons.receipt_long_outlined,
                      size: 22,
                      color: bill.color,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bill.nama,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${bill.kategoriNama} · $dateStr',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                // Pengulangan chip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.repeat_rounded,
                        size: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        pengulanganLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Rp${_formatNumber(bill.nominal.toInt())}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              _buildBillStatusChip(bill.status),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBillStatusChip(String status) {
    final isLunas = status == 'lunas';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isLunas ? const Color(0xFFE8F5E9) : const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        isLunas ? 'Lunas' : 'Belum',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: isLunas ? const Color(0xFF2E7D32) : const Color(0xFFF57C00),
        ),
      ),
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

  void _showBillDetail(BillModel bill) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final date = bill.jatuhTempo;
    final dateStr = '${date.day} ${months[date.month - 1]} ${date.year}';

    String pengulanganLabel;
    switch (bill.pengulangan) {
      case 'bulanan':
        pengulanganLabel = 'Bulanan';
        break;
      case 'tahunan':
        pengulanganLabel = 'Tahunan';
        break;
      default:
        pengulanganLabel = 'Sekali Bayar';
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Header
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: bill.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: bill.emoji.isNotEmpty
                            ? Text(
                                bill.emoji,
                                style: const TextStyle(fontSize: 20),
                              )
                            : Icon(
                                Icons.receipt_long_outlined,
                                size: 22,
                                color: bill.color,
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bill.nama,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${bill.kategoriNama} · $dateStr',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Rp${_formatNumber(bill.nominal.toInt())}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Catatan
                if (bill.catatan != null && bill.catatan!.isNotEmpty) ...[
                  Text(
                    bill.catatan!,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                // Info chips
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildDetailChip(bill.metodePembayaran),
                    _buildDetailChip(pengulanganLabel),
                    _buildDetailChip(
                      bill.status == 'lunas' ? 'Lunas' : 'Belum Dibayar',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(color: AppColors.onSurface.withValues(alpha: 0.06)),
                const SizedBox(height: 8),
                // Actions
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _navigateToEdit(bill);
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.onSurface,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _confirmDeleteBill(bill);
                        },
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                        ),
                        label: const Text('Hapus'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.error,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }

  void _navigateToEdit(BillModel bill) async {
    final result = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => EditBillPage(bill: bill)));
    if (result == true) {
      _loadBills();
    }
  }

  void _confirmDeleteBill(BillModel bill) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Hapus Tagihan'),
        content: Text('Yakin ingin menghapus "${bill.nama}"?'),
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
      final success = await _billRepository.deleteBill(bill.id);
      if (mounted) {
        if (success) {
          setState(() => _bills.removeWhere((b) => b.id == bill.id));
          toastification.show(
            context: context,
            type: ToastificationType.success,
            style: ToastificationStyle.flat,
            title: const Text('Berhasil'),
            description: Text('"${bill.nama}" berhasil dihapus'),
            alignment: Alignment.topCenter,
            autoCloseDuration: const Duration(seconds: 3),
            borderRadius: BorderRadius.circular(12.0),
            closeButton: const ToastCloseButton(
              showType: CloseButtonShowType.none,
            ),
            dragToClose: true,
          );
        } else {
          toastification.show(
            context: context,
            type: ToastificationType.error,
            style: ToastificationStyle.flat,
            title: const Text('Gagal'),
            description: const Text('Gagal menghapus tagihan'),
            alignment: Alignment.topCenter,
            autoCloseDuration: const Duration(seconds: 3),
            borderRadius: BorderRadius.circular(12.0),
            closeButton: const ToastCloseButton(
              showType: CloseButtonShowType.none,
            ),
            dragToClose: true,
          );
        }
      }
    }
  }

  Widget _buildCategoriesList() {
    if (_isLoadingCategories) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_categories.isEmpty) {
      return Center(
        child: Text(
          'Belum ada kategori',
          style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      itemCount: _categories.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final cat = _categories[index];
        return _buildCategoryTile(cat);
      },
    );
  }

  Widget _buildCategoryTile(CategoryModel cat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.onSurface.withValues(alpha: 0.04)),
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
                  : Icon(Icons.category_outlined, size: 18, color: cat.color),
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
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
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
      final success = await _categoryRepository.deleteTagihanCategory(cat.id);
      if (mounted) {
        if (success) {
          setState(() => _categories.removeWhere((c) => c.id == cat.id));
          toastification.show(
            context: context,
            type: ToastificationType.success,
            style: ToastificationStyle.flat,
            title: const Text('Berhasil'),
            description: Text('"${cat.nama}" berhasil dihapus'),
            alignment: Alignment.topCenter,
            autoCloseDuration: const Duration(seconds: 3),
            borderRadius: BorderRadius.circular(12.0),
            closeButton: const ToastCloseButton(
              showType: CloseButtonShowType.none,
            ),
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
            closeButton: const ToastCloseButton(
              showType: CloseButtonShowType.none,
            ),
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

    const colors = [
      '#ef4444',
      '#f97316',
      '#f59e0b',
      '#eab308',
      '#84cc16',
      '#22c55e',
      '#10b981',
      '#14b8a6',
      '#06b6d4',
      '#0ea5e9',
      '#3b82f6',
      '#6366f1',
      '#8b5cf6',
      '#a855f7',
      '#d946ef',
      '#ec4899',
      '#f43f5e',
      '#78716c',
    ];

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
                        'Tambah Kategori Tagihan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Emoji + Color picker
                      GestureDetector(
                        onTap: () {
                          final emojiCtrl = TextEditingController(
                            text: selectedEmoji,
                          );
                          showModalBottomSheet(
                            context: ctx,
                            isScrollControlled: true,
                            backgroundColor: AppColors.surfaceContainerLowest,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(16),
                              ),
                            ),
                            builder: (pickerCtx) {
                              String tempColor = selectedColor;
                              return StatefulBuilder(
                                builder: (pickerCtx, setPickerState) {
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      left: 20,
                                      right: 20,
                                      top: 12,
                                      bottom:
                                          MediaQuery.of(
                                            pickerCtx,
                                          ).viewInsets.bottom +
                                          24,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            color: AppColors.outlineVariant,
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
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
                                        TextField(
                                          controller: emojiCtrl,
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
                                            fillColor:
                                                AppColors.surfaceContainerLow,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  vertical: 16,
                                                ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide.none,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 10,
                                          children: colors.map((c) {
                                            final hex = c.replaceFirst('#', '');
                                            final color = Color(
                                              int.parse('FF$hex', radix: 16),
                                            );
                                            final isSelected = c == tempColor;
                                            return GestureDetector(
                                              onTap: () {
                                                setPickerState(
                                                  () => tempColor = c,
                                                );
                                              },
                                              child: Container(
                                                width: 34,
                                                height: 34,
                                                decoration: BoxDecoration(
                                                  color: color.withValues(
                                                    alpha: 0.4,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(17),
                                                  border: isSelected
                                                      ? Border.all(
                                                          color: AppColors
                                                              .onSurface,
                                                          width: 2.5,
                                                        )
                                                      : Border.all(
                                                          color: color,
                                                          width: 1.5,
                                                        ),
                                                ),
                                                child: isSelected
                                                    ? Icon(
                                                        Icons.check_rounded,
                                                        size: 16,
                                                        color:
                                                            AppColors.onSurface,
                                                      )
                                                    : null,
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                        const SizedBox(height: 20),
                                        SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton(
                                            onPressed: () {
                                              setSheetState(() {
                                                selectedEmoji = emojiCtrl.text;
                                                selectedColor = tempColor;
                                              });
                                              Navigator.pop(pickerCtx);
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  AppColors.onSurface,
                                              foregroundColor: AppColors
                                                  .surfaceContainerLowest,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 14,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              elevation: 0,
                                            ),
                                            child: const Text(
                                              'Selesai',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color:
                                      parsedColor?.withValues(alpha: 0.15) ??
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
                                          if (selectedEmoji.isNotEmpty)
                                            selectedEmoji,
                                          if (selectedColor.isNotEmpty)
                                            selectedColor,
                                        ].join(' · '),
                                  style: TextStyle(
                                    fontSize: 14,
                                    color:
                                        (selectedEmoji.isEmpty &&
                                            selectedColor.isEmpty)
                                        ? AppColors.outlineVariant
                                        : AppColors.onSurface,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.edit_outlined,
                                size: 18,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Nama
                      TextFormField(
                        controller: namaController,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.onSurface,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Nama kategori tagihan',
                          hintStyle: TextStyle(
                            fontSize: 15,
                            color: AppColors.outlineVariant,
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceContainerLow,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Nama wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      // Deskripsi
                      TextFormField(
                        controller: deskripsiController,
                        maxLines: 3,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.onSurface,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Deskripsi dari kategori ini',
                          hintStyle: TextStyle(
                            fontSize: 15,
                            color: AppColors.outlineVariant,
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceContainerLow,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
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
                              final result = await _categoryRepository
                                  .createTagihanCategory(
                                    nama: namaController.text,
                                    deskripsi: deskripsiController.text,
                                    emoji: selectedEmoji.isEmpty
                                        ? null
                                        : selectedEmoji,
                                    warna: selectedColor.isEmpty
                                        ? null
                                        : selectedColor,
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
                                    description: const Text(
                                      'Kategori berhasil ditambahkan',
                                    ),
                                    alignment: Alignment.topCenter,
                                    autoCloseDuration: const Duration(
                                      seconds: 3,
                                    ),
                                    borderRadius: BorderRadius.circular(12.0),
                                    closeButton: const ToastCloseButton(
                                      showType: CloseButtonShowType.none,
                                    ),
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
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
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
}
