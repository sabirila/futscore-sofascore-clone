import 'dart:async';

/// Repete uma tarefa enquanto estiver ativo.
///
/// - Nunca executa duas ao mesmo tempo: a próxima só é agendada quando a
///   anterior termina.
/// - Depois de uma falha, dobra a espera até [maxBackoff].
class LivePoller {
  LivePoller({
    required this.task,
    required this.interval,
    this.maxBackoff = const Duration(minutes: 10),
  });

  /// Devolve `true` em caso de sucesso.
  final Future<bool> Function() task;

  /// Consultado a cada ciclo, para o ritmo se adaptar ao momento.
  final Duration Function() interval;
  final Duration maxBackoff;

  Timer? _timer;
  bool _active = false;
  Future<void>? _running;
  int _failures = 0;

  bool get isActive => _active;

  Duration get nextDelay {
    final base = interval();
    if (_failures == 0) return base;
    final delay = base * (1 << _failures.clamp(0, 6));
    if (delay <= maxBackoff) return delay;
    return base > maxBackoff ? base : maxBackoff;
  }

  void start({bool immediately = true}) {
    if (_active) return;
    _active = true;
    if (immediately) {
      unawaited(runNow());
    } else {
      _schedule();
    }
  }

  void stop() {
    _active = false;
    _timer?.cancel();
    _timer = null;
  }

  /// Executa já; se houver uma execução em andamento, aguarda essa mesma.
  Future<void> runNow() => _running ??= _run();

  Future<void> _run() async {
    _timer?.cancel();
    var success = false;
    try {
      success = await task();
    } catch (_) {
      success = false;
    }
    _failures = success ? 0 : _failures + 1;
    _running = null;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (_active) _timer = Timer(nextDelay, () => unawaited(runNow()));
  }
}
