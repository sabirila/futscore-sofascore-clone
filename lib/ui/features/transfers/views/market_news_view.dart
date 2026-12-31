import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/market_feed.dart';
import 'package:sofascore_clone/domain/models/market_source.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';
import 'package:url_launcher/url_launcher.dart';

Color marketKindColor(MarketMoveKind kind) => switch (kind) {
  MarketMoveKind.done => SofaColors.liveGreen,
  MarketMoveKind.negotiating => SofaColors.rumorAmber,
  MarketMoveKind.rumor => SofaColors.freePurple,
  MarketMoveKind.renewal => SofaColors.ratingElite,
  MarketMoveKind.loan => SofaColors.loanSky,
  MarketMoveKind.other => SofaColors.textSecondary,
};

Color marketSourceColor(String sourceId) => switch (sourceId) {
  'espn' => const Color(0xFFEF5350),
  'ge' => const Color(0xFF2ECC71),
  'gazeta' => const Color(0xFFFBC02D),
  'trivela' => const Color(0xFF4FC3F7),
  _ => SofaColors.textSecondary,
};

String marketSourceName(String sourceId) =>
    MarketSource.byId(sourceId)?.name ?? sourceId;

/// Aba Mercado: notícias reais de transferências, de várias fontes, com
/// busca e filtros.
class MarketNewsView extends StatefulWidget {
  const MarketNewsView({
    super.key,
    required this.viewModel,
    required this.onOpenSimulator,
  });

  final AppViewModel viewModel;
  final VoidCallback onOpenSimulator;

  @override
  State<MarketNewsView> createState() => _MarketNewsViewState();
}

class _MarketNewsViewState extends State<MarketNewsView> {
  final _searchController = TextEditingController();

