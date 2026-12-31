import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';
import 'package:sofascore_clone/ui/features/favorites/views/favorites_view.dart';
import 'package:sofascore_clone/ui/features/leagues/views/leagues_view.dart';
import 'package:sofascore_clone/ui/features/market/views/market_value_view.dart';
import 'package:sofascore_clone/ui/features/matches/views/match_detail_view.dart';
import 'package:sofascore_clone/ui/features/matches/views/matches_view.dart';
import 'package:sofascore_clone/ui/features/players/views/player_detail_view.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';
import 'package:sofascore_clone/ui/features/transfers/views/market_news_view.dart';
import 'package:sofascore_clone/ui/features/transfers/views/transfers_view.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.viewModel,
    this.autoSyncOnStart = true,
  });

  final AppViewModel viewModel;
  final bool autoSyncOnStart;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    if (widget.autoSyncOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.viewModel.setForeground(true);
      });
      _lifecycle = AppLifecycleListener(
        onStateChange: (state) {
          switch (state) {
            case AppLifecycleState.resumed:
              widget.viewModel.setForeground(true);
            case AppLifecycleState.hidden ||
                AppLifecycleState.paused ||
                AppLifecycleState.detached:
              widget.viewModel.setForeground(false);
            case AppLifecycleState.inactive:
              break; // Ex.: cortina de notificações aberta sobre o app.
          }
        },
      );
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    if (widget.autoSyncOnStart) widget.viewModel.setForeground(false);
    super.dispose();
  }

  void _openMatch(BuildContext context, FootballMatch match) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MatchDetailView(
          matchId: match.id,
          viewModel: widget.viewModel,
          onPlayerTap: (player) => _openPlayer(context, player),
        ),
      ),
    );
  }

  void _openPlayer(BuildContext context, Player player) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerDetailView(
          playerId: player.id,
          viewModel: widget.viewModel,
        ),
      ),
    );
  }

  void _openApiConfigSheet(BuildContext context) {
    final keyController = TextEditingController(
      text: widget.viewModel.apiFootballKey,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SofaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final vm = widget.viewModel;
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.cloud_sync_rounded,
                        color: SofaColors.ratingElite,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Fonte de Dados • API de Futebol',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: SofaColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (vm.isApiConnected
                                  ? SofaColors.liveGreen
                                  : SofaColors.rumorAmber)
                              .withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          vm.isApiConnected ? 'ONLINE' : 'OFFLINE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: vm.isApiConnected
                                ? SofaColors.liveGreen
                                : SofaColors.rumorAmber,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    vm.apiStatusMessage,
                    style: const TextStyle(
                      fontSize: 12,
                      color: SofaColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...ApiProviderMode.values.map((mode) {
                    final selected = vm.apiProviderMode == mode;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () => vm.setApiProviderMode(mode),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? SofaColors.primary.withValues(alpha: 0.2)
                                : SofaColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? SofaColors.primary
                                  : SofaColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                selected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                size: 18,
                                color: selected
                                    ? SofaColors.primary
                                    : SofaColors.textMuted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  mode.label,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: SofaColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  if (vm.apiProviderMode == ApiProviderMode.apiFootballV3) ...[
                    const SizedBox(height: 6),
                    TextField(
                      controller: keyController,
                      onChanged: vm.setApiFootballKey,
                      decoration: const InputDecoration(
                        labelText: 'x-apisports-key (api-football.com)',
                        hintText: 'Cole sua chave gratuita (100 req/dia)',
                        isDense: true,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: vm.isSyncing
                          ? null
                          : () async {
                              await vm.syncFromApi();
                              if (context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                      icon: vm.isSyncing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded),
                      label: Text(
                        vm.isSyncing
                            ? 'Sincronizando...'
                            : 'Sincronizar Agora',
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(keyController.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final tabIndex = viewModel.selectedTabIndex;
        final titles = [
          'Xandão Score',
          'Transferências',
          'Valor de Mercado',
          'Classificações',
          'Favoritos',
        ];

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: SofaColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.sports_soccer_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titles[tabIndex],
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        viewModel.isSyncing
                            ? 'Sincronizando API...'
                            : viewModel.isApiConnected
                                ? 'Conectado • Ao vivo'
                                : 'Sem conexão • Dados de demonstração',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: viewModel.isApiConnected
                              ? SofaColors.liveGreen
                              : SofaColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Configurar / Sincronizar API de Futebol',
                onPressed: () => _openApiConfigSheet(context),
                icon: viewModel.isSyncing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: SofaColors.ratingElite,
                        ),
                      )
                    : Icon(
                        viewModel.isApiConnected
                            ? Icons.cloud_done_rounded
                            : Icons.cloud_sync_rounded,
                        color: viewModel.isApiConnected
                            ? SofaColors.liveGreen
                            : SofaColors.textSecondary,
                        size: 21,
                      ),
              ),
              if (viewModel.liveMatchesCount > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: InkWell(
                    onTap: () {
                      viewModel.setTab(0);
                      if (!viewModel.onlyLiveMatches) {
                        viewModel.toggleOnlyLive();
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: SofaColors.liveGreen.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: SofaColors.liveGreen.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: SofaColors.liveGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${viewModel.liveMatchesCount} LIVE',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: SofaColors.liveGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: IndexedStack(
            index: tabIndex,
            children: [
              MatchesView(
                viewModel: viewModel,
                onMatchTap: (m) => _openMatch(context, m),
              ),
              MarketNewsView(
                viewModel: viewModel,
                onOpenSimulator: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (pageContext) => Scaffold(
                      appBar: AppBar(
                        title: const Text('Simulador (demonstração)'),
                      ),
                      body: TransfersView(
                        viewModel: viewModel,
                        onPlayerTap: (p) => _openPlayer(pageContext, p),
                      ),
                    ),
                  ),
                ),
              ),
              MarketValueView(
                viewModel: viewModel,
                onPlayerTap: (p) => _openPlayer(context, p),
              ),
              LeaguesView(
                viewModel: viewModel,
                onPlayerTap: (p) => _openPlayer(context, p),
              ),
              FavoritesView(
                viewModel: viewModel,
                onMatchTap: (m) => _openMatch(context, m),
                onPlayerTap: (p) => _openPlayer(context, p),
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tabIndex,
            onDestinationSelected: viewModel.setTab,
            height: 66,
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.scoreboard_outlined),
                selectedIcon: Icon(Icons.scoreboard_rounded),
                label: 'Jogos',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: viewModel.unseenMarketCount > 0,
                  label: Text('${viewModel.unseenMarketCount}'),
                  child: const Icon(Icons.swap_horiz_outlined),
                ),
                selectedIcon: const Icon(Icons.swap_horiz_rounded),
                label: 'Mercado',
              ),
              const NavigationDestination(
                icon: Icon(Icons.trending_up_outlined),
                selectedIcon: Icon(Icons.trending_up_rounded),
                label: 'Valores',
              ),
              const NavigationDestination(
                icon: Icon(Icons.emoji_events_outlined),
                selectedIcon: Icon(Icons.emoji_events_rounded),
                label: 'Ligas',
              ),
              const NavigationDestination(
                icon: Icon(Icons.star_outline_rounded),
                selectedIcon: Icon(Icons.star_rounded),
                label: 'Favoritos',
              ),
            ],
          ),
        );
      },
    );
  }
}
