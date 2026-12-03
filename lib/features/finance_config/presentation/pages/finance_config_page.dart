import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/formatters/currency_input_formatter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../shared/widgets/index.dart';
import '../../../cards/domain/entities/card.dart';
import '../../../cards/domain/usecases/get_cards_usecase.dart';
import '../../presentation/controllers/finance_config_controller.dart';
import '../closing_day_advice.dart';
import '../widgets/closing_day_advice.dart';
import '../widgets/monthly_income_bottom_sheet.dart';

class FinanceConfigPage extends StatefulWidget {
  const FinanceConfigPage({super.key});

  @override
  State<FinanceConfigPage> createState() => _FinanceConfigPageState();
}

class _FinanceConfigPageState extends State<FinanceConfigPage> {
  final _controller = GetIt.instance<FinanceConfigController>();
  final _postpaidFormKey = GlobalKey<FormState>();
  final _prepaidFormKey = GlobalKey<FormState>();

  // Shared monthly income controller
  late TextEditingController _monthlyIncomeController;

  // Postpaid controllers (Page 0)

  late TextEditingController _postpaidLimitController;
  late TextEditingController _postpaidSavingsController;
  late TextEditingController _postpaidEmergencyFundController;
  late TextEditingController _postpaidSalaryDayController;
  late TextEditingController _postpaidClosingDayController;

  // Prepaid controllers (Page 1)
  late TextEditingController _prepaidCashBalanceController;
  late TextEditingController _prepaidLimitController;
  late TextEditingController _prepaidSavingsController;
  late TextEditingController _prepaidEmergencyFundController;
  late TextEditingController _prepaidSalaryDayController;

  int _currentPage = 0;
  bool _initialLoaded = false;

  // Para avisar quando o Fechamento não bate com o do cartão
  List<CreditCard> _cards = const [];

  @override
  void initState() {
    super.initState();
    _monthlyIncomeController = TextEditingController();

    _postpaidLimitController = TextEditingController();
    _postpaidSavingsController = TextEditingController();
    _postpaidEmergencyFundController = TextEditingController();
    _postpaidSalaryDayController = TextEditingController();
    _postpaidClosingDayController = TextEditingController();

    _prepaidCashBalanceController = TextEditingController();
    _prepaidLimitController = TextEditingController();
    _prepaidSavingsController = TextEditingController();
    _prepaidEmergencyFundController = TextEditingController();
    _prepaidSalaryDayController = TextEditingController();

    _controller.addListener(_onStateChanged);
    _controller.loadConfig();
    _loadCards();
  }

