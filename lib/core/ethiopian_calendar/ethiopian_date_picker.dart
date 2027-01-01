import 'package:material_ui/material_ui.dart';

import 'ethiopian_date.dart';

/// Opens a full-screen Ethiopian date picker (Year -> Month -> Week -> Day).
///
/// The picker opens on [initialDate]'s year, month, week and day.
Future<EthiopianDate?> showEthiopianDatePicker(
  BuildContext context, {
  required EthiopianDate initialDate,
  String title = 'Pick a date',
}) {
  return Navigator.of(context).push<EthiopianDate>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) =>
          EthiopianDatePickerScreen(initialDate: initialDate, title: title),
    ),
  );
}

/// Opens a full-screen Ethiopian month picker (Year -> Month).
Future<EthiopianMonth?> showEthiopianMonthPicker(
  BuildContext context, {
  required EthiopianMonth initialMonth,
  String title = 'Pick a month',
}) {
  return Navigator.of(context).push<EthiopianMonth>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) =>
          EthiopianMonthPickerScreen(initialMonth: initialMonth, title: title),
    ),
  );
}

enum _DateStep { year, month, week, day }

class EthiopianDatePickerScreen extends StatefulWidget {
  const EthiopianDatePickerScreen({
    super.key,
    required this.initialDate,
    this.title = 'Pick a date',
  });

  final EthiopianDate initialDate;
  final String title;

  @override
  State<EthiopianDatePickerScreen> createState() =>
      _EthiopianDatePickerScreenState();
}

class _EthiopianDatePickerScreenState extends State<EthiopianDatePickerScreen> {
  late int _year;
  late int _month;
  late int _week;
  late int _day;
  _DateStep _step = _DateStep.year;

  @override
  void initState() {
    super.initState();
    // Start on the initial date's year, month, week and day.
    _year = widget.initialDate.year;
    _month = widget.initialDate.month;
    _week = widget.initialDate.weekOfMonth;
    _day = widget.initialDate.day;
  }

  bool get _isInitialYear => _year == widget.initialDate.year;

  bool get _isInitialMonth =>
      _isInitialYear && _month == widget.initialDate.month;

  bool get _isInitialWeek =>
      _isInitialMonth && _week == widget.initialDate.weekOfMonth;

  EthiopianDate get _currentDate => EthiopianDate(_year, _month, _day);

  EthiopianMonth get _currentMonth => EthiopianMonth(_year, _month);

  String get _stepTitle => switch (_step) {
    _DateStep.year => 'Choose year',
    _DateStep.month => 'Choose month',
    _DateStep.week => 'Choose week',
    _DateStep.day => 'Choose day',
  };

  String get _weekRangeLabel {
    final start = EthiopianDate.weekStartDay(_week);
    final end = EthiopianDate.weekEndDay(_year, _month, _week);
    return 'Days $start–$end';
  }

  void _chooseYear(int year) {
    setState(() {
      _year = year;
      _month = year == widget.initialDate.year ? widget.initialDate.month : 1;
      _week = _month == widget.initialDate.month && _isInitialYear
          ? widget.initialDate.weekOfMonth
          : 1;
      _day = _isInitialWeek ? widget.initialDate.day : 1;
      _step = _DateStep.month;
    });
  }

  void _chooseMonth(int month) {
    setState(() {
      _month = month;
      final matchesInitial =
          _year == widget.initialDate.year && month == widget.initialDate.month;
      _week = matchesInitial ? widget.initialDate.weekOfMonth : 1;
      _day = matchesInitial && _week == widget.initialDate.weekOfMonth
          ? widget.initialDate.day
          : 1;
      _step = _DateStep.week;
    });
  }

  void _chooseWeek(int week) {
    setState(() {
      _week = week;
      final matchesInitial =
          _year == widget.initialDate.year &&
          _month == widget.initialDate.month &&
          week == widget.initialDate.weekOfMonth;
      _day = matchesInitial
          ? widget.initialDate.day
          : EthiopianDate.weekStartDay(week);
      _step = _DateStep.day;
    });
  }

  void _nextWeek() {
    setState(() {
      if (_week < EthiopianDate.weekCountOf(_month)) {
        _week += 1;
      } else if (_month < 13) {
        _month += 1;
        _week = 1;
      } else {
        _year += 1;
        _month = 1;
        _week = 1;
      }
      _day = EthiopianDate.weekStartDay(_week);
    });
  }

  void _goBack() {
    setState(() {
      switch (_step) {
        case _DateStep.year:
          break;
        case _DateStep.month:
          _step = _DateStep.year;
          break;
        case _DateStep.week:
          _step = _DateStep.month;
          break;
        case _DateStep.day:
          _step = _DateStep.week;
          break;
      }
    });
  }

