import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/transactions/presentation/screens/home_screen.dart';
import '../features/transactions/presentation/view_models/transactions_controller.dart';

class App extends StatefulWidget {
  const App({super.key, required this.controller});

  final TransactionsController controller;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  void initState() {
    super.initState();
    widget.controller.load();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wechiye',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      darkTheme: appDarkTheme,
      home: HomeScreen(controller: widget.controller),
    );
  }
}