  // O aviso é um extra: sem os cartões (ou com erro ao buscá-los), a tela
  // funciona igual, só sem ele.
  Future<void> _loadCards() async {
    final getIt = GetIt.instance;
    if (!getIt.isRegistered<GetCardsUseCase>()) return;
    try {
      final result = await getIt<GetCardsUseCase>().execute();
      result.fold((_) {}, (cards) {
        if (!mounted) return;
        setState(() => _cards = cards);
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChanged);
    _monthlyIncomeController.dispose();

    _postpaidLimitController.dispose();
    _postpaidSavingsController.dispose();
    _postpaidEmergencyFundController.dispose();
    _postpaidSalaryDayController.dispose();
    _postpaidClosingDayController.dispose();

    _prepaidCashBalanceController.dispose();
    _prepaidLimitController.dispose();
    _prepaidSavingsController.dispose();
    _prepaidEmergencyFundController.dispose();
    _prepaidSalaryDayController.dispose();

    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    if (_controller.status == FinanceConfigStatus.success &&
        (_controller.configs.isNotEmpty || _controller.config != null)) {
      _initialLoaded = true;

      String fmt(double v) => CurrencyInputFormatter.format(v);

      final postpaid = _controller.postpaidConfig;
      final prepaid = _controller.prepaidConfig;

      if (_monthlyIncomeController.text.isEmpty) {
        final income = (postpaid?.monthlyIncome ?? 0) > 0
            ? postpaid!.monthlyIncome
            : (prepaid?.monthlyIncome ?? 0) > 0
                ? prepaid!.monthlyIncome
                : (_controller.config?.monthlyIncome ?? 0);
        if (income > 0) {
          _monthlyIncomeController.text = fmt(income);
        }
      }

      if (postpaid != null) {
        if (_postpaidLimitController.text.isEmpty) {
          _postpaidLimitController.text = fmt(postpaid.spendingLimit);
        }
        if (_postpaidSavingsController.text.isEmpty) {
          _postpaidSavingsController.text = fmt(postpaid.savingsGoal);
        }
        if (_postpaidEmergencyFundController.text.isEmpty) {
          _postpaidEmergencyFundController.text = fmt(postpaid.emergencyFundGoal);
        }
        if (_postpaidSalaryDayController.text.isEmpty) {
          _postpaidSalaryDayController.text =
              postpaid.salaryDay?.toString() ?? '';
        }
        if (_postpaidClosingDayController.text.isEmpty) {
          _postpaidClosingDayController.text =
              postpaid.paymentDay?.toString() ?? '';
        }
      }

      if (prepaid != null) {
        if (_prepaidCashBalanceController.text.isEmpty) {
          _prepaidCashBalanceController.text = fmt(prepaid.cashBalance ?? 0.0);
        }
        if (_prepaidLimitController.text.isEmpty) {
          _prepaidLimitController.text = fmt(prepaid.spendingLimit);
        }
        if (_prepaidSavingsController.text.isEmpty) {
          _prepaidSavingsController.text = fmt(prepaid.savingsGoal);
        }
        if (_prepaidEmergencyFundController.text.isEmpty) {
          _prepaidEmergencyFundController.text = fmt(prepaid.emergencyFundGoal);
        }
        if (_prepaidSalaryDayController.text.isEmpty) {
          _prepaidSalaryDayController.text =
              prepaid.salaryDay?.toString() ?? '';
        }
      }

      if (postpaid == null && prepaid == null && _controller.config != null) {
        final config = _controller.config!;
        if (config.type.toUpperCase() == 'PREPAID') {
          if (_prepaidCashBalanceController.text.isEmpty) {
            _prepaidCashBalanceController.text = fmt(config.cashBalance ?? 0.0);
          }
          if (_prepaidLimitController.text.isEmpty) {
            _prepaidLimitController.text = fmt(config.spendingLimit);
          }
          if (_prepaidSavingsController.text.isEmpty) {
            _prepaidSavingsController.text = fmt(config.savingsGoal);
          }
          if (_prepaidEmergencyFundController.text.isEmpty) {
            _prepaidEmergencyFundController.text = fmt(config.emergencyFundGoal);
          }
          if (_prepaidSalaryDayController.text.isEmpty) {
            _prepaidSalaryDayController.text = config.salaryDay?.toString() ?? '';
          }
        } else {
          if (_postpaidLimitController.text.isEmpty) {
            _postpaidLimitController.text = fmt(config.spendingLimit);
          }
          if (_postpaidSavingsController.text.isEmpty) {
            _postpaidSavingsController.text = fmt(config.savingsGoal);
          }
          if (_postpaidEmergencyFundController.text.isEmpty) {
            _postpaidEmergencyFundController.text = fmt(config.emergencyFundGoal);
          }
          if (_postpaidSalaryDayController.text.isEmpty) {
            _postpaidSalaryDayController.text = config.salaryDay?.toString() ?? '';
          }
          if (_postpaidClosingDayController.text.isEmpty) {
            _postpaidClosingDayController.text =
                config.paymentDay?.toString() ?? '';
          }
        }
      }

      if (_controller.configs.isNotEmpty) {
        final firstConfig = _controller.configs.first;
        final targetPage = firstConfig.type.toUpperCase() == 'PREPAID' ? 1 : 0;
        if (_currentPage != targetPage) {
          _currentPage = targetPage;
        }
      } else if (_controller.config != null) {
        final targetPage = _controller.config!.type.toUpperCase() == 'PREPAID' ? 1 : 0;
        if (_currentPage != targetPage) {
          _currentPage = targetPage;
        }
      }
    }
    setState(() {});
  }

  void _selectPage(int index) {
    if (_currentPage == index) return;
    setState(() => _currentPage = index);
  }

  Future<void> _openMonthlyIncomeBottomSheet() async {
    final originalValue = CurrencyInputFormatter.parse(
      _monthlyIncomeController.text,
    );
    final result = await showLemeSheet<double>(
      context,
      builder: (context) => MonthlyIncomeBottomSheet(
        initialValue: originalValue,
        onChanged: (newValue) {
          _monthlyIncomeController.text = CurrencyInputFormatter.format(
            newValue,
          );
        },
      ),
    );

    if (result != null && mounted) {
      _monthlyIncomeController.text = CurrencyInputFormatter.format(result);
    } else if (mounted) {
      _monthlyIncomeController.text = CurrencyInputFormatter.format(
        originalValue,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Renda e metas')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (!_initialLoaded && _controller.status == FinanceConfigStatus.loading) {
      return const Center(child: LemeLoader());
    }
    if (_controller.status == FinanceConfigStatus.error && !_initialLoaded) {
      return Center(
        child: LemeErrorState(
          message: _controller.errorMessage ?? 'Erro desconhecido',
          onRetry: _controller.loadConfig,
        ),
      );
    }
    return _buildContent();
  }

  Widget _buildContent() {
    final isPostpaid = _currentPage == 0;
    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    _buildMonthlyIncomeField(),
                    const SizedBox(height: 24),
                    LemeLabeledField(
                      label: 'Como você controla o mês',
                      child: LemeSegmented<int>(
                        background: AppColors.superficie,
                        selected: _currentPage,
                        onChanged: _selectPage,
                        segments: const [
                          LemeSegment(0, 'Pós-pago'),
                          LemeSegment(1, 'Pré-pago'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isPostpaid
                          ? 'Para quem usa cartão: as despesas se acumulam no ciclo e o Leme acompanha o fechamento das contas.'
                          : 'Para quem paga no débito, Pix ou dinheiro: o Leme controla os gastos a partir do saldo em caixa.',
                      style: AppTextStyles.caption.copyWith(fontSize: 13, height: 1.45),
                    ),
                    const SizedBox(height: 18),
                    if (isPostpaid) _buildPostpaidCard() else _buildPrepaidCard(),
                  ],
                ),
              ),
              _buildBottomAction(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthlyIncomeField() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _monthlyIncomeController,
      builder: (context, value, _) {
        final income = value.text.isEmpty ? '0,00' : value.text;
        return Semantics(
          button: true,
          label: 'Renda mensal, R\$ $income. Toque para alterar',
          excludeSemantics: true,
          child: LemeCard(
            radius: 24,
            onTap: _openMonthlyIncomeBottomSheet,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Renda mensal',
                        style: TextStyle(color: AppColors.textoSuave, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('R\$ $income', style: AppTextStyles.amount),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Base para o seu limite diário e o ciclo salarial',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const LemeIconBox(icon: Icons.edit_outlined),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPostpaidCard() {
    return Form(
      key: _postpaidFormKey,
      child: LemeCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MoneyInputField(
              label: 'Limite de gastos',
              controller: _postpaidLimitController,
            ),
            const SizedBox(height: 18),
            MoneyInputField(
              label: 'Meta de economia',
              controller: _postpaidSavingsController,
            ),
            const SizedBox(height: 18),
            MoneyInputField(
              label: 'Reserva de emergência',
              controller: _postpaidEmergencyFundController,
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DayInputField(
                    label: 'Dia do salário',
                    controller: _postpaidSalaryDayController,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DayInputField(
                    label: 'Fechamento',
                    controller: _postpaidClosingDayController,
                  ),
                ),
              ],
            ),
            _buildClosingDayAdvice(),
          ],
        ),
      ),
    );
  }

  /// Avisa quando o Fechamento digitado não bate com o dos cartões e sugere o
  /// deles. Acompanha o campo enquanto o usuário digita.
  Widget _buildClosingDayAdvice() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _postpaidClosingDayController,
      builder: (context, value, _) {
        final entered = int.tryParse(value.text);
        final cardDays = mismatchedClosingDays(entered, _cards);
        if (cardDays == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child: ClosingDayAdvice(
            cardDays: cardDays,
            entered: entered,
            onUse: (day) => _postpaidClosingDayController.text = '$day',
          ),
        );
      },
    );
  }

  Widget _buildPrepaidCard() {
    return Form(
      key: _prepaidFormKey,
      child: LemeCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MoneyInputField(
              label: 'Saldo em caixa',
              controller: _prepaidCashBalanceController,
            ),
            const SizedBox(height: 18),
            MoneyInputField(
              label: 'Limite de gastos',
              controller: _prepaidLimitController,
            ),
            const SizedBox(height: 18),
            MoneyInputField(
              label: 'Meta de economia',
              controller: _prepaidSavingsController,
            ),
            const SizedBox(height: 18),
            MoneyInputField(
              label: 'Reserva de emergência',
              controller: _prepaidEmergencyFundController,
            ),
            const SizedBox(height: 18),
            DayInputField(
              label: 'Dia do salário',
              controller: _prepaidSalaryDayController,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomAction() {
    final isPostpaid = _currentPage == 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: LemePrimaryButton(
        label: isPostpaid ? 'Salvar modo pós-pago' : 'Salvar modo pré-pago',
        loading: _controller.status == FinanceConfigStatus.loading,
        onPressed: _save,
      ),
    );
  }

  double _parseField(String text) {
    return CurrencyInputFormatter.parse(text);
  }

  Future<void> _save() async {
    final isPostpaid = _currentPage == 0;
    final formKey = isPostpaid ? _postpaidFormKey : _prepaidFormKey;

    if (!formKey.currentState!.validate()) return;

    final incomeText = _monthlyIncomeController.text;
    final limitText = isPostpaid
        ? _postpaidLimitController.text
        : _prepaidLimitController.text;
    final savingsText = isPostpaid
        ? _postpaidSavingsController.text
        : _prepaidSavingsController.text;
    final emergencyText = isPostpaid
        ? _postpaidEmergencyFundController.text
        : _prepaidEmergencyFundController.text;
    final salaryText = isPostpaid
        ? _postpaidSalaryDayController.text
        : _prepaidSalaryDayController.text;
    final closingText = _postpaidClosingDayController.text;

    final income = CurrencyInputFormatter.parse(incomeText);
    final limit = _parseField(limitText);
    final savings = _parseField(savingsText);
    final emergencyFund = _parseField(emergencyText);
    final cashBalance = isPostpaid
        ? _controller.config?.cashBalance
        : _parseField(_prepaidCashBalanceController.text);
    final salaryDay = int.tryParse(salaryText);
    final paymentDay = isPostpaid ? int.tryParse(closingText) : null;
    final configType = isPostpaid ? 'POSPAID' : 'PREPAID';

    final success = await _controller.updateConfig(
      monthlyIncome: income,
      spendingLimit: limit,
      savingsGoal: savings,
      emergencyFundGoal: emergencyFund,
      type: configType,
      cashBalance: cashBalance,
      salaryDay: salaryDay,
      paymentDay: paymentDay,
    );

    if (!mounted) return;

    if (success) {
      showLemeSnackBar(context, 'Renda e metas salvas');
      Navigator.pop(context);
    } else {
      showLemeSnackBar(
        context,
        _controller.errorMessage ?? 'Erro ao salvar',
        error: true,
      );
    }
  }
}
