import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import 'add_transaction_page.dart';
import 'categories_page.dart';
import 'expense_page.dart';
import 'income_page.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _refreshKey = 0;
  String _filter = 'bulan_ini';

  final _filters = {
    'semua': 'Semua',
    'minggu_ini': 'Minggu Ini',
    'bulan_ini': 'Bulan Ini',

    'tahun_ini': 'Tahun Ini',
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Top bar
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transaksi',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Kelola keuanganmu',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),

              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Filter chip hanya muncul jika bukan di tab Kategori (index 2)
                  if (_tabController.index != 2) ...[
                    _buildFilterChip(),
                    const SizedBox(
                      width: 8,
                    ), // Jarak antara filter chip dan button tambah
                  ],
                  if (_tabController.index != 2) _buildAddButton(),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Tab bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _buildTabBar(),
        ),
        const SizedBox(height: 16),
        // Content
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              ExpensePage(
                key: ValueKey('expense_${_filter}_$_refreshKey'),
                periode: _filter,
              ),
              IncomePage(
                key: ValueKey('income_${_filter}_$_refreshKey'),
                periode: _filter,
              ),
              const CategoriesPage(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip() {
    return GestureDetector(
      onTap: () {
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
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ..._filters.entries.map(
                    (e) => ListTile(
                      title: Text(e.value),
                      trailing: _filter == e.key
                          ? Icon(Icons.check_rounded, color: AppColors.primary)
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _filter = e.key;
                          _refreshKey++; // Menaikkan key otomatis memicu reload API di child page
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _filters[_filter] ?? 'Bulan Ini',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.expand_more_rounded,
              size: 16,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const AddTransactionPage()),
        );
        if (result == true && mounted) {
          setState(() => _refreshKey++);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.onSurface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.add_rounded,
              size: 16,
              color: AppColors.surfaceContainerLowest,
            ),
            const SizedBox(width: 4),
            Text(
              'Baru',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.surfaceContainerLowest,
              ),
            ),
          ],
        ),
      ),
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
          Tab(height: 34, child: Text('Pengeluaran')),
          Tab(height: 34, child: Text('Pemasukan')),
          Tab(height: 34, child: Text('Kategori')),
        ],
      ),
    );
  }
}