  void _handleBackButton() {
    if (_step == _DateStep.year) {
      Navigator.of(context).pop();
    } else {
      _goBack();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope<EthiopianDate>(
      canPop: _step == _DateStep.year,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          leading: IconButton(
            tooltip: 'Back',
            onPressed: _handleBackButton,
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatEthiopianDateWithWeekday(_currentDate),
                      key: const ValueKey('picker-current-date'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatEthiopianMonth(_currentMonth)} · '
                      'Week $_week · $_weekRangeLabel',
                      key: const ValueKey('picker-context'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _stepTitle,
                      key: const ValueKey('picker-step-title'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              Expanded(child: _buildStep()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep() {
    return switch (_step) {
      _DateStep.year => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: _YearChoices(
          selectedYear: _year,
          aroundYear: widget.initialDate.year,
          onSelected: _chooseYear,
        ),
      ),
      _DateStep.month => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: _MonthChoices(selectedMonth: _month, onSelected: _chooseMonth),
      ),
      _DateStep.week => ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          for (var week = 1; week <= EthiopianDate.weekCountOf(_month); week++)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('Week $week'),
                subtitle: Text(
                  'Days ${EthiopianDate.weekStartDay(week)}–'
                  '${EthiopianDate.weekEndDay(_year, _month, week)}',
                ),
                selected: week == _week,
                trailing: week == _week
                    ? const Icon(Icons.check_circle_outline)
                    : null,
                onTap: () => _chooseWeek(week),
              ),
            ),
        ],
      ),
      _DateStep.day => _DayStep(
        year: _year,
        month: _month,
        week: _week,
        selectedDay: _day,
        onDaySelected: (date) => Navigator.of(context).pop(date),
        onNextWeek: _nextWeek,
      ),
    };
  }
}

class _DayStep extends StatelessWidget {
  const _DayStep({
    required this.year,
    required this.month,
    required this.week,
    required this.selectedDay,
    required this.onDaySelected,
    required this.onNextWeek,
  });

  final int year;
  final int month;
  final int week;
  final int selectedDay;
  final ValueChanged<EthiopianDate> onDaySelected;
  final VoidCallback onNextWeek;

  @override
  Widget build(BuildContext context) {
    final startDay = EthiopianDate.weekStartDay(week);
    final endDay = EthiopianDate.weekEndDay(year, month, week);
    final days = [for (var d = startDay; d <= endDay; d++) d];

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            itemCount: days.length,
            itemBuilder: (context, index) {
              final day = days[index];
              final date = EthiopianDate(year, month, day);
              return ListTile(
                key: ValueKey('pick-day-$day'),
                selected: day == selectedDay,
                leading: CircleAvatar(child: Text('$day')),
                title: Text(formatEthiopianDayLabel(date)),
                trailing: day == selectedDay
                    ? const Icon(Icons.check_circle_outline)
                    : null,
                onTap: () => onDaySelected(date),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: OutlinedButton.icon(
            key: const ValueKey('next-week-button'),
            onPressed: onNextWeek,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Next week'),
          ),
        ),
      ],
    );
  }
}

class EthiopianMonthPickerScreen extends StatefulWidget {
  const EthiopianMonthPickerScreen({
    super.key,
    required this.initialMonth,
    this.title = 'Pick a month',
  });

  final EthiopianMonth initialMonth;
  final String title;

  @override
  State<EthiopianMonthPickerScreen> createState() =>
      _EthiopianMonthPickerScreenState();
}

class _EthiopianMonthPickerScreenState
    extends State<EthiopianMonthPickerScreen> {
  late int _year;
  bool _choosingYear = true;

  @override
  void initState() {
    super.initState();
    _year = widget.initialMonth.year;
  }

  void _chooseYear(int year) {
    setState(() {
      _year = year;
      _choosingYear = false;
    });
  }

  void _goBack() {
    if (_choosingYear) {
      Navigator.of(context).pop();
    } else {
      setState(() => _choosingYear = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope<EthiopianMonth>(
      canPop: _choosingYear,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) setState(() => _choosingYear = true);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          leading: IconButton(
            tooltip: 'Back',
            onPressed: _goBack,
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Text(
                  _choosingYear ? 'Choose year' : 'Choose month · $_year',
                  key: const ValueKey('month-picker-step-title'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: _choosingYear
                      ? _YearChoices(
                          selectedYear: _year,
                          aroundYear: widget.initialMonth.year,
                          onSelected: _chooseYear,
                        )
                      : _MonthChoices(
                          selectedMonth: _year == widget.initialMonth.year
                              ? widget.initialMonth.month
                              : null,
                          onSelected: (month) =>
                              Navigator.of(context)
                                  .pop(EthiopianMonth(_year, month)),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _YearChoices extends StatelessWidget {
  const _YearChoices({
    required this.selectedYear,
    required this.aroundYear,
    required this.onSelected,
  });

  final int selectedYear;
  final int aroundYear;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final years = [for (var y = aroundYear - 10; y <= aroundYear + 10; y++) y];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final year in years)
          ChoiceChip(
            label: Text('$year'),
            selected: year == selectedYear,
            onSelected: (_) => onSelected(year),
          ),
      ],
    );
  }
}

class _MonthChoices extends StatelessWidget {
  const _MonthChoices({required this.selectedMonth, required this.onSelected});

  final int? selectedMonth;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var month = 1; month <= 13; month++)
          ChoiceChip(
            label: Text(EthiopianDate.monthNames[month - 1]),
            selected: month == selectedMonth,
            onSelected: (_) => onSelected(month),
          ),
      ],
    );
  }
}
