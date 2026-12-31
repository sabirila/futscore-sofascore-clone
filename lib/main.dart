import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/data/repositories/football_repository.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';
import 'package:sofascore_clone/ui/features/shell/views/app_shell.dart';

void main() {
  const apiFootballKey = String.fromEnvironment('API_FOOTBALL_KEY');
  final repository = FootballRepository();
  final viewModel = AppViewModel(
    repository: repository,
    initialApiFootballKey: apiFootballKey,
  );
  runApp(XandaoScoreApp(viewModel: viewModel));
}

class XandaoScoreApp extends StatelessWidget {
  const XandaoScoreApp({
    super.key,
    required this.viewModel,
    this.autoSyncOnStart = true,
  });

  final AppViewModel viewModel;
  final bool autoSyncOnStart;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Xandão Score',
      debugShowCheckedModeBanner: false,
      theme: SofaTheme.buildDarkTheme(),
      home: AppShell(
        viewModel: viewModel,
        autoSyncOnStart: autoSyncOnStart,
      ),
    );
  }
}
