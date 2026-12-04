import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/purchases/purchases_bloc.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/services/analytics_service.dart';
import '../../core/widgets/widgets.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../purchases/purchases_screen.dart';
import '../warranties/warranties_screen.dart';

/// Основний каркас після входу: нижня панель навігації з чотирма вкладками.
/// Вкладки тримаються в [IndexedStack], тому їхній стан не губиться
/// під час перемикання.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const int _homeTab = 0;
  static const int _purchasesTab = 1;
  static const int _warrantiesTab = 2;

  /// Вкладки не є маршрутами навігатора, тому їхні перегляди реєструються
  /// в аналітиці окремо.
  static const List<String> _tabScreenNames = [
    AppRoutes.home,
    AppRoutes.purchases,
    AppRoutes.warranties,
    AppRoutes.profile,
  ];

  int _currentIndex = _homeTab;

  @override
  void initState() {
    super.initState();
    _logTabView(_homeTab);
  }

  void _logTabView(int index) {
    unawaited(
      context.read<AnalyticsService>().logScreen(_tabScreenNames[index]),
    );
  }

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
    _logTabView(index);
  }

  @override
  Widget build(BuildContext context) {
    // Помилки збереження покупок, де б вони не виникли, показуємо тут.
    return BlocListener<PurchasesBloc, PurchasesState>(
      listenWhen: (previous, current) =>
          current.error != null && previous.error != current.error,
      listener: (context, state) =>
          ScaffoldMessenger.of(context).showMessage(state.error!),
      child: _buildScaffold(),
    );
  }

  Widget _buildScaffold() {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            onOpenPurchases: () => _selectTab(_purchasesTab),
            onOpenWarranties: () => _selectTab(_warrantiesTab),
          ),
          const PurchasesScreen(),
          const WarrantiesScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Головна'),
          NavigationDestination(
            icon: Icon(Icons.shopping_cart),
            label: 'Покупки',
          ),
          NavigationDestination(
            icon: Icon(Icons.verified_user),
            label: 'Гарантії',
          ),
          NavigationDestination(icon: Icon(Icons.person), label: 'Профіль'),
        ],
      ),
    );
  }
}
