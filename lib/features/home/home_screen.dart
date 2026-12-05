import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/purchases/purchases_bloc.dart';
import '../../core/models/app_user.dart';
import '../../core/models/purchase.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/push_screen.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import '../purchases/add_purchase_screen.dart';
import '../purchases/purchase_details_screen.dart';

/// Головний екран (ФВ-4): привітання, зведення та швидкий доступ
/// до основних функцій. Зведення береться зі стану PurchasesBloc.
class HomeScreen extends StatelessWidget {
  final VoidCallback onOpenPurchases;
  final VoidCallback onOpenWarranties;

  const HomeScreen({
    super.key,
    required this.onOpenPurchases,
    required this.onOpenWarranties,
  });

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
    ///watch стежить за змінами й перемальовує екран//////////
    final firstName = context.watch<AppUser>().firstName;
    final greeting = firstName.isEmpty ? 'Привіт' : 'Привіт, $firstName';

    return SafeArea(
      bottom: false,
      child: BlocBuilder<PurchasesBloc, PurchasesState>(
        builder: (context, state) {
          final expiring = state.expiringSoon;
          return ListView(
            children: [
              ScreenTitle(greeting),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SummaryCard(
                      title: Formatters.expiringSummary(expiring.length),
                      subtitle: 'Усього покупок: ${state.items.length}',
                      onTap: onOpenWarranties,
                    ),
                    const SizedBox(height: AppSpacing.medium),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: 'Додати покупку',
                            onPressed: () => _openAddPurchase(context),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.small),
                        Expanded(
                          child: SecondaryButton(
                            label: 'Мої покупки',
                            onPressed: onOpenPurchases,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.large),
                    const Text(
                      'Скоро закінчується',
                      style: TextStyle(
                        fontSize: 16,
                        height: 24 / 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.small),
                  ],
                ),
              ),
              if (state.status == PurchasesStatus.loading)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.large),
                  child: Center(child: CircularProgressIndicator()),
                ),
              for (final purchase in expiring)
                PurchaseListTile(
                  title: purchase.name,
                  subtitle: 'Гарантія до ${purchase.warrantyUntil}',
                  trailing: purchase.remaining,
                  trailingColor: purchase.status.color,
                  onTap: () => _openDetails(context, purchase),
                ),
            ],
          );
        },
      ),
    );
  }
}
