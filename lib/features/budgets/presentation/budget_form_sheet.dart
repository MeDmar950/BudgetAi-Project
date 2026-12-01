import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/budget_model.dart';

/// What the form sends back to the screen when it closes.
class BudgetFormResult {
  const BudgetFormResult.save({
    required this.category,
    required this.limit,
    required this.spent,
  }) : delete = false;

  BudgetFormResult.delete()
    : category = '',
      limit = Money.zero(),
      spent = Money.zero(),
      delete = true;

  final String category;
  final Money limit;
  final Money spent;
  final bool delete;
}

/// Bottom sheet with a Form to add a budget, or edit [existing].
class BudgetFormSheet extends StatefulWidget {
  const BudgetFormSheet({super.key, this.existing});

  final BudgetModel? existing;

  @override
  State<BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends State<BudgetFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _category = TextEditingController();
  final _limit = TextEditingController();
  final _spent = TextEditingController();

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _category.text = e.category;
      _limit.text = e.limit.toDecimalString();
      _spent.text = e.spent.toDecimalString();
    }
  }

  @override
  void dispose() {
    _category.dispose();
    _limit.dispose();
    _spent.dispose();
    super.dispose();
  }

  static Money? _tryParseMoney(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    try {
      return Money.parse(trimmed);
    } on FormatException {
      return null;
    }
  }

  String? _validateCategory(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Enter a category name';
    if (text.length < 2) return 'Name is too short';
    return null;
  }

  String? _validateLimit(String? value) {
    final money = _tryParseMoney(value ?? '');
    if (money == null) return 'Enter a valid amount';
    if (money.minorUnits <= 0) return 'Amount must be greater than zero';
    return null;
  }

  String? _validateSpent(String? value) {
    if ((value ?? '').trim().isEmpty) return null;
    final money = _tryParseMoney(value!);
    if (money == null) return 'Enter a valid amount';
    if (money.isNegative) return 'Cannot be negative';
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      BudgetFormResult.save(
        category: _category.text.trim(),
        limit: _tryParseMoney(_limit.text)!,
        spent: _tryParseMoney(_spent.text) ?? Money.zero(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEdit ? 'Edit Budget' : 'Add Budget',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _category,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  hintText: 'e.g. Food & Groceries',
                  border: OutlineInputBorder(),
                ),
                validator: _validateCategory,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _limit,
                textInputAction: TextInputAction.next,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Monthly limit',
                  hintText: '600.00',
                  border: OutlineInputBorder(),
                ),
                validator: _validateLimit,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _spent,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Spent so far (optional)',
                  hintText: '0.00',
                  border: OutlineInputBorder(),
                ),
                validator: _validateSpent,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _save,
                child: Text(_isEdit ? 'Save Changes' : 'Add Budget'),
              ),
              if (_isEdit)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  onPressed: () =>
                      Navigator.of(context).pop(BudgetFormResult.delete()),
                  child: const Text('Delete Budget'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
