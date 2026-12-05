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

/// Деталі покупки з фото чека (ФВ-7) і діалогом видалення (ФВ-9).
/// Приймає лише id: актуальну покупку екран бере зі стану PurchasesBloc,
/// тому після редагування дані на ньому оновлюються самі.
class PurchaseDetailsScreen extends StatelessWidget {
  final String purchaseId;

  const PurchaseDetailsScreen({super.key, required this.purchaseId});

  void _openEdit(BuildContext context, Purchase purchase) {
    pushScreen<void>(
      context,
      name: AppRoutes.addPurchase,
      builder: (context) => AddPurchaseScreen(purchase: purchase),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHighest,
        title: const Text('Видалити покупку?'),
        content: const Text('Покупку і фото чека буде видалено назавжди.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<PurchasesBloc>().add(PurchaseDeleted(purchaseId));
      ScaffoldMessenger.of(context).showMessage('Покупку видалено');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PurchasesBloc, PurchasesState>(
      builder: (context, state) {
        final purchase = state.byId(purchaseId);
        // Покупку щойно видалено: екран закривається.
        if (purchase == null) {
          return const Scaffold();
        }
        return _buildDetails(context, purchase);
      },
    );
  }

  Widget _buildDetails(BuildContext context, Purchase purchase) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Покупка'),
        actions: [
          IconButton(
            tooltip: 'Редагувати',
            color: AppColors.onSurfaceVariant,
            icon: const Icon(Icons.edit),
            onPressed: () => _openEdit(context, purchase),
          ),
          IconButton(
            tooltip: 'Видалити',
            color: AppColors.onSurfaceVariant,
            icon: const Icon(Icons.delete),
            onPressed: () => _confirmDelete(context),
          ),
          const SizedBox(width: AppSpacing.xSmall),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.small,
            AppSpacing.medium,
            AppSpacing.large,
          ),
          children: [
            _ReceiptView(purchase: purchase),
            const SizedBox(height: AppSpacing.medium),
            Text(
              purchase.name,
              style: const TextStyle(
                fontSize: 22,
                height: 28 / 22,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            InfoRow(label: 'Магазин', value: purchase.store),
            InfoRow(label: 'Дата покупки', value: purchase.purchaseDate),
            InfoRow(label: 'Ціна', value: purchase.price),
            InfoRow(
              label: 'Гарантія',
              value: '${purchase.warrantyMonths} міс.',
            ),
            InfoRow(
              label: 'Діє до',
              value: purchase.warrantyUntil,
              highlight: true,
            ),
            InfoRow(
              label: 'Нотатки',
              value: purchase.notes.isEmpty ? '—' : purchase.notes,
            ),
          ],
        ),
      ),
    );
  }
}

/// Фото чека (ФВ-10): завантажується з Supabase Storage за посиланням,
/// натискання відкриває його на весь екран. Без фото – заглушка.
class _ReceiptView extends StatelessWidget {
  final Purchase purchase;

  const _ReceiptView({required this.purchase});

  void _openFullScreen(BuildContext context, String url) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Фото чека'),
          ),
          // InteractiveViewer дозволяє збільшувати чек двома пальцями.
          body: Center(child: InteractiveViewer(child: Image.network(url))),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = purchase.receiptUrl;
    return Material(
      color: AppColors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: url == null ? null : () => _openFullScreen(context, url),
        child: SizedBox(
          height: 200,
          child: url == null
              ? const _ReceiptPlaceholder()
              : Image.network(
                  url,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) => progress == null
                      ? child
                      : const Center(child: CircularProgressIndicator()),
                  errorBuilder: (context, error, stackTrace) =>
                      const _ReceiptPlaceholder(),
                ),
        ),
      ),
    );
  }
}

class _ReceiptPlaceholder extends StatelessWidget {
  const _ReceiptPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.image, size: 40, color: AppColors.onSurfaceVariant),
        SizedBox(height: AppSpacing.small),
        Text(
          'Фото чека відсутнє',
          style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
        ),
      ],
    );
  }
}
