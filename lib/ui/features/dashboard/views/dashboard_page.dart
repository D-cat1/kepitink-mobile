import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/services.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/repositories/dashboard_repository.dart';
import '../../../../data/repositories/notifikasi_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../notifikasi/views/notifikasi_page.dart';

class DashboardPage extends StatefulWidget {
  final String? userName;
  const DashboardPage({super.key, this.userName});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _repository = DashboardRepository();
  final _notifikasiRepository = NotifikasiRepository();
  Map<String, dynamic>? _data;
  bool _isLoading = true;
  bool _showCharts = false;
  String _filter = 'bulan_ini';
  int _unreadCount = 0;

  final _filters = {
    'hari_ini': 'Hari Ini',
    '7_hari': '7 Hari',
    '30_hari': '30 Hari',
    'bulan_ini': 'Bulan Ini',
    'tahun_ini': 'Tahun Ini',
  };

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _loadUnreadCount();

    // Auto-refresh badge saat ada notifikasi foreground
    FirebaseMessaging.onMessage.listen((_) => _loadUnreadCount());
  }

  Future<void> _loadUnreadCount() async {
    try {
      final count = await _notifikasiRepository.getUnreadCount();
      if (mounted) setState(() => _unreadCount = count);
    } catch (_) {}
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
      _showCharts = false;
    });
    final data = await _repository.getDashboard(filter: _filter);
    if (mounted) {
      setState(() {
        _data = data;
        _isLoading = false;
      });
      // Delay chart appearance for animation
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) setState(() => _showCharts = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_data == null) {
      return const Center(child: Text('Gagal memuat dashboard'));
    }

    return RefreshIndicator(
      onRefresh: _loadDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, ${widget.userName ?? 'User'} 👋',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Berikut ringkasan keuanganmu,',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _buildFilterChip(),
                    const SizedBox(width: 8),
                    _buildNotificationBell(),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 30),
            // Saldo card
            _buildSaldoCard(),
            const SizedBox(height: 16),
            // Pemasukan & Pengeluaran row
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Pemasukan',
                    _parseDouble(_data!['total_pemasukan']),
                    _data!['persentase_pemasukan']?.toDouble() ?? 0,
                    const Color(0xFF2E7D32),
                    Icons.trending_up_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'Pengeluaran',
                    _parseDouble(_data!['total_pengeluaran']),
                    _data!['persentase_pengeluaran']?.toDouble() ?? 0,
                    AppColors.primary,
                    Icons.trending_down_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Batas Harian card
            _buildBatasHarianCard(),
            const SizedBox(height: 20),
            // Balance chart
            _buildBalanceChart(),
            const SizedBox(height: 20),
            // Kategori chart
            _buildKategoriChart(),
            const SizedBox(height: 20),
            // Tagihan mendatang
            _buildTagihanMendatang(),
            const SizedBox(height: 20),
            // Transaksi terbaru
            _buildTransaksiTerbaru(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationBell() {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NotifikasiPage()),
        );
        // Refresh unread count saat kembali dari halaman notifikasi
        _loadUnreadCount();
      },
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              Icons.notifications_outlined,
              size: 20,
              color: AppColors.onSurfaceVariant,
            ),
            if (_unreadCount > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.surfaceContainerLowest,
                      width: 1.5,
                    ),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 14,
                  ),
                  child: Text(
                    _unreadCount > 99 ? '99+' : '$_unreadCount',
                    style: const TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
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
                        setState(() => _filter = e.key);
                        _loadDashboard();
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

  Widget _buildSaldoCard() {
    final saldo = (_data!['total_saldo'] as num?)?.toDouble() ?? 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.onSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Saldo',
            style: TextStyle(fontSize: 13, color: Colors.white70),
          ),
          const SizedBox(height: 6),
          Text(
            'Rp${_formatNumber(saldo.toInt())}',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 12,
                      color: AppColors.secondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${_data!['tagihan_belum_bayar'] ?? 0} tagihan belum bayar',
                      style: TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    double amount,
    double percentage,
    Color color,
    IconData icon,
  ) {
    final isPositive = percentage >= 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.onSurface.withValues(alpha: 0.04)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.1,
            ), // Warna bayangan (tipis/soft)
            blurRadius: 10, // Seberapa buram bayangannya
            spreadRadius: 2, // Seberapa luas bayangannya menyebar
            offset: const Offset(
              0,
              4,
            ), // Posisi bayangan (x: kanan/kiri, y: bawah/atas)
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Rp${_formatNumber(amount.toInt())}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: (isPositive ? const Color(0xFF2E7D32) : AppColors.error)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '${isPositive ? "+" : ""}${percentage.toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isPositive ? const Color(0xFF2E7D32) : AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBatasHarianCard() {
    final batasData = _data!['batas_harian'] as Map<String, dynamic>?;
    final batas = _parseDouble(batasData?['batas']);
    final terpakai = _parseDouble(batasData?['terpakai']);
    final persentase = _parseDouble(batasData?['persentase']);
    final sisa = batas - terpakai;

    return GestureDetector(
      onTap: () => _showEditBatasHarian(batas),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.onSurface.withValues(alpha: 0.04),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: 0.1,
              ), // Warna bayangan (tipis/soft)
              blurRadius: 10, // Seberapa buram bayangannya
              spreadRadius: 2, // Seberapa luas bayangannya menyebar
              offset: const Offset(
                0,
                4,
              ), // Posisi bayangan (x: kanan/kiri, y: bawah/atas)
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.speed_outlined,
                      size: 16,
                      color: AppColors.secondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Batas Harian',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Icon(
                  Icons.edit_outlined,
                  size: 14,
                  color: AppColors.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: persentase / 100,
                minHeight: 6,
                backgroundColor: AppColors.surfaceContainerLow,
                valueColor: AlwaysStoppedAnimation(
                  persentase > 80 ? AppColors.error : AppColors.secondary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Terpakai: Rp${_formatNumber(terpakai.toInt())}',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Sisa: Rp${_formatNumber(sisa.toInt() < 0 ? 0 : sisa.toInt())}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
            if (batas > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Batas: Rp${_formatNumber(batas.toInt())}',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.outlineVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceChart() {
    final charts = _data!['charts'] as Map<String, dynamic>?;
    final balance = charts?['balance'] as Map<String, dynamic>?;
    if (balance == null) return const SizedBox.shrink();

    final categories = (balance['categories'] as List?)?.cast<String>() ?? [];
    final pemasukan =
        (balance['pemasukan'] as List?)
            ?.map((e) => (e as num).toDouble())
            .toList() ??
        [];
    final pengeluaran =
        (balance['pengeluaran'] as List?)
            ?.map((e) => (e as num).toDouble())
            .toList() ??
        [];

    if (categories.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.onSurface.withValues(alpha: 0.04)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.1,
            ), // Warna bayangan (tipis/soft)
            blurRadius: 10, // Seberapa buram bayangannya
            spreadRadius: 2, // Seberapa luas bayangannya menyebar
            offset: const Offset(
              0,
              4,
            ), // Posisi bayangan (x: kanan/kiri, y: bawah/atas)
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Arus Keuangan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              _chartLegend(const Color(0xFF2E7D32), 'Pemasukan'),
              const SizedBox(width: 12),
              _chartLegend(AppColors.primary, 'Pengeluaran'),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                lineTouchData: const LineTouchData(enabled: false),
                gridData: const FlGridData(show: false),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx >= categories.length)
                          return const SizedBox.shrink();
                        final parts = categories[idx].split('-');
                        return Text(
                          '${parts.last}/${parts[1]}',
                          style: TextStyle(
                            fontSize: 9,
                            color: AppColors.onSurfaceVariant,
                          ),
                        );
                      },
                      interval: 1,
                    ),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: List.generate(
                      categories.length,
                      (i) => FlSpot(
                        i.toDouble(),
                        _showCharts
                            ? (pemasukan.length > i ? pemasukan[i] : 0)
                            : 0,
                      ),
                    ),
                    isCurved: true,
                    color: const Color(0xFF2E7D32),
                    barWidth: 2.5,
                    isStrokeCapRound: true,
                    dotData: FlDotData(show: categories.length <= 7),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xFF2E7D32).withValues(alpha: 0.08),
                    ),
                  ),
                  LineChartBarData(
                    spots: List.generate(
                      categories.length,
                      (i) => FlSpot(
                        i.toDouble(),
                        _showCharts
                            ? (pengeluaran.length > i ? pengeluaran[i] : 0)
                            : 0,
                      ),
                    ),
                    isCurved: true,
                    color: AppColors.primary,
                    barWidth: 2.5,
                    isStrokeCapRound: true,
                    dotData: FlDotData(show: categories.length <= 7),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.primary.withValues(alpha: 0.08),
                    ),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chartLegend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildKategoriChart() {
    final charts = _data!['charts'] as Map<String, dynamic>?;
    final kategori = charts?['kategori'] as Map<String, dynamic>?;
    if (kategori == null) return const SizedBox.shrink();

    final labels = (kategori['labels'] as List?)?.cast<String>() ?? [];
    final series =
        (kategori['series'] as List?)
            ?.map((e) => (e as num).toDouble())
            .toList() ??
        [];
    final emojis = (kategori['emojis'] as List?) ?? [];
    final colors = (kategori['colors'] as List?) ?? [];

    if (labels.isEmpty) return const SizedBox.shrink();

    final total = series.fold(0.0, (a, b) => a + b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.onSurface.withValues(alpha: 0.04)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.1,
            ), // Warna bayangan (tipis/soft)
            blurRadius: 10, // Seberapa buram bayangannya
            spreadRadius: 2, // Seberapa luas bayangannya menyebar
            offset: const Offset(
              0,
              4,
            ), // Posisi bayangan (x: kanan/kiri, y: bawah/atas)
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengeluaran per Kategori',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 30,
                sections: List.generate(labels.length, (i) {
                  final color = _parseColor(
                    colors.length > i ? colors[i] : null,
                  );
                  return PieChartSectionData(
                    value: _showCharts ? series[i] : 0,
                    color: color,
                    radius: _showCharts ? 25 : 5,
                    showTitle: false,
                  );
                }),
              ),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(labels.length, (i) {
            final color = _parseColor(colors.length > i ? colors[i] : null);
            final emoji = emojis.length > i ? emojis[i] : null;
            final pct = total > 0
                ? (series[i] / total * 100).toStringAsFixed(0)
                : '0';
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (emoji != null) ...[
                    Text(emoji, style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    '$pct%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTagihanMendatang() {
    final tagihan = (_data!['tagihan_mendatang'] as List?) ?? [];
    if (tagihan.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tagihan Mendatang',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 80,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: tagihan.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final t = tagihan[index];
              final nama = t['nama'] ?? '';
              final nominal = _parseDouble(t['nominal']);
              final kt = t['kategori_tagihan'];
              final emoji = kt?['emoji'];
              final warna = kt?['warna'];
              final color = _parseColor(warna);
              final jatuhTempo = t['jatuh_tempo'] != null
                  ? DateTime.parse(t['jatuh_tempo']).toLocal()
                  : null;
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
              final dateStr = jatuhTempo != null
                  ? '${jatuhTempo.day} ${months[jatuhTempo.month - 1]}'
                  : '';
              return Container(
                width: 180,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.onSurface.withValues(alpha: 0.04),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: emoji != null
                                ? Text(
                                    emoji,
                                    style: const TextStyle(fontSize: 14),
                                  )
                                : Icon(
                                    Icons.receipt_long_outlined,
                                    size: 14,
                                    color: color,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            nama,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Rp${_formatNumber(nominal.toInt())}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        if (dateStr.isNotEmpty)
                          Text(
                            dateStr,
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTransaksiTerbaru() {
    final transaksi = (_data!['transaksi_terbaru'] as List?) ?? [];
    if (transaksi.isEmpty) return const SizedBox.shrink();

    final items = transaksi.take(5).toList();

    Widget list = Column(
      children: items.map((t) {
        final tujuan = t['tujuan'] ?? '';
        final total = _parseDouble(t['total']);
        final kat = t['kategori'];
        final emoji = kat?['emoji'];
        final warna = kat?['warna'];
        final color = _parseColor(warna);
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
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
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: emoji != null
                      ? Text(emoji, style: const TextStyle(fontSize: 16))
                      : Icon(Icons.receipt_outlined, size: 16, color: color),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tujuan,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '-Rp${_formatNumber(total.toInt())}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Transaksi Terbaru',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        if (items.length > 4)
          SizedBox(height: 200, child: SingleChildScrollView(child: list))
        else
          list,
      ],
    );
  }

  void _showEditBatasHarian(double currentBatas) {
    final formatted = currentBatas > 0
        ? _formatNumber(currentBatas.toInt())
        : '';
    final controller = TextEditingController(text: formatted);
    // Place cursor at end
    controller.selection = TextSelection.fromPosition(
      TextPosition(offset: controller.text.length),
    );
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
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
                  'Atur Batas Harian',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    CurrencyTextInputFormatter.currency(
                      locale: 'id',
                      decimalDigits: 0,
                      symbol: '',
                    ),
                  ],
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    prefixText: 'Rp ',
                    prefixStyle: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                    hintText: '0',
                    hintStyle: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.outlineVariant,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceContainerLow,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (formKey.currentState?.validate() ?? false) {
                        final val =
                            double.tryParse(
                              controller.text.replaceAll('.', ''),
                            ) ??
                            0;
                        final success = await _repository.setBatasHarian(val);
                        if (mounted) {
                          Navigator.pop(ctx);
                          if (success) {
                            toastification.show(
                              context: context,
                              type: ToastificationType.success,
                              style: ToastificationStyle.flat,
                              title: const Text('Berhasil'),
                              description: const Text(
                                'Batas harian diperbarui',
                              ),
                              alignment: Alignment.topCenter,
                              autoCloseDuration: const Duration(seconds: 3),
                              borderRadius: BorderRadius.circular(12.0),
                              closeButton: const ToastCloseButton(
                                showType: CloseButtonShowType.none,
                              ),
                              dragToClose: true,
                            );
                            _loadDashboard();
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
        );
      },
    );
  }

  Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return AppColors.onSurfaceVariant;
    try {
      final h = hex.replaceFirst('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {
      return AppColors.onSurfaceVariant;
    }
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  String _formatNumber(int number) {
    if (number < 0) return '-${_formatNumber(-number)}';
    final str = number.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return buffer.toString();
  }
}
