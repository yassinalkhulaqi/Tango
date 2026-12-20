import 'dart:async';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/search_history.dart';
import '../../data/search_repository.dart';

enum SearchPhase { idle, debouncing, loading, success, empty, failure }

class SearchState {
  const SearchState({
    this.query = '',
    this.phase = SearchPhase.idle,
    this.results,
    this.history = const [],
    this.errorCode,
  });

  final String query;
  final SearchPhase phase;
  final SearchResults? results;
  final List<String> history;
  final String? errorCode;

  bool get isBusy =>
      phase == SearchPhase.debouncing || phase == SearchPhase.loading;

  SearchState copyWith({
    String? query,
    SearchPhase? phase,
    SearchResults? results,
    List<String>? history,
    String? errorCode,
    bool clearError = false,
    bool clearResults = false,
  }) {
    return SearchState(
      query: query ?? this.query,
      phase: phase ?? this.phase,
      results: clearResults ? null : results ?? this.results,
      history: history ?? this.history,
      errorCode: clearError ? null : errorCode ?? this.errorCode,
    );
  }
}

class SearchController extends StateNotifier<SearchState> {
  SearchController(
    this._repository,
    this._historyLoader, {
    this.debounce = const Duration(milliseconds: 300),
    this.minQueryLength = 2,
  }) : super(const SearchState());

  final SearchRepository _repository;
  final Future<SearchHistoryStore> Function() _historyLoader;
  final Duration debounce;
  final int minQueryLength;

  Timer? _debounceTimer;
  int _sequence = 0;
  SearchHistoryStore? _history;

  Future<SearchHistoryStore> _historyStore() async {
    return _history ??= await _historyLoader();
  }

  Future<void> loadHistory() async {
    if (state.history.isNotEmpty) return;
    final history = await _historyStore();
    if (!mounted) return;
    state = state.copyWith(history: history.read());
  }

  /// Called on every keystroke: debounces, then runs the search. A shorter
  /// query cancels any pending request and returns to the idle state.
  void onQueryChanged(String raw) {
    final query = raw.trim();
    _debounceTimer?.cancel();
    if (query.length < minQueryLength) {
      _sequence++;
      state = state.copyWith(
        query: query,
        phase: SearchPhase.idle,
        clearResults: true,
        clearError: true,
      );
      return;
    }
    state = state.copyWith(
      query: query,
      phase: SearchPhase.debouncing,
      clearError: true,
    );
    _debounceTimer = Timer(debounce, () => _run(query));
  }

  /// Immediate search (keyboard submit) that also records the term.
  Future<void> submit(String raw) async {
    final query = raw.trim();
    if (query.length < minQueryLength) return;
    _debounceTimer?.cancel();
    await _run(query);
    final history = await (await _historyStore()).add(query);
    if (!mounted) return;
    state = state.copyWith(history: history);
  }

  Future<void> selectHistory(String query) async {
    state = state.copyWith(query: query);
    await submit(query);
  }

  Future<void> clearHistory() async {
    await (await _historyStore()).clear();
    if (!mounted) return;
    state = state.copyWith(history: const []);
  }

  Future<void> retry() => _run(state.query);

  Future<void> _run(String query) async {
    final sequence = ++_sequence;
    state = state.copyWith(
      query: query,
      phase: SearchPhase.loading,
      clearError: true,
    );
    try {
      final results = await _repository.search(query);
      // Drop responses that arrived after a newer query was issued.
      if (!mounted || sequence != _sequence) return;
      state = state.copyWith(
        phase: results.isEmpty ? SearchPhase.empty : SearchPhase.success,
        results: results,
      );
    } on ApiException catch (error) {
      if (!mounted || sequence != _sequence) return;
      state = state.copyWith(phase: SearchPhase.failure, errorCode: error.code);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}

final searchControllerProvider =
    StateNotifierProvider<SearchController, SearchState>((ref) {
      return SearchController(
        ref.watch(searchRepositoryProvider),
        () => ref.read(searchHistoryStoreProvider.future),
      );
    });