  // Mantém "há X min" correto entre uma atualização e outra.
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.viewModel.marketNewsQuery;
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _search(String query) {
    if (_searchController.text != query) _searchController.text = query;
    widget.viewModel.setMarketNewsQuery(query);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final now = DateTime.now();
        final items = vm.filteredMarketFeed;

        // Lista única com títulos de dia intercalados ("Hoje", "Ontem"...).
        final rows = <Object>[];
        String? group;
        for (final item in items) {
          final itemGroup = dayGroupPtBr(item.publishedAt, now);
          if (itemGroup != group) rows.add(group = itemGroup);
          rows.add(item);
        }

        return RefreshIndicator(
          onRefresh: vm.refreshMarket,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(vm, now),
                      const SizedBox(height: 10),
                      _buildSearchField(vm),
                      const SizedBox(height: 10),
                      _buildSourceChips(vm),
                      const SizedBox(height: 6),
                      _buildKindChips(vm),
                      if (vm.marketNewsQuery.isEmpty &&
                          vm.trendingMarketClubs.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _buildTrendingClubs(vm),
                      ],
                    ],
                  ),
                ),
              ),
              if (rows.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(
                      _emptyMessage(vm),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: SofaColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      if (row is MarketFeedItem) {
                        return _NewsTile(
                          key: ValueKey(row.id),
                          item: row,
                          now: now,
                          onTap: () => _openNewsSheet(context, row),
                        );
                      }
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(2, 12, 0, 8),
                        child: Text(
                          '$row'.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                            color: SofaColors.textSecondary,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  child: _buildSimulatorCard(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _emptyMessage(AppViewModel vm) {
    if (vm.marketFeed.isNotEmpty) {
      return 'Nenhuma notícia encontrada com esses filtros.';
    }
    if (vm.isRefreshingMarket) return 'Buscando as últimas notícias...';
    if (vm.marketFailed) {
      return 'Não foi possível carregar as notícias.\nPuxe para atualizar.';
    }
    if (vm.marketUpdatedAt != null) return 'Nenhuma notícia de mercado agora.';
    return 'Puxe para baixo para carregar as notícias.';
  }

  Widget _buildHeader(AppViewModel vm, DateTime now) {
    final isLive = vm.isRealtimeActive && !vm.marketFailed;
    final color = isLive ? SofaColors.liveGreen : SofaColors.rumorAmber;
    final updated = vm.marketUpdatedAt;
    final status = [
      if (vm.marketFailed)
        'Sem conexão'
      else if (!vm.realtimeEnabled)
        'Pausado',
      if (updated != null) 'Atualizado ${relativeTimePtBr(updated, now)}',
      '${vm.marketFeed.length} notícias',
    ].join(' • ');

    return Row(
      children: [
        Icon(Icons.sensors_rounded, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isLive ? 'MERCADO AO VIVO' : 'MERCADO DA BOLA',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: SofaColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: vm.realtimeEnabled
              ? 'Pausar atualização automática'
              : 'Retomar atualização automática',
          onPressed: vm.toggleRealtime,
          icon: Icon(
            vm.realtimeEnabled
                ? Icons.pause_circle_outline_rounded
                : Icons.play_circle_outline_rounded,
          ),
        ),
        IconButton(
          tooltip: 'Atualizar agora',
          onPressed: vm.isRefreshingMarket ? null : vm.refreshMarket,
          icon: vm.isRefreshingMarket
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }

  Widget _buildSearchField(AppViewModel vm) {
    return TextField(
      controller: _searchController,
      onChanged: vm.setMarketNewsQuery,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 14, color: SofaColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Buscar jogador, clube ou assunto',
        hintStyle: const TextStyle(color: SofaColors.textMuted),
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: vm.marketNewsQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Limpar busca',
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () => _search(''),
              ),
        isDense: true,
        filled: true,
        fillColor: SofaColors.surfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _chipRow(List<Widget> chips) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final chip in chips)
          Padding(padding: const EdgeInsets.only(right: 6), child: chip),
      ],
    ),
  );

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Widget? avatar,
    Color? selectedColor,
  }) => ChoiceChip(
    label: Text(label),
    avatar: avatar,
    selected: selected,
    showCheckmark: false,
    onSelected: (_) => onTap(),
    visualDensity: VisualDensity.compact,
    selectedColor: selectedColor ?? SofaColors.primary,
    backgroundColor: SofaColors.surfaceElevated,
    side: BorderSide.none,
    labelStyle: const TextStyle(fontSize: 12, color: SofaColors.textPrimary),
  );

  Widget _buildSourceChips(AppViewModel vm) => _chipRow([
    _chip(
      label: 'Todas as fontes',
      selected: vm.marketSourceFilter == null,
      onTap: () => vm.setMarketSourceFilter(null),
    ),
    for (final source in MarketSource.all)
      _chip(
        label: '${source.name} ${vm.marketSourceCount(source.id)}',
        selected: vm.marketSourceFilter == source.id,
        onTap: () => vm.setMarketSourceFilter(source.id),
        // Aviso quando a última consulta à fonte falhou.
        avatar: (vm.marketSourceStatus(source.id)?.failed ?? false)
            ? const Icon(
                Icons.cloud_off_rounded,
                size: 14,
                color: SofaColors.rumorAmber,
              )
            : CircleAvatar(
                radius: 5,
                backgroundColor: marketSourceColor(source.id),
              ),
      ),
  ]);

  Widget _buildKindChips(AppViewModel vm) {
    final counts = vm.marketKindCounts;
    return _chipRow([
      _chip(
        label: 'Tudo',
        selected: vm.marketKindFilter == null,
        onTap: () => vm.setMarketKindFilter(null),
      ),
      for (final kind in MarketMoveKind.values)
        if ((counts[kind] ?? 0) > 0 || vm.marketKindFilter == kind)
          _chip(
            label: '${kind.label} ${counts[kind] ?? 0}',
            selected: vm.marketKindFilter == kind,
            onTap: () => vm.setMarketKindFilter(kind),
            avatar: CircleAvatar(
              radius: 5,
              backgroundColor: marketKindColor(kind),
            ),
          ),
    ]);
  }

  Widget _buildTrendingClubs(AppViewModel vm) => _chipRow([
    const Padding(
      padding: EdgeInsets.only(right: 2),
      child: Text(
        'Em alta:',
        style: TextStyle(fontSize: 12, color: SofaColors.textSecondary),
      ),
    ),
    for (final club in vm.trendingMarketClubs)
      ActionChip(
        label: Text(club),
        onPressed: () => _search(club),
        visualDensity: VisualDensity.compact,
        backgroundColor: SofaColors.surface,
        side: const BorderSide(color: SofaColors.border),
        labelStyle: const TextStyle(
          fontSize: 12,
          color: SofaColors.textPrimary,
        ),
      ),
  ]);

  Widget _buildSimulatorCard() => Material(
    color: SofaColors.surface,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: widget.onOpenSimulator,
      child: const Padding(
        padding: EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(Icons.science_outlined, color: SofaColors.textSecondary),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Simulador de transferências',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: SofaColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Base de demonstração. Não são negócios reais.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: SofaColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: SofaColors.textSecondary),
          ],
        ),
      ),
    ),
  );

  Future<void> _openArticle(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      opened = false;
    }
    if (opened) return;
    // Sem navegador disponível: pelo menos entrega o link.
    await Clipboard.setData(ClipboardData(text: url));
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Não foi possível abrir. Link copiado.'),
      ),
    );
  }

  void _openNewsSheet(BuildContext context, MarketFeedItem item) {
    final sourceName = marketSourceName(item.sourceId);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: SofaColors.surface,
      builder: (sheetContext) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _NewsMeta(item: item, now: DateTime.now()),
            const SizedBox(height: 10),
            Text(
              item.headline,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: SofaColors.textPrimary,
                height: 1.3,
              ),
            ),
            if (item.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                item.description,
                style: const TextStyle(
                  fontSize: 14,
                  color: SofaColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'A etiqueta "${item.kind.label}" é deduzida da manchete e pode '
              'errar. Leia a matéria completa em $sourceName.',
              style: const TextStyle(
                fontSize: 11.5,
                color: SofaColors.textSecondary,
              ),
            ),
            if (item.linkUrl case final url?) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openArticle(context, url);
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text('Abrir em $sourceName'),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.of(sheetContext).pop();
                    await Clipboard.setData(ClipboardData(text: url));
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Link copiado')),
                    );
                  },
                  icon: const Icon(Icons.link_rounded, size: 18),
                  label: const Text('Copiar link'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NewsTile extends StatelessWidget {
  const _NewsTile({
    super.key,
    required this.item,
    required this.now,
    required this.onTap,
  });

  final MarketFeedItem item;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: SofaColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Faixa lateral na cor da situação.
                Container(width: 4, color: marketKindColor(item.kind)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _NewsMeta(item: item, now: now),
                        const SizedBox(height: 6),
                        Text(
                          item.headline,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: SofaColors.textPrimary,
                            height: 1.3,
                          ),
                        ),
                        if (item.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            item.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: SofaColors.textSecondary,
                              height: 1.35,
                            ),
                          ),
                        ],
                        if (item.clubNames.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            item.clubNames.take(3).join(' • '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: SofaColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Linha "fonte • situação • há X min • valor".
class _NewsMeta extends StatelessWidget {
  const _NewsMeta({required this.item, required this.now});

  final MarketFeedItem item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 11.5, color: SofaColors.textSecondary);
    return Wrap(
      spacing: 8,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          marketSourceName(item.sourceId),
          style: small.copyWith(
            fontWeight: FontWeight.w900,
            color: marketSourceColor(item.sourceId),
          ),
        ),
        Text(
          item.kind.label,
          style: small.copyWith(
            fontWeight: FontWeight.w800,
            color: marketKindColor(item.kind),
          ),
        ),
        Text(relativeTimePtBr(item.publishedAt, now), style: small),
        if (item.amountLabel case final amount?)
          Text(
            amount,
            style: small.copyWith(
              fontWeight: FontWeight.w800,
              color: SofaColors.textPrimary,
            ),
          ),
      ],
    );
  }
}
