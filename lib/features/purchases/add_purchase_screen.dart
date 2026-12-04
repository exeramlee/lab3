import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../blocs/create_purchase/create_purchase_bloc.dart';
import '../../blocs/update_purchase/update_purchase_bloc.dart';
import '../../core/models/app_user.dart';
import '../../core/models/purchase.dart';
import '../../core/repositories/purchase_repository.dart';
import '../../core/repositories/storage_repository.dart';
import '../../core/services/analytics_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';

/// Форма додавання (ФВ-6) і редагування (ФВ-8) покупки.
/// Якщо передано [purchase] – форма відкривається в режимі редагування.
/// Збереження – це подія CreatePurchaseSubmitted або UpdatePurchaseSubmitted:
/// відповідний BLoC завантажує фото чека у Storage і записує покупку у
/// Firestore, а екран реагує на його стани (завантаження, помилка, успіх).
class AddPurchaseScreen extends StatelessWidget {
  final Purchase? purchase;

  const AddPurchaseScreen({super.key, this.purchase});

  @override
  Widget build(BuildContext context) {
    final userId = context.read<AppUser>().uid;
    // Блоки створюються ліниво: для форми потрібен лише один із двох.
    return MultiBlocProvider(
      providers: [
        BlocProvider<CreatePurchaseBloc>(
          create: (context) => CreatePurchaseBloc(
            purchases: context.read<PurchaseRepository>(),
            storage: context.read<StorageRepository>(),
            userId: userId,
          ),
        ),
        BlocProvider<UpdatePurchaseBloc>(
          create: (context) => UpdatePurchaseBloc(
            purchases: context.read<PurchaseRepository>(),
            storage: context.read<StorageRepository>(),
            userId: userId,
          ),
        ),
      ],
      // + MultiBlocListener слухає обидва BLoC: на успіху закриває екран, на помилці показує повідомлення.
      child: MultiBlocListener(
        listeners: [
          BlocListener<CreatePurchaseBloc, CreatePurchaseState>(
            listener: (context, state) => _onResult(
              context,
              success: state is PurchaseCreateSuccessState,
              error: state is PurchaseCreateErrorState ? state.message : null,
            ),
          ),
          BlocListener<UpdatePurchaseBloc, UpdatePurchaseState>(
            listener: (context, state) => _onResult(
              context,
              success: state is PurchaseUpdateSuccessState,
              error: state is PurchaseUpdateErrorState ? state.message : null,
            ),
          ),
        ],
        child: _PurchaseForm(purchase: purchase),
      ),
    );
  }

  void _onResult(
    BuildContext context, {
    required bool success,
    required String? error,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    if (error != null) {
      messenger.showMessage(error);
    } else if (success) {
      unawaited(
        context.read<AnalyticsService>().logEvent(
          AnalyticsEvents.purchaseSaved,
          parameters: {'mode': purchase == null ? 'add' : 'edit'},
        ),
      );
      messenger.showMessage(
        purchase == null ? 'Покупку додано' : 'Зміни збережено',
      );
      Navigator.of(context).pop();
    }
  }
}

class _PurchaseForm extends StatefulWidget {
  final Purchase? purchase;

  const _PurchaseForm({required this.purchase});

  @override
  State<_PurchaseForm> createState() => _PurchaseFormState();
}

class _PurchaseFormState extends State<_PurchaseForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _storeController;
  late final TextEditingController _dateController;
  late final TextEditingController _priceController;
  late final TextEditingController _warrantyController;
  late final TextEditingController _notesController;

  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  /// Нове фото чека, вибране користувачем (ще не завантажене у сховище).
  File? _newReceipt;

  /// Користувач прибрав поточне фото чека.
  bool _removeReceipt = false;

  bool get _isEditing => widget.purchase != null;

