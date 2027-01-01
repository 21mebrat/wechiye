import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/db/app_database.dart';
import 'features/sharing/data/settings_repository.dart';
import 'features/transactions/data/transaction_repository.dart';
import 'features/transactions/presentation/view_models/transactions_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = await openAppDatabase();
  final controller = TransactionsController(
    transactions: SqfliteTransactionRepository(db),
    settings: SqfliteSettingsRepository(db),
  );

  runApp(App(controller: controller));
}
