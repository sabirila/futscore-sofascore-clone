import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/market_feed.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';

Color marketKindColor(MarketMoveKind kind) => switch (kind) {
  MarketMoveKind.done => SofaColors.liveGreen,
  MarketMoveKind.negotiating => SofaColors.rumorAmber,
  MarketMoveKind.rumor => SofaColors.freePurple,
  MarketMoveKind.renewal => SofaColors.ratingElite,
  MarketMoveKind.loan => SofaColors.loanSky,
  MarketMoveKind.other => SofaColors.textSecondary,
};

/// Notícias reais do mercado da bola, com atualização automática.
class LiveMarketPanel extends StatefulWidget {
  const LiveMarketPanel({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<LiveMarketPanel> createState() => _LiveMarketPanelState();
}

class _LiveMarketPanelState extends State<LiveMarketPanel> {
  static const _collapsedCount = 5;

  // Mantém "há X min" correto entre uma atualização e outra.
  late final Timer _clock;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final now = DateTime.now();
    final items = vm.filteredMarketFeed;
    final visible = _expanded ? items : items.take(_collapsedCount).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(vm, now),
        if (vm.marketFeed.isNotEmpty) ...[
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final kind in [null, ...MarketMoveKind.values])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(kind?.label ?? 'Tudo'),
                      selected: vm.marketKindFilter == kind,
                      onSelected: (_) => vm.setMarketKindFilter(kind),
                      selectedColor: SofaColors.primary,
                      backgroundColor: SofaColors.surfaceElevated,
                      labelStyle: const TextStyle(
                        fontSize: 12,
                        color: SofaColors.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              _emptyMessage(vm),
              style: const TextStyle(
                fontSize: 12.5,
                color: SofaColors.textSecondary,
              ),
            ),
          ),
        for (final item in visible)
          _MarketNewsTile(
            key: ValueKey(item.id),
            item: item,
            now: now,
            onTap: () => _openNewsSheet(context, item),
          ),
        if (items.length > _collapsedCount)
          TextButton(
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(
              _expanded ? 'Mostrar menos' : 'Ver todas (${items.length})',
            ),
          ),
      ],
    );
  }

  String _emptyMessage(AppViewModel vm) {
    if (vm.marketFeed.isNotEmpty) return 'Nenhuma notícia neste filtro.';
    if (vm.isRefreshingMarket) return 'Buscando as últimas notícias...';
    if (vm.marketFailed) {
      return 'Não foi possível carregar as notícias. Toque em atualizar.';
    }
    if (vm.marketUpdatedAt != null) return 'Nenhuma notícia de mercado agora.';
    return 'Toque em atualizar para carregar as notícias.';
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
      'Fonte: ESPN',
    ].join(' • ');

    return Row(
      children: [
        Icon(Icons.sensors_rounded, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isLive ? 'MERCADO AO VIVO' : 'MERCADO',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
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
            size: 22,
          ),
        ),
        IconButton(
          tooltip: 'Atualizar mercado agora',
          onPressed: vm.isRefreshingMarket ? null : vm.refreshMarket,
          icon: vm.isRefreshingMarket
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded, size: 22),
        ),
      ],
    );
  }

  void _openNewsSheet(BuildContext context, MarketFeedItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: SofaColors.surface,
      builder: (sheetContext) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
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
            if (item.clubNames.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Clubes citados: ${item.clubNames.join(', ')}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: SofaColors.textPrimary,
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Text(
              'A etiqueta de situação é deduzida da manchete. '
              'Confira a matéria completa na ESPN.',
              style: TextStyle(fontSize: 11.5, color: SofaColors.textSecondary),
            ),
            if (item.linkUrl case final url?) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.of(sheetContext).pop();
                  await Clipboard.setData(ClipboardData(text: url));
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Link da matéria copiado')),
                  );
                },
                icon: const Icon(Icons.link_rounded),
                label: const Text('Copiar link da matéria'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MarketNewsTile extends StatelessWidget {
  const _MarketNewsTile({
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
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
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
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: SofaColors.textPrimary,
                    height: 1.3,
                  ),
                ),
                if (item.clubNames.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.clubNames.take(3).join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: SofaColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NewsMeta extends StatelessWidget {
  const _NewsMeta({required this.item, required this.now});

  final MarketFeedItem item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final color = marketKindColor(item.kind);
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          item.kind.label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          relativeTimePtBr(item.publishedAt, now),
          style: const TextStyle(
            fontSize: 11.5,
            color: SofaColors.textSecondary,
          ),
        ),
        if (item.amountLabel case final amount?)
          Text(
            amount,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: SofaColors.textPrimary,
            ),
          ),
      ],
    );
  }
}
