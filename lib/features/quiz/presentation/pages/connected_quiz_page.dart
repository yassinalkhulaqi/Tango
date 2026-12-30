import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/design_system.dart';
import '../../data/quiz_dto.dart';
import '../../data/quiz_repository.dart';
import '../../domain/quiz_model.dart';
import 'quiz_page.dart';

class ConnectedQuizPage extends ConsumerStatefulWidget {
  const ConnectedQuizPage({super.key, required this.quizId});

  final String quizId;

  @override
  ConsumerState<ConnectedQuizPage> createState() => _ConnectedQuizPageState();
}

class _ConnectedQuizPageState extends ConsumerState<ConnectedQuizPage> {
  Future<QuizAttemptResult?> _submit(List<QuizAnswer> answers) {
    return ref
        .read(quizRepositoryProvider)
        .submitAttempt(quizId: widget.quizId, answers: answers);
  }

  @override
  Widget build(BuildContext context) {
    final quizAsync = ref.watch(quizFutureProvider(widget.quizId));
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AsyncView(
        value: quizAsync,
        loadingMessage: l10n.preparingQuiz,
        errorMessage: l10n.errorMessage,
        emptyTitle: l10n.noQuestions,
        emptyMessage: l10n.quizSoon,
        onRetry: () => ref.invalidate(quizFutureProvider(widget.quizId)),
        isEmpty: (quiz) => quiz == null || quiz.questions.isEmpty,
        builder: (quiz) =>
            QuizPage(questions: quiz!.questions, onSubmit: _submit),
      ),
    );
  }
}
