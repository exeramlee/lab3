import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/purchases/purchases_bloc.dart';
import '../../blocs/settings/settings_cubit.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/push_screen.dart';
import '../../core/services/reminder_service.dart';
import '../purchases/purchase_details_screen.dart';

/// Невидимий віджет: щоразу, коли змінюється список покупок або перемикач
/// «Нагадувати за 30 днів», перепланує сповіщення, а натискання на
/// сповіщення відкриває деталі покупки.
class ReminderSync extends StatefulWidget {
  final Widget child;

  const ReminderSync({super.key, required this.child});

  @override
  State<ReminderSync> createState() => _ReminderSyncState();
}

class _ReminderSyncState extends State<ReminderSync> {
  StreamSubscription<String>? _taps;

  @override
  void initState() {
    super.initState();
    final service = context.read<ReminderService>();
    _taps = service.taps.listen(_openDetails);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    _taps?.cancel();
    super.dispose();
  }

  void _openDetails(String purchaseId) {
    if (!mounted) {
      return;
    }
    pushScreen<void>(
      context,
      name: AppRoutes.purchaseDetails,
      builder: (context) => PurchaseDetailsScreen(purchaseId: purchaseId),
    );
  }

  void _sync() {
    if (!mounted) {
      return;
    }
    final purchases = context.read<PurchasesBloc>().state;
    unawaited(
      context
          .read<ReminderService>()
          .sync(
            enabled: context.read<SettingsCubit>().state.remindersEnabled,
            purchases: purchases.items,
          )
          .catchError((Object _) {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<PurchasesBloc, PurchasesState>(
          listenWhen: (previous, current) => previous.items != current.items,
          listener: (context, state) => _sync(),
        ),
        BlocListener<SettingsCubit, SettingsState>(
          listenWhen: (previous, current) =>
              previous.remindersEnabled != current.remindersEnabled,
          listener: (context, state) => _sync(),
        ),
      ],
      child: widget.child,
    );
  }
}
