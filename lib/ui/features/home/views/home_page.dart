import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../auth/views/login_page.dart';
import '../../bills/views/bills_page.dart';
import '../../dashboard/views/dashboard_page.dart';
import '../../hutang/views/hutang_page.dart';
import '../../profile/views/profile_page.dart';
import '../../transactions/views/transactions_page.dart';
import '../view_models/home_view_model.dart';

class HomePage extends StatefulWidget {
  final int initialTab;
  const HomePage({super.key, this.initialTab = 0});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _viewModel = HomeViewModel();
  late int _currentNavIndex;

  @override
  void initState() {
    super.initState();
    _currentNavIndex = widget.initialTab;
    _viewModel.addListener(_onViewModelChanged);
    _viewModel.loadProfile();
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    super.dispose();
  }

  void _onViewModelChanged() {
    if (_viewModel.sessionExpired) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
      return;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      body: SafeArea(
        child: _viewModel.isLoading
            ? const Center(child: CircularProgressIndicator())
            : SizedBox.expand(child: _buildBody()),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentNavIndex,
        userInitial: _viewModel.user?.name.isNotEmpty == true
            ? _viewModel.user!.name[0].toUpperCase()
            : null,
        onTap: (index) {
          setState(() => _currentNavIndex = index);
        },
      ),
    );
  }

  Widget _buildBody() {
    switch (_currentNavIndex) {
      case 0:
        return DashboardPage(userName: _viewModel.user?.name);
      case 1:
        return const TransactionsPage();
      case 2:
        return const BillsPage();
      case 3:
        return ProfilePage(user: _viewModel.user);
      case 4:
        return const HutangPage();
      default:
        return _buildHomeContent();
    }
  }

  Widget _buildHomeContent() {
    final user = _viewModel.user;
    if (user == null) {
      return const Center(child: Text('Gagal memuat profil'));
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 32),
          Text(
            'Halo,',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            user.name,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.02 * 28,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            user.email,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

}
