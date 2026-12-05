import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../../blocs/profile/profile_cubit.dart';
import '../../blocs/purchases/purchases_bloc.dart';
import '../models/app_user.dart';
import '../repositories/purchase_repository.dart';
import '../repositories/storage_repository.dart';

/// Відкриває екран і передає йому ті самі PurchasesBloc, ProfileCubit,
/// репозиторії та поточного користувача, що працюють на екрані-відправнику.
/// Нові маршрути навігатора не є нащадками віджетів, які їх відкрили, тому без
/// цього context.read на новому екрані нічого б не знайшов (див. .value).
/// Блоки створення й редагування покупки екран форми створює сам
/// із цих репозиторіїв.
Future<T?> pushScreen<T>(
  BuildContext context, {
  required String name,
  required WidgetBuilder builder,
}) {
  final purchasesBloc = context.read<PurchasesBloc>();
  final profileCubit = context.read<ProfileCubit>();
  final purchaseRepository = context.read<PurchaseRepository>();
  final storageRepository = context.read<StorageRepository>();
  final user = context.read<AppUser>();
  return Navigator.of(context).push<T>(
    MaterialPageRoute<T>(
      settings: RouteSettings(name: name),
      builder: (_) => MultiRepositoryProvider(
        providers: [
          RepositoryProvider<PurchaseRepository>.value(
            value: purchaseRepository,
          ),
          RepositoryProvider<StorageRepository>.value(value: storageRepository),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<PurchasesBloc>.value(value: purchasesBloc),
            BlocProvider<ProfileCubit>.value(value: profileCubit),
          ],
          child: Provider<AppUser>.value(
            value: user,
            child: Builder(builder: builder),
          ),
        ),
      ),
    ),
  );
}
