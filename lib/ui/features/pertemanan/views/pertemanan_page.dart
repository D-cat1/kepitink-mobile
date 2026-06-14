import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/models/pertemanan_model.dart';
import '../../../../data/repositories/pertemanan_repository.dart';
import '../../../core/theme/app_colors.dart';

class PertemananPage extends StatefulWidget {
  const PertemananPage({super.key});

  @override
  State<PertemananPage> createState() => _PertemananPageState();
}

class _PertemananPageState extends State<PertemananPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _repository = PertemananRepository();
  int _refreshKey = 0;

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

  void _refresh() {
    setState(() => _refreshKey++);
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
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.onSurface,
          ),
        ),
        title: const Text(
          'Pertemanan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurface,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              onPressed: _showAddFriendSheet,
              icon: const Icon(
                Icons.person_add_alt_1_rounded,
                color: AppColors.onSurface,
                size: 22,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _buildTabBar(),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _TemanListTab(
                  key: ValueKey('teman_$_refreshKey'),
                  repository: _repository,
                  onRefresh: _refresh,
                ),
                _PermintaanMasukTab(
                  key: ValueKey('masuk_$_refreshKey'),
                  repository: _repository,
                  onRefresh: _refresh,
                ),
                _PermintaanTerkirimTab(
                  key: ValueKey('terkirim_$_refreshKey'),
                  repository: _repository,
                  onRefresh: _refresh,
                ),
              ],
            ),
          ),
        ],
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
          Tab(height: 34, child: Text('Teman')),
          Tab(height: 34, child: Text('Masuk')),
          Tab(height: 34, child: Text('Terkirim')),
        ],
      ),
    );
  }

  void _showAddFriendSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return _AddFriendSheet(
          repository: _repository,
          onSuccess: () {
            Navigator.pop(ctx);
            _refresh();
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// Tab 1: Daftar Teman (Accepted)
// ─────────────────────────────────────────────
class _TemanListTab extends StatefulWidget {
  final PertemananRepository repository;
  final VoidCallback onRefresh;

  const _TemanListTab({
    super.key,
    required this.repository,
    required this.onRefresh,
  });

  @override
  State<_TemanListTab> createState() => _TemanListTabState();
}

class _TemanListTabState extends State<_TemanListTab> {
  List<PertemananModel> _friends = [];
  bool _isLoading = true;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({String? query}) async {
    setState(() => _isLoading = true);
    final data = await widget.repository.getTemanList(cari: query);
    if (mounted) {
      setState(() {
        _friends = data;
        _isLoading = false;
      });
    }
  }

  void _onSearch(String value) {
    _load(query: value.trim().isEmpty ? null : value.trim());
  }

  void _confirmRemove(PertemananModel friend) async {
    final friendName = friend.teman?.name ?? friend.user?.name ?? 'Teman';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Hapus Teman'),
        content: Text('Yakin ingin menghapus "$friendName" dari daftar teman?'),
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
      final success = await widget.repository.hapusPertemanan(friend.id);
      if (mounted) {
        if (success) {
          setState(() => _friends.removeWhere((e) => e.id == friend.id));
          _showToast(
            'Berhasil',
            '"$friendName" dihapus dari teman',
            ToastificationType.success,
          );
        } else {
          _showToast(
            'Gagal',
            'Gagal menghapus teman',
            ToastificationType.error,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearch,
            style: const TextStyle(fontSize: 14, color: AppColors.onSurface),
            decoration: InputDecoration(
              hintText: 'Cari teman...',
              hintStyle: TextStyle(
                fontSize: 14,
                color: AppColors.onSurfaceVariant,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppColors.onSurfaceVariant,
                size: 20,
              ),
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // List
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _friends.isEmpty
              ? _buildEmpty(Icons.people_outline_rounded, 'Belum ada teman')
              : RefreshIndicator(
                  onRefresh: () => _load(),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 4,
                    ),
                    itemCount: _friends.length,
                    separatorBuilder: (context2, index2) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final friend = _friends[index];
                      final user = friend.teman ?? friend.user;
                      return _buildFriendCard(
                        name: user?.name ?? '-',
                        email: user?.email ?? '-',
                        trailing: IconButton(
                          onPressed: () => _confirmRemove(friend),
                          icon: Icon(
                            Icons.person_remove_outlined,
                            size: 18,
                            color: AppColors.error,
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  void _showToast(String title, String desc, ToastificationType type) {
    toastification.show(
      context: context,
      type: type,
      style: ToastificationStyle.flat,
      title: Text(title),
      description: Text(desc),
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 3),
      borderRadius: BorderRadius.circular(12.0),
      closeButton: const ToastCloseButton(showType: CloseButtonShowType.none),
      dragToClose: true,
    );
  }
}

// ─────────────────────────────────────────────
// Tab 2: Permintaan Masuk (Pending In)
// ─────────────────────────────────────────────
class _PermintaanMasukTab extends StatefulWidget {
  final PertemananRepository repository;
  final VoidCallback onRefresh;

  const _PermintaanMasukTab({
    super.key,
    required this.repository,
    required this.onRefresh,
  });

  @override
  State<_PermintaanMasukTab> createState() => _PermintaanMasukTabState();
}

class _PermintaanMasukTabState extends State<_PermintaanMasukTab> {
  List<PertemananModel> _requests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final data = await widget.repository.getPermintaanMasuk();
    if (mounted) {
      setState(() {
        _requests = data;
        _isLoading = false;
      });
    }
  }

  void _terima(PertemananModel request) async {
    final name = request.user?.name ?? 'User';
    final success = await widget.repository.terimaPermintaan(request.id);
    if (mounted) {
      if (success) {
        setState(() => _requests.removeWhere((e) => e.id == request.id));
        _showToast(
          'Berhasil',
          'Permintaan dari "$name" diterima',
          ToastificationType.success,
        );
        widget.onRefresh();
      } else {
        _showToast(
          'Gagal',
          'Gagal menerima permintaan',
          ToastificationType.error,
        );
      }
    }
  }

  void _tolak(PertemananModel request) async {
    final name = request.user?.name ?? 'User';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Tolak Permintaan'),
        content: Text('Tolak permintaan pertemanan dari "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await widget.repository.hapusPertemanan(request.id);
      if (mounted) {
        if (success) {
          setState(() => _requests.removeWhere((e) => e.id == request.id));
          _showToast(
            'Berhasil',
            'Permintaan dari "$name" ditolak',
            ToastificationType.success,
          );
        } else {
          _showToast(
            'Gagal',
            'Gagal menolak permintaan',
            ToastificationType.error,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_requests.isEmpty) {
      return _buildEmpty(
        Icons.mark_email_unread_outlined,
        'Tidak ada permintaan masuk',
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        itemCount: _requests.length,
        separatorBuilder: (context2, index2) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final request = _requests[index];
          final user = request.user;
          return _buildFriendCard(
            name: user?.name ?? '-',
            email: user?.email ?? '-',
            statusWidget: _buildStatusChip('Menunggu', const Color(0xFFF57C00)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ActionButton(
                  icon: Icons.check_rounded,
                  color: const Color(0xFF2E7D32),
                  onTap: () => _terima(request),
                ),
                const SizedBox(width: 6),
                _ActionButton(
                  icon: Icons.close_rounded,
                  color: AppColors.error,
                  onTap: () => _tolak(request),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showToast(String title, String desc, ToastificationType type) {
    toastification.show(
      context: context,
      type: type,
      style: ToastificationStyle.flat,
      title: Text(title),
      description: Text(desc),
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 3),
      borderRadius: BorderRadius.circular(12.0),
      closeButton: const ToastCloseButton(showType: CloseButtonShowType.none),
      dragToClose: true,
    );
  }
}

// ─────────────────────────────────────────────
// Tab 3: Permintaan Terkirim (Pending Out)
// ─────────────────────────────────────────────
class _PermintaanTerkirimTab extends StatefulWidget {
  final PertemananRepository repository;
  final VoidCallback onRefresh;

  const _PermintaanTerkirimTab({
    super.key,
    required this.repository,
    required this.onRefresh,
  });

  @override
  State<_PermintaanTerkirimTab> createState() => _PermintaanTerkirimTabState();
}

class _PermintaanTerkirimTabState extends State<_PermintaanTerkirimTab> {
  List<PertemananModel> _requests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final data = await widget.repository.getPermintaanTerkirim();
    if (mounted) {
      setState(() {
        _requests = data;
        _isLoading = false;
      });
    }
  }

  void _cancelRequest(PertemananModel request) async {
    final name = request.teman?.name ?? 'User';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Batalkan Permintaan'),
        content: Text('Batalkan permintaan pertemanan ke "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await widget.repository.hapusPertemanan(request.id);
      if (mounted) {
        if (success) {
          setState(() => _requests.removeWhere((e) => e.id == request.id));
          _showToast(
            'Berhasil',
            'Permintaan ke "$name" dibatalkan',
            ToastificationType.success,
          );
        } else {
          _showToast(
            'Gagal',
            'Gagal membatalkan permintaan',
            ToastificationType.error,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_requests.isEmpty) {
      return _buildEmpty(Icons.send_outlined, 'Tidak ada permintaan terkirim');
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        itemCount: _requests.length,
        separatorBuilder: (context2, index2) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final request = _requests[index];
          final user = request.teman;
          return _buildFriendCard(
            name: user?.name ?? '-',
            email: user?.email ?? '-',
            statusWidget: _buildStatusChip('Menunggu', const Color(0xFFF57C00)),
            trailing: _ActionButton(
              icon: Icons.close_rounded,
              color: AppColors.error,
              onTap: () => _cancelRequest(request),
            ),
          );
        },
      ),
    );
  }

  void _showToast(String title, String desc, ToastificationType type) {
    toastification.show(
      context: context,
      type: type,
      style: ToastificationStyle.flat,
      title: Text(title),
      description: Text(desc),
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 3),
      borderRadius: BorderRadius.circular(12.0),
      closeButton: const ToastCloseButton(showType: CloseButtonShowType.none),
      dragToClose: true,
    );
  }
}

// ─────────────────────────────────────────────
// Bottom Sheet: Tambah Teman (Search by email)
// ─────────────────────────────────────────────
class _AddFriendSheet extends StatefulWidget {
  final PertemananRepository repository;
  final VoidCallback onSuccess;

  const _AddFriendSheet({required this.repository, required this.onSuccess});

  @override
  State<_AddFriendSheet> createState() => _AddFriendSheetState();
}

class _AddFriendSheetState extends State<_AddFriendSheet> {
  final _emailController = TextEditingController();
  bool _isSearching = false;
  bool _isSending = false;
  SearchUserResponse? _searchResult;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _search() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) return;

    setState(() {
      _isSearching = true;
      _searchResult = null;
      _errorMessage = null;
    });

    try {
      final result = await widget.repository.cariUser(email);
      if (mounted) {
        setState(() {
          _searchResult = result;
          _isSearching = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isSearching = false;
        });
      }
    }
  }

  void _sendRequest() async {
    if (_searchResult == null || _isSending) return;

    setState(() => _isSending = true);

    try {
      final success = await widget.repository.kirimPermintaan(
        _searchResult!.user.email,
      );
      if (mounted) {
        if (success) {
          toastification.show(
            context: context,
            type: ToastificationType.success,
            style: ToastificationStyle.flat,
            title: const Text('Berhasil'),
            description: Text(
              'Permintaan terkirim ke "${_searchResult!.user.name}"',
            ),
            alignment: Alignment.topCenter,
            autoCloseDuration: const Duration(seconds: 3),
            borderRadius: BorderRadius.circular(12.0),
            closeButton: const ToastCloseButton(
              showType: CloseButtonShowType.none,
            ),
            dragToClose: true,
          );
          widget.onSuccess();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        toastification.show(
          context: context,
          type: ToastificationType.error,
          style: ToastificationStyle.flat,
          title: const Text('Gagal'),
          description: Text(e.toString().replaceFirst('Exception: ', '')),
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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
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
          // Title
          const Text(
            'Tambah Teman',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Cari pengguna berdasarkan email',
            style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          // Search field
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Masukkan email...',
                    hintStyle: TextStyle(
                      fontSize: 14,
                      color: AppColors.outlineVariant,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceContainerLow,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (_) => _search(),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _isSearching ? null : _search,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.onSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: _isSearching
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                ),
              ),
            ],
          ),
          // Search result
          if (_isSearching) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
          ] else if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.errorContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (_searchResult != null) ...[
            const SizedBox(height: 16),
            _buildSearchResultCard(),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSearchResultCard() {
    final result = _searchResult!;
    final user = result.user;
    final initial = user.name.isNotEmpty ? user.name[0].toUpperCase() : '?';

    String? statusLabel;
    Color? statusColor;

    if (result.friendshipStatus == 'accepted') {
      statusLabel = 'Sudah berteman';
      statusColor = const Color(0xFF2E7D32);
    } else if (result.friendshipStatus == 'pending') {
      statusLabel = 'Menunggu konfirmasi';
      statusColor = const Color(0xFFF57C00);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.onSurface.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (statusLabel != null) ...[
                  const SizedBox(height: 6),
                  _buildStatusChip(statusLabel, statusColor!),
                ],
              ],
            ),
          ),
          // Action
          if (result.canSendRequest)
            GestureDetector(
              onTap: _isSending ? null : _sendRequest,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: _isSending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Tambah',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Shared widgets
// ─────────────────────────────────────────────

Widget _buildFriendCard({
  required String name,
  required String email,
  Widget? statusWidget,
  Widget? trailing,
}) {
  final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    decoration: BoxDecoration(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.onSurface.withValues(alpha: 0.04)),
    ),
    child: Row(
      children: [
        // Avatar
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Center(
            child: Text(
              initial,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Info
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      email,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (statusWidget != null) ...[
                    const SizedBox(width: 8),
                    statusWidget,
                  ],
                ],
              ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing],
      ],
    ),
  );
}

Widget _buildStatusChip(String label, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: color,
      ),
    ),
  );
}

Widget _buildEmpty(IconData icon, String message) {
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 48, color: AppColors.outlineVariant),
        const SizedBox(height: 12),
        Text(
          message,
          style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
        ),
      ],
    ),
  );
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Center(child: Icon(icon, size: 18, color: color)),
      ),
    );
  }
}
