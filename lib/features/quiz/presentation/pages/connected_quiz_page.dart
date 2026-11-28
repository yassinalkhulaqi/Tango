import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/design_system.dart';
import '../../data/quiz_repository.dart';
import 'quiz_page.dart';

class ConnectedQuizPage extends ConsumerStatefulWidget {
  const ConnectedQuizPage({super.key, required this.quizId});

  final String quizId;

  @override
  ConsumerState<ConnectedQuizPage> createState() => _ConnectedQuizPageState();
}

class _ConnectedQuizPageState extends ConsumerState<ConnectedQuizPage> {
  Future<void> _submit(List<int?> answers) async {
    await ref
        .read(quizRepositoryProvider)
        .submitAttempt(quizId: widget.quizId, answers: answers);
  }

  @override
  Widget build(BuildContext context) {
    final quizAsync = ref.watch(quizFutureProvider(widget.quizId));
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: quizAsync.when(
        loading: () => AppLoadingView(message: l10n.preparingQuiz),
        error: (error, _) => AppErrorView(
          message: l10n.errorMessage,
          onRetry: () => ref.invalidate(quizFutureProvider(widget.quizId)),
        ),
        data: (quiz) {
          if (quiz == null || quiz.questions.isEmpty) {
            return AppEmptyView(
              title: l10n.noQuestions,
              message: l10n.quizSoon,
            );
          }
          return QuizPage(questions: quiz.questions, onFinished: _submit);
        },
      ),
    );
  }
}
