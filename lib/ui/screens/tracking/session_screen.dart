import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/formatters.dart';
import '../../../domain/enums/user_role.dart';
import '../../../domain/models/pending_op.dart';
import '../../../domain/models/session_view.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/session_providers.dart';
import '../../../providers/report_providers.dart';
import '../../../providers/sync_providers.dart';
import '../../../services/report/excel_report_writer.dart';
import '../../../services/report/report_builder.dart';
import '../../../services/sync/sync_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/adaptive.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/exclusion_dialog.dart';
import '../../widgets/point_actions_sheet.dart';
import '../../widgets/point_card.dart';
import '../../widgets/position_dialog.dart';
import '../../widgets/share_origin.dart';
import '../../widgets/staff_dialog.dart';
import '../../widgets/summary_panel.dart';
import '../../widgets/sync_badge.dart';
import '../../widgets/time_picker_sheet.dart';

class SessionScreen extends ConsumerStatefulWidget {
  const SessionScreen({
    super.key,
    required this.sessionId,
    required this.zoneName,
  });

  final String sessionId;
  final String zoneName;

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _Row {
  const _Row.header(this.header) : point = null;
  const _Row.point(this.point) : header = null;

  final String? header;
  final PointView? point;
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  bool _locked = false;
  bool _exporting = false;
  Timer? _lockTimer;

  @override
  void initState() {
    super.initState();
    ref.read(syncServiceProvider.future).then((service) => service.syncNow());
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    super.dispose();
  }

  void _lock() {
    setState(() => _locked = true);
    _lockTimer?.cancel();
    _lockTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _locked = false);
    });
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String get _adminName => ref.read(authControllerProvider)?.name ?? 'Admin';

  /// Modificarile de admin se confirma pe server, deci cer conexiune.
  bool _requireOnline() {
    if (ref.read(onlineProvider).value == false) {
      _snack('Această acțiune cere conexiune la internet.');
      return false;
    }
    return true;
  }

  Future<void> _runAdmin(
    Future<void> Function() action,
    String errorText,
  ) async {
    if (!_requireOnline()) return;
    try {
      await action();
    } catch (e) {
      if (mounted) _snack('$errorText: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Inregistrarea orei (inginer si admin): doar „TRECE ACUM" pe punctul urmator.
  // ---------------------------------------------------------------------------

  Future<void> _record(
    SessionView view,
    PointView point, {
    required DateTime at,
    required bool manual,
  }) async {
    final user = ref.read(authControllerProvider);
    if (user == null || !user.role.canRecord) return;

    final deviceId = await ref.read(userPrefsProvider).deviceId();
    final now = DateTime.now();
    final op = PendingOp(
      opId: const Uuid().v4(),
      sessionId: view.info.id,
      pointId: point.point.id,
      passedAtMs: at.toUtc().millisecondsSinceEpoch,
      enteredBy: _limit(user.name ?? user.role.label),
      enteredRole: user.role == UserRole.admin ? 'admin' : 'engineer',
      manual: manual,
      deviceId: deviceId,
      createdAtMs: now.millisecondsSinceEpoch,
    );
    final service = await ref.read(syncServiceProvider.future);
    await service.enqueue(op);
  }

  String _limit(String name) =>
      name.length <= 60 ? name : name.substring(0, 60);

  Future<void> _onPass(SessionView view, PointView point) async {
    if (_locked) return;
    if (view.nextPointId != point.point.id) return;
    _lock();
    await _record(view, point, at: DateTime.now(), manual: false);
  }

  // ---------------------------------------------------------------------------
  // Actiuni de admin
  // ---------------------------------------------------------------------------

  Future<void> _adminMenu(SessionView view, PointView p) async {
    final action = await showPointActionsSheet(
      context,
      title: '${p.index} · ${p.point.name}',
      hasTime: p.result.passedAt != null,
      canSetTime: p.point.id == view.nextPointId,
      excluded: p.point.excluded,
    );
    if (action == null || !mounted) return;
    switch (action) {
      case PointAction.setTime:
        await _setTime(view, p);
      case PointAction.deleteTime:
        await _deleteTime(view, p);
      case PointAction.staff:
        await _editStaff(view, p);
      case PointAction.exclusion:
        await _exclusion(view, p);
      case PointAction.position:
        await _position(view, p);
    }
  }

  Future<void> _setTime(SessionView view, PointView p) async {
    if (p.pending) {
      _snack(
        'Ora este încă în așteptare de trimitere. Încearcă din nou după sincronizare.',
      );
      return;
    }
    final index = p.index - 1;
    final prev = view.previousTimeBefore(index);
    final next = view.nextTimeAfter(index);
    final now = DateTime.now();
    final future = now.add(const Duration(minutes: 1));

    DateTime? max = next;
    String? maxMessage = next == null
        ? null
        : 'Ora nu poate fi după punctul următor cu oră (${formatClock(next)}).';
    if (max == null || future.isBefore(max)) {
      max = future;
      maxMessage = 'Ora nu poate fi în viitor.';
    }

    var initial = p.result.passedAt ?? now;
    if (prev != null && initial.isBefore(prev)) initial = prev;
    if (initial.isAfter(max)) initial = max;

    final picked = await showTimePickerSheet(
      context,
      title:
          '${p.result.passedAt == null ? 'Setează ora' : 'Editează ora'} · punctul ${p.index}',
      initial: initial,
      min: prev,
      max: max,
      minMessage: prev == null
          ? null
          : 'Ora nu poate fi înaintea punctului anterior (${formatClock(prev)}).',
      maxMessage: maxMessage,
    );
    if (picked == null || !mounted) return;

    final old = p.result.passedAt;
    if (old == null) {
      if (!mounted) return;
      _lock();
      await _record(view, p, at: picked, manual: true);
      return;
    }
    if (picked.millisecondsSinceEpoch ==
        (old.millisecondsSinceEpoch ~/ 1000) * 1000)
      return;

    await _runAdmin(
      () => ref
          .read(sessionRepositoryProvider)
          .editRecordTime(
            sessionId: view.info.id,
            pointId: p.point.id,
            pointName: p.point.name,
            oldTime: old,
            newTime: picked,
            by: _adminName,
          ),
      'Nu s-a putut modifica ora',
    );
  }

  Future<void> _deleteTime(SessionView view, PointView p) async {
    final old = p.result.passedAt;
    if (old == null) return;
    if (p.pending) {
      _snack('Ora este încă în așteptare de trimitere.');
      return;
    }
    if (view.nextTimeAfter(p.index - 1) != null) {
      _snack('Șterge mai întâi orele punctelor următoare.');
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: 'Ștergi ora?',
      message:
          'Punctul ${p.index} (${p.point.name}) revine la „în așteptare". Valoarea ștearsă rămâne în jurnalul administrativ.',
      confirmLabel: 'Șterge',
    );
    if (!ok || !mounted) return;
    await _runAdmin(
      () => ref
          .read(sessionRepositoryProvider)
          .deleteRecord(
            sessionId: view.info.id,
            pointId: p.point.id,
            pointName: p.point.name,
            oldTime: old,
            by: _adminName,
          ),
      'Nu s-a putut șterge ora',
    );
  }

  Future<void> _editStaff(SessionView view, PointView p) async {
    final staff = await showStaffDialog(
      context,
      pointName: '${p.index} · ${p.point.name}',
      current: p.point.staff,
    );
    if (staff == null || !mounted) return;
    await _runAdmin(
      () => ref
          .read(sessionRepositoryProvider)
          .updateStaff(
            sessionId: view.info.id,
            zoneId: view.info.zoneId,
            pointId: p.point.id,
            staff: staff,
          ),
      'Nu s-a putut salva personalul',
    );
  }

  Future<void> _exclusion(SessionView view, PointView p) async {
    final result = await showExclusionDialog(
      context,
      pointName: '${p.index} · ${p.point.name}',
      excluded: p.point.excluded,
      note: p.point.note,
    );
    if (result == null || !mounted) return;
    if (result.excluded == p.point.excluded && result.note == p.point.note)
      return;
    await _runAdmin(
      () => ref
          .read(sessionRepositoryProvider)
          .updateExclusion(
            sessionId: view.info.id,
            pointId: p.point.id,
            pointName: p.point.name,
            excluded: result.excluded,
            note: result.note,
            wasExcluded: p.point.excluded,
            oldNote: p.point.note,
            by: _adminName,
          ),
      'Nu s-a putut salva',
    );
  }

  Future<void> _position(SessionView view, PointView p) async {
    final index = p.index - 1;
    final value = await showPositionDialog(
      context,
      pointName: '${p.index} · ${p.point.name}',
      current: p.point.positionM,
      min: view.minPositionFor(index),
      max: view.maxPositionFor(index),
    );
    if (value == null || !mounted || value == p.point.positionM) return;
    await _runAdmin(
      () => ref
          .read(sessionRepositoryProvider)
          .updatePosition(
            sessionId: view.info.id,
            pointId: p.point.id,
            pointName: p.point.name,
            oldPositionM: p.point.positionM,
            newPositionM: value,
            by: _adminName,
          ),
      'Nu s-a putut modifica poziția',
    );
  }

  Future<void> _close(SessionView view) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Închizi sesiunea?',
      message: 'După închidere nu se mai pot înregistra sau modifica ore. Înregistrările rămase netrimise pe alte dispozitive vor fi respinse. Continui?',
      confirmLabel: 'Închide',
    );
    if (!ok || !mounted) return;
    await _runAdmin(
      () => ref
          .read(sessionRepositoryProvider)
          .closeSession(
            sessionId: view.info.id,
            zoneId: view.info.zoneId,
            closedBy: _adminName,
          ),
      'Nu s-a putut închide sesiunea',
    );
  }

  void _onSyncEvent(SyncEvent event) {
    if (event.op.sessionId != widget.sessionId) return;
    final view = ref.read(sessionViewProvider(widget.sessionId)).value;
    String pointLabel = 'punctul';
    if (view != null) {
      for (final p in view.points) {
        if (p.point.id == event.op.pointId) {
          pointLabel = 'punctul ${p.index}';
          break;
        }
      }
    }
    switch (event.kind) {
      case SyncEventKind.conflict:
        _snack(
          'Conflict la $pointLabel: avea deja o oră de la altcineva. Ora ta a fost păstrată separat, pentru admin.',
        );
      case SyncEventKind.rejected:
        _snack(
          'Înregistrarea pentru $pointLabel nu a fost acceptată: ${event.message ?? ''}',
        );
      case SyncEventKind.applied:
        break;
    }
  }

  // ---------------------------------------------------------------------------
  // Interfata
  // ---------------------------------------------------------------------------

  List<_Row> _rows(SessionView view) {
    final rows = <_Row>[];
    String? sector;
    for (final p in view.points) {
      if (p.point.sector != sector) {
        sector = p.point.sector;
        rows.add(_Row.header('SECTOR ${sector.toUpperCase()}'));
      }
      rows.add(_Row.point(p));
    }
    return rows;
  }

  Widget _rowWidget(_Row row, SessionView view, bool canRecord, bool isAdmin) {
    final header = row.header;
    if (header != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: Text(
          header,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: AppColors.textMuted,
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _card(view, row.point!, canRecord, isAdmin),
    );
  }

  Widget _card(SessionView view, PointView p, bool canRecord, bool isAdmin) {
    final listIndex = p.index - 1;
    final active = view.info.isActive;
    final isNext = active && p.point.id == view.nextPointId;

    int? gap;
    int? fromNumber;
    if (isNext && view.lastRecordedIndex >= 0) {
      final last = view.points[view.lastRecordedIndex];
      gap = p.point.positionM - last.point.positionM;
      fromNumber = last.index;
    } else if (listIndex > 0) {
      gap = p.point.positionM - view.points[listIndex - 1].point.positionM;
    }

    return PointCard(
      view: p,
      isNext: isNext,
      canPass: canRecord && isNext,
      isAdmin: isAdmin && active,
      locked: _locked,
      gapM: gap,
      fromNumber: fromNumber,
      launchAt: view.summary.launchAt,
      onPass: () => _onPass(view, p),
      onAdminTap: isAdmin && active ? () => _adminMenu(view, p) : null,
    );
  }

  /// Genereaza raportul Excel, il salveaza in arhiva (daca exista internet)
  /// si deschide partajarea sistemului.
  Future<void> _export(BuildContext buttonContext, SessionView view) async {
    if (_exporting) return;
    final origin = shareOrigin(buttonContext);
    final user = ref.read(authControllerProvider);
    final by = user?.name ?? user?.role.label ?? '-';
    setState(() => _exporting = true);
    try {
      const builder = ReportBuilder();
      final data = builder.build(
        view,
        generatedBy: by,
        generatedAt: DateTime.now(),
      );
      final bytes = const ExcelReportWriter().build(data);
      final summary = builder.summaryText(data);

      var fileName = ReportBuilder.fileName(
        zoneId: data.zoneId,
        date: data.reportDate,
        version: 1,
      );
      String archiveNote;
      try {
        final meta = await ref
            .read(reportRepositoryProvider)
            .saveReport(data: data, bytes: bytes, summary: summary, by: by);
        fileName = meta.fileName;
        archiveNote = 'Raport salvat în arhivă (versiunea ${meta.version}).';
      } catch (_) {
        archiveNote = 'Raportul nu a fost salvat în arhivă (fără conexiune). Fișierul a fost generat local.';
      }
      if (!mounted) return;

      final files = ref.read(reportFileServiceProvider);
      final saved = await files.saveToDownloads(fileName, bytes);
      _snack(saved == null ? archiveNote : '$archiveNote Fișier: $saved');
      await files.shareExcel(
        fileName: fileName,
        bytes: bytes,
        text: summary,
        origin: origin,
      );
    } catch (e) {
      if (mounted) _snack('Nu s-a putut genera raportul: $e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Widget _actions(SessionView view, bool isAdmin, bool canRecord) {
    final info = view.info;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canRecord) ...[
          Builder(
            builder: (buttonContext) => FilledButton.icon(
              onPressed: _exporting ? null : () => _export(buttonContext, view),
              icon: _exporting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(Icons.download),
              label: const Text('Export Excel'),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (!info.isActive)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              info.closedAt == null
                  ? 'Sesiune încheiată'
                  : 'Sesiune încheiată la ${formatDateTime(info.closedAt!)}',
              style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
            ),
          ),
        if (info.isActive && isAdmin)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () => _close(view),
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('Închide sesiunea'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<SyncEvent>>(syncEventsProvider, (previous, next) {
      final event = next.value;
      if (event != null) _onSyncEvent(event);
    });

    final user = ref.watch(authControllerProvider);
    final canRecord = user?.role.canRecord ?? false;
    final isAdmin = user?.role.isAdmin ?? false;
    final viewAsync = ref.watch(sessionViewProvider(widget.sessionId));
    final view = viewAsync.value;

    String subtitle = widget.zoneName;
    if (view != null && view.points.isNotEmpty) {
      final length =
          view.points.last.point.positionM - view.points.first.point.positionM;
      subtitle = '${widget.zoneName} · ${formatMeters(length)}';
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Urmărire PIG',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
        actions: [SyncBadge(live: view?.info.isActive ?? false)],
      ),
      body: viewAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Eroare la citirea sesiunii: $e',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (v) {
          if (v == null) {
            return const Center(child: Text('Sesiunea nu mai există.'));
          }
          return LayoutBuilder(
            builder: (context, constraints) {
              final rows = _rows(v);
              final wide = constraints.maxWidth >= Breakpoints.wide;

              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 400,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          SummaryPanel(view: v),
                          const SizedBox(height: 12),
                          AveragesPanel(view: v),
                          const SizedBox(height: 12),
                          _actions(v, isAdmin, canRecord),
                        ],
                      ),
                    ),
                    const VerticalDivider(width: 1, color: AppColors.border),
                    Expanded(
                      child: ContentWidth(
                        maxWidth: 820,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: rows.length,
                          itemBuilder: (context, i) =>
                              _rowWidget(rows[i], v, canRecord, isAdmin),
                        ),
                      ),
                    ),
                  ],
                );
              }

              return ContentWidth(
                maxWidth: 700,
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      sliver: SliverToBoxAdapter(child: SummaryPanel(view: v)),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, i) =>
                              _rowWidget(rows[i], v, canRecord, isAdmin),
                          childCount: rows.length,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AveragesPanel(view: v),
                            const SizedBox(height: 12),
                            _actions(v, isAdmin, canRecord),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
