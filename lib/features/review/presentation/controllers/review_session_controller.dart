import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/review_repository.dart';

enum ReviewPhase { loading, empty, answering, revealed, finished, failure }

class ReviewSessionState {
  const ReviewSessionState({
    this.phase = ReviewPhase.loading,
    this.items = const [],
    this.index = 0,
    this.revealedOptionId,
    this.correctCount = 0,
    this.errorCode,
  });

  final ReviewPhase phase;
  final List<ReviewItem> items;
  final int index;
  final String? revealedOptionId;
  final int correctCount;
  final String? errorCode;

  ReviewItem? get current => index < items.length ? items[index] : null;
  int get total => items.length;
  bool get isLast => index >= items.length - 1;

  ReviewSessionState copyWith({
    ReviewPhase? phase,
    List<ReviewItem>? items,
    int? index,
    String? revealedOptionId,
    int? correctCount,
    String? errorCode,
    bool clearReveal = false,
    bool clearError = false,
  }) {
    return ReviewSessionState(
      phase: phase ?? this.phase,
      items: items ?? this.items,
      index: index ?? this.index,
      revealedOptionId: clearReveal
          ? null
          : revealedOptionId ?? this.revealedOptionId,
      correctCount: correctCount ?? this.correctCount,
      errorCode: clearError ? null : errorCode ?? this.errorCode,
    );
  }
}

class ReviewSessionController extends StateNotifier<ReviewSessionState> {
  ReviewSessionController(this._repository) : super(const ReviewSessionState());

  final ReviewRepository _repository;

  Future<void> start() async {
    state = const ReviewSessionState(phase: ReviewPhase.loading);
    try {
      final items = await _repository.fetchDue();
      if (!mounted) return;
      state = items.isEmpty
          ? const ReviewSessionState(phase: ReviewPhase.empty)
          : ReviewSessionState(phase: ReviewPhase.answering, items: items);
    } on ApiException catch (error) {
      if (!mounted) return;
      state = ReviewSessionState(
        phase: ReviewPhase.failure,
        errorCode: error.code,
      );
    }
  }

  void reveal(String optionId) {
    if (state.phase != ReviewPhase.answering) return;
    state = state.copyWith(
      phase: ReviewPhase.revealed,
      revealedOptionId: optionId,
    );
  }

  /// Records the grade for the current card and advances (or finishes).
  Future<void> next() async {
    final current = state.current;
    if (current == null || state.phase != ReviewPhase.revealed) return;
    final correct = current.options
        .where((option) => option.id == state.revealedOptionId)
        .any((option) => option.isCorrect);
    try {
      await _repository.answer(current.id, correct: correct);
    } on ApiException catch (error) {
      if (!mounted) return;
      state = state.copyWith(phase: ReviewPhase.failure, errorCode: error.code);
      return;
    }
    if (!mounted) return;
    final nextIndex = state.index + 1;
    final done = nextIndex >= state.items.length;
    state = state.copyWith(
      phase: done ? ReviewPhase.finished : ReviewPhase.answering,
      index: done ? state.index : nextIndex,
      correctCount: state.correctCount + (correct ? 1 : 0),
      clearReveal: true,
    );
  }

  /// Restarts the same queue (the server keeps the rescheduled items).
  void restart() {
    state = ReviewSessionState(
      phase: state.items.isEmpty ? ReviewPhase.empty : ReviewPhase.answering,
      items: state.items,
    );
  }
}

final reviewSessionControllerProvider =
    StateNotifierProvider<ReviewSessionController, ReviewSessionState>((ref) {
      return ReviewSessionController(ref.watch(reviewRepositoryProvider));
    });
