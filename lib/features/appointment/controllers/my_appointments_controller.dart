import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/my_appointment.dart';
import '../services/appointment_service.dart';

enum AppointmentListTab { upcoming, past, cancelled }

class MyAppointmentsController extends ChangeNotifier {
  MyAppointmentsController(this.service, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now;

  final AppointmentService service;
  final DateTime Function() clock;
  Map<bool, List<MyAppointment>> _rows = {
    false: <MyAppointment>[],
    true: <MyAppointment>[],
  };
  Map<bool, int> _pages = {false: 1, true: 1};
  Map<bool, bool> _more = {false: true, true: true};
  final Set<String> _cancelledIds = <String>{};
  AppointmentListTab tab = AppointmentListTab.upcoming;
  bool loading = false;
  bool loadingMore = false;
  bool fetching = false;
  bool _cancelledComplete = false;
  String? error;
  String? loadMoreError;
  int _generation = 0;
  bool _disposed = false;

  List<MyAppointment> items(AppointmentListTab selected) {
    if (selected == AppointmentListTab.cancelled && !_cancelledComplete) {
      return <MyAppointment>[];
    }
    return _items(selected, _rows);
  }

  List<MyAppointment> _items(
    AppointmentListTab selected,
    Map<bool, List<MyAppointment>> rows,
  ) {
    final DateTime now = clock().toUtc();
    final Iterable<MyAppointment> source =
        selected == AppointmentListTab.cancelled
        ? <MyAppointment>[...rows[false]!, ...rows[true]!]
        : rows[selected == AppointmentListTab.past]!;
    final Map<String, MyAppointment> unique = <String, MyAppointment>{};
    for (final MyAppointment item in source) {
      if (selected == AppointmentListTab.cancelled) {
        if (item.status == AppointmentStatus.cancelled) unique[item.id] = item;
      } else if (item.status != AppointmentStatus.cancelled &&
          (selected == AppointmentListTab.past
              ? item.startsAt.isBefore(now)
              : !item.startsAt.isBefore(now))) {
        unique[item.id] = item;
      }
    }
    final List<MyAppointment> result = unique.values.toList();
    result.sort((a, b) {
      final int order = a.startsAt.compareTo(b.startsAt);
      return selected == AppointmentListTab.upcoming ? order : -order;
    });
    return result;
  }

  bool hasMore(AppointmentListTab selected) =>
      selected == AppointmentListTab.cancelled
      ? _more[false]! || _more[true]!
      : _more[selected == AppointmentListTab.past]!;

  void markCancelled(String id) {
    _cancelledIds.add(id);
    for (final bool past in <bool>[false, true]) {
      _rows[past] = _rows[past]!.map(_withLocalStatus).toList();
    }
    _notify();
  }

  Future<void> select(AppointmentListTab selected) async {
    if (tab == selected) return;
    tab = selected;
    loadMoreError = null;
    await load();
  }

  Future<void> load({bool refresh = false, bool silent = false}) async {
    final int run = ++_generation;
    final _Pages draft = _Pages.from(this, reset: refresh);
    fetching = true;
    loading = !silent;
    loadingMore = false;
    error = null;
    loadMoreError = null;
    _notify();
    try {
      await _fetchUntilVisible(draft, run, initial: true);
      if (!_valid(run)) return;
      _commit(draft);
      if (tab == AppointmentListTab.cancelled) _cancelledComplete = true;
    } on ApiException catch (failure) {
      if (_valid(run)) error = failure.message;
    } catch (_) {
      if (_valid(run)) error = 'Không thể tải lịch hẹn. Vui lòng thử lại.';
    } finally {
      if (_valid(run)) {
        loading = false;
        fetching = false;
        _notify();
      }
    }
  }

  Future<void> loadMore(AppointmentListTab selected) async {
    if (selected != tab ||
        loading ||
        fetching ||
        loadingMore ||
        error != null ||
        loadMoreError != null ||
        !hasMore(tab)) {
      return;
    }
    final int run = _generation;
    final _Pages draft = _Pages.from(this);
    loadingMore = true;
    _notify();
    try {
      await _fetchUntilVisible(draft, run, initial: false);
      if (_valid(run)) _commit(draft);
    } on ApiException catch (failure) {
      if (_valid(run)) loadMoreError = failure.message;
    } catch (_) {
      if (_valid(run)) {
        loadMoreError = 'Không thể tải lịch hẹn. Vui lòng thử lại.';
      }
    } finally {
      if (_valid(run)) {
        loadingMore = false;
        _notify();
      }
    }
  }

  Future<void> retryMore() async {
    if (loadMoreError == null) return;
    loadMoreError = null;
    await loadMore(tab);
  }

  Future<void> _fetchUntilVisible(
    _Pages draft,
    int run, {
    required bool initial,
  }) async {
    final int previousCount = _items(tab, draft.rows).length;
    if (tab == AppointmentListTab.cancelled) {
      for (final bool past in <bool>[false, true]) {
        if (draft.pages[past] == 1 && draft.more[past]!) {
          await _next(draft, past, run);
        }
      }
    } else {
      final bool past = tab == AppointmentListTab.past;
      if (initial && draft.pages[past] == 1 && draft.more[past]!) {
        await _next(draft, past, run);
      }
    }
    if (initial && _items(tab, draft.rows).isNotEmpty) return;
    while (_valid(run) &&
        draft.hasMore(tab) &&
        _items(tab, draft.rows).length == previousCount) {
      if (tab == AppointmentListTab.cancelled) {
        for (final bool past in <bool>[false, true]) {
          if (draft.more[past]!) await _next(draft, past, run);
        }
      } else {
        await _next(draft, tab == AppointmentListTab.past, run);
      }
    }
  }

  Future<void> _next(_Pages draft, bool past, int run) async {
    if (!_valid(run) || !draft.more[past]!) return;
    final int page = draft.pages[past]!;
    final MyAppointmentPage result = await service.mine(past: past, page: page);
    if (!_valid(run)) return;
    final Map<String, MyAppointment> merged = <String, MyAppointment>{
      for (final MyAppointment item in draft.rows[past]!) item.id: item,
    };
    for (final MyAppointment item in result.items.map(_withLocalStatus)) {
      merged[item.id] = item;
      draft.rows[!past]!.removeWhere((other) => other.id == item.id);
    }
    draft.rows[past] = merged.values.toList();
    draft.pages[past] = page + 1;
    draft.more[past] = result.hasMore;
  }

  void _commit(_Pages draft) {
    _rows = draft.rows;
    _pages = draft.pages;
    _more = draft.more;
    _notify();
  }

  bool _valid(int run) => !_disposed && run == _generation;

  MyAppointment _withLocalStatus(MyAppointment item) {
    if (!_cancelledIds.contains(item.id)) return item;
    return MyAppointment(
      id: item.id,
      startsAt: item.startsAt,
      endsAt: item.endsAt,
      status: AppointmentStatus.cancelled,
      advisorName: item.advisorName,
      propertyId: item.propertyId,
      propertyName: item.propertyName,
      thumbnailId: item.thumbnailId,
      notes: item.notes,
      cancelReason: item.cancelReason,
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}

class _Pages {
  _Pages.from(MyAppointmentsController source, {bool reset = false})
    : rows = {
        false: reset ? <MyAppointment>[] : [...source._rows[false]!],
        true: reset ? <MyAppointment>[] : [...source._rows[true]!],
      },
      pages = {
        false: reset ? 1 : source._pages[false]!,
        true: reset ? 1 : source._pages[true]!,
      },
      more = {
        false: reset ? true : source._more[false]!,
        true: reset ? true : source._more[true]!,
      };

  final Map<bool, List<MyAppointment>> rows;
  final Map<bool, int> pages;
  final Map<bool, bool> more;

  bool hasMore(AppointmentListTab tab) => tab == AppointmentListTab.cancelled
      ? more[false]! || more[true]!
      : more[tab == AppointmentListTab.past]!;
}
