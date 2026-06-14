import 'package:flutter/material.dart';
import '../../../../data/models/notifikasi_model.dart';
import '../../../../data/repositories/notifikasi_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/views/home_page.dart';
import '../../pertemanan/views/pertemanan_page.dart';

class NotifikasiPage extends StatefulWidget {
  const NotifikasiPage({super.key});

  @override
  State<NotifikasiPage> createState() => _NotifikasiPageState();
}

class _NotifikasiPageState extends State<NotifikasiPage> {
  final _repository = NotifikasiRepository();
  final _scrollController = ScrollController();

  List<NotifikasiModel> _notifications = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 1;
  static const _limit = 15;

  // Filter state
  String _selectedFilter = 'semua';
  static const _filters = {
    'semua': 'Semua',
    'belum_dibaca': 'Belum Dibaca',
    'dibaca': 'Sudah Dibaca',
  };

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore) {
      _loadMore();
    }
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _currentPage = 1;
    });

    try {
      final data = await _repository.getNotifikasi(
        page: 1,
        limit: _limit,
        filter: _selectedFilter,
      );
      if (mounted) {
        setState(() {
          _notifications = data;
          _isLoading = false;
          _hasMore = data.length >= _limit;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) return;

    setState(() => _isLoadingMore = true);
    _currentPage++;

    try {
      final data = await _repository.getNotifikasi(
        page: _currentPage,
        limit: _limit,
        filter: _selectedFilter,
      );
      if (mounted) {
        setState(() {
          _notifications.addAll(data);
          _isLoadingMore = false;
          _hasMore = data.length >= _limit;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
          _currentPage--;
        });
      }
    }
  }

  Future<void> _markAsRead(NotifikasiModel notif) async {
    if (notif.sudahDibaca) return;

    final success = await _repository.markAsRead(notif.id);
    if (success && mounted) {
      setState(() {
        final index = _notifications.indexWhere((n) => n.id == notif.id);
        if (index != -1) {
          _notifications[index] = NotifikasiModel(
            id: notif.id,
            idUser: notif.idUser,
            judul: notif.judul,
            pesan: notif.pesan,
            tipe: notif.tipe,
            data: notif.data,
            dibacaAt: DateTime.now(),
            createdAt: notif.createdAt,
          );
        }
      });
    }
  }

  Future<void> _markAllAsRead() async {
    final success = await _repository.markAllAsRead();
    if (success && mounted) {
      _loadNotifications();
    }
  }

  void _onFilterChanged(String filter) {
    if (_selectedFilter == filter) return;
    setState(() {
      _selectedFilter = filter;
    });
    _loadNotifications();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, size: 20),
          color: AppColors.onSurface,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Notifikasi',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: AppColors.onSurface,
          ),
        ),
        centerTitle: true,
        actions: [
          if (_notifications.any((n) => !n.sudahDibaca))
            TextButton(
              onPressed: _markAllAsRead,
              child: Text(
                'Baca Semua',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          // Filter icon button
          _buildFilterButton(),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadNotifications,
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: _notifications.length + (_isLoadingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= _notifications.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      return _buildNotificationItem(_notifications[index]);
                    },
                  ),
                ),
    );
  }

  Widget _buildFilterButton() {
    final isFiltered = _selectedFilter != 'semua';
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: IconButton(
        onPressed: _showFilterSheet,
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              Icons.filter_list_rounded,
              size: 22,
              color: isFiltered ? AppColors.primary : AppColors.onSurfaceVariant,
            ),
            // Dot indicator ketika filter aktif
            if (isFiltered)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showFilterSheet() {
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Filter Notifikasi',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ..._filters.entries.map(
                (e) => ListTile(
                  leading: Icon(
                    _getFilterIcon(e.key),
                    size: 20,
                    color: _selectedFilter == e.key
                        ? AppColors.primary
                        : AppColors.onSurfaceVariant,
                  ),
                  title: Text(
                    e.value,
                    style: TextStyle(
                      fontWeight: _selectedFilter == e.key
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: _selectedFilter == e.key
                          ? AppColors.primary
                          : AppColors.onSurface,
                    ),
                  ),
                  trailing: _selectedFilter == e.key
                      ? Icon(Icons.check_rounded, color: AppColors.primary)
                      : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    _onFilterChanged(e.key);
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  IconData _getFilterIcon(String filter) {
    switch (filter) {
      case 'belum_dibaca':
        return Icons.mark_email_unread_outlined;
      case 'dibaca':
        return Icons.mark_email_read_outlined;
      default:
        return Icons.all_inbox_rounded;
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.notifications_off_outlined,
                size: 36,
                color: AppColors.outlineVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _selectedFilter == 'belum_dibaca'
                  ? 'Tidak ada notifikasi belum dibaca'
                  : _selectedFilter == 'dibaca'
                      ? 'Tidak ada notifikasi yang sudah dibaca'
                      : 'Belum ada notifikasi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _selectedFilter != 'semua'
                  ? 'Coba ubah filter untuk melihat notifikasi lain'
                  : 'Notifikasi baru akan muncul di sini',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationItem(NotifikasiModel notif) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => _onNotificationTap(notif),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: notif.sudahDibaca
                ? AppColors.surfaceContainerLowest
                : AppColors.secondary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: notif.sudahDibaca
                  ? AppColors.onSurface.withValues(alpha: 0.04)
                  : AppColors.secondary.withValues(alpha: 0.15),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon berdasarkan tipe
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _getTypeColor(notif.tipe).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getTypeIcon(notif.tipe),
                  size: 20,
                  color: _getTypeColor(notif.tipe),
                ),
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notif.judul,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: notif.sudahDibaca
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        if (!notif.sudahDibaca)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notif.pesan,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatTimeAgo(notif.createdAt),
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onNotificationTap(NotifikasiModel notif) {
    _markAsRead(notif);

    // Navigasi berdasarkan tipe notifikasi
    switch (notif.tipe) {
      case 'hutang':
        // HutangPage ada di tab index 4 dalam HomePage
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const HomePage(initialTab: 4),
          ),
        );
        break;
      case 'pertemanan':
        // PertemananPage adalah Scaffold standalone
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const PertemananPage(),
          ),
        );
        break;
      case 'tagihan':
        // BillsPage ada di tab index 2 dalam HomePage
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const HomePage(initialTab: 2),
          ),
        );
        break;
      default:
        // Tipe lain: tetap di halaman notifikasi
        break;
    }
  }

  IconData _getTypeIcon(String tipe) {
    switch (tipe) {
      case 'pertemanan':
        return Icons.people_rounded;
      case 'hutang':
        return Icons.receipt_long_rounded;
      case 'tagihan':
        return Icons.calendar_today_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color _getTypeColor(String tipe) {
    switch (tipe) {
      case 'pertemanan':
        return const Color(0xFF1565C0);
      case 'hutang':
        return AppColors.primary;
      case 'tagihan':
        return const Color(0xFF2E7D32);
      default:
        return AppColors.secondary;
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) {
      return 'Baru saja';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} jam lalu';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} hari lalu';
    } else if (diff.inDays < 30) {
      final weeks = (diff.inDays / 7).floor();
      return '$weeks minggu lalu';
    } else {
      final months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
      ];
      return '${dateTime.day} ${months[dateTime.month - 1]} ${dateTime.year}';
    }
  }
}