  @override
  void initState() {
    super.initState();
    final item = widget.purchase;
    _nameController = TextEditingController(text: item?.name);
    _storeController = TextEditingController(text: item?.store);
    _dateController = TextEditingController(text: item?.purchaseDate);
    _priceController = TextEditingController(
      text: item == null ? null : Formatters.price(item.amount).replaceAll(' ₴', ''),
    );
    _warrantyController = TextEditingController(
      text: item == null ? null : '${item.warrantyMonths}',
    );
    _notesController = TextEditingController(text: item?.notes);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _storeController.dispose();
    _dateController.dispose();
    _priceController.dispose();
    _warrantyController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final purchase = Purchase(
      id: widget.purchase?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      store: _storeController.text.trim(),
      purchasedAt: Formatters.parseDate(_dateController.text)!,
      amount: Formatters.parsePrice(_priceController.text)!,
      warrantyMonths: int.parse(_warrantyController.text.trim()),
      notes: _notesController.text.trim(),
      // Поточне фото лишається, доки BLoC не замінить або не видалить його.
      receiptUrl: widget.purchase?.receiptUrl,
      receiptPath: widget.purchase?.receiptPath,
    );

    // + Екран нічого не пише в базу сам: лише надсилає подію відповідному BLoC, далі він завантажить фото і запише покупку.
    if (_isEditing) {
      context.read<UpdatePurchaseBloc>().add(
        UpdatePurchaseSubmitted(
          purchase,
          newReceipt: _newReceipt,
          removeReceipt: _removeReceipt,
        ),
      );
    } else {
      context.read<CreatePurchaseBloc>().add(
        CreatePurchaseSubmitted(purchase, receipt: _newReceipt),
      );
    }
  }

  Future<void> _pickReceipt() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Зробити фото'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Вибрати з галереї'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) {
      return;
    }
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        // Стискаємо знімок: чек читається, а файл лишається невеликим.
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        setState(() {
          _newReceipt = File(picked.path);
          _removeReceipt = false;
        });
      }
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showMessage('Немає доступу до камери чи галереї');
      }
    }
  }

  void _clearReceipt() {
    setState(() {
      _newReceipt = null;
      _removeReceipt = true;
    });
  }

  /// Йде завантаження фото та запис у базу: кнопка блокується.
  bool _isSaving(BuildContext context) {
    return _isEditing
        ? context.watch<UpdatePurchaseBloc>().state is PurchaseUpdatingState
        : context.watch<CreatePurchaseBloc>().state is PurchaseCreatingState;
  }

  Widget _buildReceipt() {
    final newFile = _newReceipt;
    final currentUrl = _removeReceipt ? null : widget.purchase?.receiptUrl;
    final hasReceipt = newFile != null || currentUrl != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasReceipt) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 200,
              child: newFile != null
                  ? Image.file(newFile, fit: BoxFit.cover)
                  : Image.network(
                      currentUrl!,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) => progress ==
                              null
                          ? child
                          : const Center(child: CircularProgressIndicator()),
                      errorBuilder: (context, error, stackTrace) =>
                          const Center(child: Icon(Icons.broken_image)),
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.small),
        ],
        SecondaryButton(
          label: hasReceipt ? 'Замінити фото' : 'Додати фото',
          icon: Icons.photo_camera,
          onPressed: _pickReceipt,
        ),
        if (hasReceipt)
          TextButton(
            onPressed: _clearReceipt,
            child: const Text('Видалити фото'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Редагування' : 'Нова покупка'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidateMode,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.formHorizontal,
                    AppSpacing.small,
                    AppSpacing.formHorizontal,
                    AppSpacing.medium,
                  ),
                  children: [
                    AppTextField(
                      label: 'Назва товару',
                      controller: _nameController,
                      validator: (value) => Validators.required(
                        value,
                        message: 'Введіть назву товару',
                      ),
                    ),
                    const SizedBox(height: 20),
                    AppTextField(
                      label: 'Магазин',
                      controller: _storeController,
                      validator: (value) => Validators.required(
                        value,
                        message: 'Введіть назву магазину',
                      ),
                    ),
                    const SizedBox(height: 20),
                    AppTextField(
                      label: 'Дата покупки',
                      controller: _dateController,
                      helperText: 'ДД.ММ.РРРР',
                      keyboardType: TextInputType.datetime,
                      validator: Validators.purchaseDate,
                    ),
                    const SizedBox(height: 20),
                    AppTextField(
                      label: 'Ціна, ₴',
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: Validators.price,
                    ),
                    const SizedBox(height: 20),
                    AppTextField(
                      label: 'Гарантія, місяців',
                      controller: _warrantyController,
                      keyboardType: TextInputType.number,
                      validator: Validators.warrantyMonths,
                    ),
                    const SizedBox(height: 20),
                    AppTextField(
                      label: 'Нотатки',
                      controller: _notesController,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Фото чека',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.small),
                    _buildReceipt(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.formHorizontal,
                  12,
                  AppSpacing.formHorizontal,
                  AppSpacing.large,
                ),
                child: PrimaryButton(
                  label: 'Зберегти',
                  isLoading: _isSaving(context),
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
