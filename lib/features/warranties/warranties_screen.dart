import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/purchases/purchases_bloc.dart';
import '../../blocs/settings/settings_cubit.dart';
import '../../core/models/purchase.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/push_screen.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import '../purchases/purchase_details_screen.dart';

/// Гарантії та нагадування (ФВ-11). Перемикач нагадувань зберігається
/// в SharedPreferences через SettingsCubit.
class WarrantiesScreen extends StatelessWidget {
  const WarrantiesScreen({super.key});

  void _openDetails(BuildContext context, Purchase purchase) {
    pushScreen<void>(
      context,
      name: AppRoutes.purchaseDetails,
      builder: (context) => PurchaseDetailsScreen(purchaseId: purchase.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        children: [
          const ScreenTitle('Гарантії'),
          Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Нагадувати за 30 днів',
                    style: TextStyle(fontSize: 16, color: AppColors.onSurface),
                  ),
                ),
                BlocBuilder<SettingsCubit, SettingsState>(
                  buildWhen: (previous, current) =>
                      previous.remindersEnabled != current.remindersEnabled,
                  builder: (context, settings) => Switch(
                    value: settings.remindersEnabled,
                    onChanged: context
                        .read<SettingsCubit>()
                        .setRemindersEnabled,
                  ),
                ),
              ],
            ),
          ),
          BlocBuilder<PurchasesBloc, PurchasesState>(
            builder: (context, state) => Column(
              children: [
                for (final purchase in state.byWarrantyEnd)
                  PurchaseListTile(
                    title: purchase.name,
                    subtitle: purchase.status == WarrantyStatus.expired
                        ? 'Закінчилась ${purchase.warrantyUntil}'
                        : 'До ${purchase.warrantyUntil}',
                    trailing: purchase.remaining,
                    trailingColor: purchase.status.color,
                    onTap: () => _openDetails(context, purchase),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
