import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/purchases/purchases_bloc.dart';
import '../../core/models/purchase.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/push_screen.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import 'add_purchase_screen.dart';
import 'purchase_details_screen.dart';

/// Список покупок із пошуком, фільтрами та сортуванням (ФВ-5).
/// Екран нічого не обчислює сам: події йдуть у PurchasesBloc, а список
/// будується зі стану [PurchasesState.visible].
class PurchasesScreen extends StatelessWidget {
  const PurchasesScreen({super.key});

  void _openAddPurchase(BuildContext context) {
    pushScreen<void>(
      context,
      name: AppRoutes.addPurchase,
      builder: (context) => const AddPurchaseScreen(),
    );
  }

  void _openDetails(BuildContext context, Purchase purchase) {
    pushScreen<void>(
      context,
      name: AppRoutes.purchaseDetails,
      builder: (context) => PurchaseDetailsScreen(purchaseId: purchase.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ScreenTitle('Мої покупки'),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
              ),
              child: _buildSearchField(context),
            ),
            const SizedBox(height: AppSpacing.medium),
            const _FilterBar(),
            const SizedBox(height: AppSpacing.xSmall),
            Expanded(child: _buildList(context)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Додати покупку',
        onPressed: () => _openAddPurchase(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildList(BuildContext context) {
    return BlocBuilder<PurchasesBloc, PurchasesState>(
      builder: (context, state) {
        switch (state.status) {
          case PurchasesStatus.initial:
          case PurchasesStatus.loading:
            return const Center(child: CircularProgressIndicator());
          case PurchasesStatus.failure:
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.error ?? 'Помилка завантаження',
                    style: const TextStyle(color: AppColors.onSurfaceVariant),
                  ),
                  TextButton(
                    onPressed: () => context.read<PurchasesBloc>().add(
                      const PurchasesStarted(),
                    ),
                    child: const Text('Повторити'),
                  ),
                ],
              ),
            );
          case PurchasesStatus.loaded:
            final purchases = state.visible;
            // CustomScrollView + SliverList: ліниве створення елементів.
            // Потягніть список вниз, щоб оновити його зі сховища.
            return RefreshIndicator(
              onRefresh: () async {
                final bloc = context.read<PurchasesBloc>()
                  ..add(const PurchasesStarted());
                await bloc.stream.firstWhere(
                  (s) => s.status != PurchasesStatus.loading,
                );
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (purchases.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(
                          'Нічого не знайдено',
                          style: TextStyle(color: AppColors.onSurfaceVariant),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.only(bottom: 88),
                      sliver: SliverList.builder(
                        itemCount: purchases.length,
                        itemBuilder: (context, index) {
                          final purchase = purchases[index];
                          return PurchaseListTile(
                            title: purchase.name,
                            subtitle:
                                '${purchase.store} · '
                                '${purchase.purchaseDate} · ${purchase.price}',
                            trailing: purchase.status.label,
                            trailingColor: purchase.status.color,
                            onTap: () => _openDetails(context, purchase),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
        }
      },
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return TextField(
      onChanged: (value) =>
          context.read<PurchasesBloc>().add(PurchasesQueryChanged(value)),
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 16, color: AppColors.onSurface),
      decoration: InputDecoration(
        hintText: 'Пошук',
        hintStyle: const TextStyle(color: AppColors.onSurfaceVariant),
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: AppSpacing.small),
          child: Icon(Icons.search, color: AppColors.onSurfaceVariant),
        ),
        filled: true,
        fillColor: AppColors.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: _searchBorder,
        enabledBorder: _searchBorder,
        focusedBorder: _searchBorder,
      ),
    );
  }

  static final OutlineInputBorder _searchBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(28),
    borderSide: BorderSide.none,
  );
}

/// Чіпи фільтра та меню сортування. Вибір зберігається в SharedPreferences
/// (через PurchasesBloc) і відновлюється після перезапуску.
class _FilterBar extends StatelessWidget {
  const _FilterBar();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PurchasesBloc, PurchasesState>(
      buildWhen: (previous, current) =>
          previous.filter != current.filter || previous.sort != current.sort,
      builder: (context, state) {
        return Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(left: AppSpacing.medium),
                child: Row(
                  children: [
                    for (final filter in PurchaseFilter.values) ...[
                      ChoiceChip(
                        label: Text(filter.label),
                        selected: state.filter == filter,
                        showCheckmark: false,
                        selectedColor: AppColors.secondaryContainer,
                        backgroundColor: AppColors.surface,
                        side: BorderSide(
                          color: state.filter == filter
                              ? Colors.transparent
                              : AppColors.outlineVariant,
                        ),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: state.filter == filter
                              ? AppColors.onSecondaryContainer
                              : AppColors.onSurfaceVariant,
                        ),
                        onSelected: (_) => context.read<PurchasesBloc>().add(
                          PurchasesFilterChanged(filter),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.small),
                    ],
                  ],
                ),
              ),
            ),
            PopupMenuButton<PurchaseSort>(
              tooltip: 'Сортування',
              icon: const Icon(Icons.sort, color: AppColors.onSurfaceVariant),
              initialValue: state.sort,
              onSelected: (sort) =>
                  context.read<PurchasesBloc>().add(PurchasesSortChanged(sort)),
              itemBuilder: (context) => [
                for (final sort in PurchaseSort.values)
                  PopupMenuItem(value: sort, child: Text(sort.label)),
              ],
            ),
          ],
        );
      },
    );
  }
}
