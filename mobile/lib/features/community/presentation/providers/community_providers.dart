import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/community_mock_datasource.dart';
import '../../data/datasources/community_remote_datasource.dart';
import '../../data/repositories/community_repository_impl.dart';
import '../../domain/repositories/community_repository.dart';
import '../../domain/usecases/answer_usecases.dart';
import '../../domain/usecases/question_usecases.dart';
import '../../domain/usecases/social_usecases.dart';

/// Injection de dépendances de la fonctionnalité « community ».

final communityRemoteDataSourceProvider =
    Provider<CommunityRemoteDataSource>((ref) {
  if (AppEnvironment.useMockData) {
    return CommunityMockDataSource();
  }
  return CommunityRemoteDataSourceImpl(ref.watch(dioProvider));
});

final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  return CommunityRepositoryImpl(ref.watch(communityRemoteDataSourceProvider));
});

// --- Questions ---

final getCommunityMetaUseCaseProvider = Provider(
  (ref) => GetCommunityMetaUseCase(ref.watch(communityRepositoryProvider)),
);

final getQuestionsUseCaseProvider = Provider(
  (ref) => GetQuestionsUseCase(ref.watch(communityRepositoryProvider)),
);

final getQuestionUseCaseProvider = Provider(
  (ref) => GetQuestionUseCase(ref.watch(communityRepositoryProvider)),
);

final askQuestionUseCaseProvider = Provider(
  (ref) => AskQuestionUseCase(ref.watch(communityRepositoryProvider)),
);

final updateQuestionUseCaseProvider = Provider(
  (ref) => UpdateQuestionUseCase(ref.watch(communityRepositoryProvider)),
);

final deleteQuestionUseCaseProvider = Provider(
  (ref) => DeleteQuestionUseCase(ref.watch(communityRepositoryProvider)),
);

final shareQuestionUseCaseProvider = Provider(
  (ref) => ShareQuestionUseCase(ref.watch(communityRepositoryProvider)),
);

final uploadImageUseCaseProvider = Provider(
  (ref) => UploadImageUseCase(ref.watch(communityRepositoryProvider)),
);

// --- Réponses ---

final postAnswerUseCaseProvider = Provider(
  (ref) => PostAnswerUseCase(ref.watch(communityRepositoryProvider)),
);

final updateAnswerUseCaseProvider = Provider(
  (ref) => UpdateAnswerUseCase(ref.watch(communityRepositoryProvider)),
);

final deleteAnswerUseCaseProvider = Provider(
  (ref) => DeleteAnswerUseCase(ref.watch(communityRepositoryProvider)),
);

final toggleAcceptAnswerUseCaseProvider = Provider(
  (ref) => ToggleAcceptAnswerUseCase(ref.watch(communityRepositoryProvider)),
);

final toggleThanksUseCaseProvider = Provider(
  (ref) => ToggleThanksUseCase(ref.watch(communityRepositoryProvider)),
);

final toggleEndorseUseCaseProvider = Provider(
  (ref) => ToggleEndorseUseCase(ref.watch(communityRepositoryProvider)),
);

// --- Votes, « j'aime », commentaires, signalements ---

final castVoteUseCaseProvider = Provider(
  (ref) => CastVoteUseCase(ref.watch(communityRepositoryProvider)),
);

final getLikersUseCaseProvider = Provider(
  (ref) => GetLikersUseCase(ref.watch(communityRepositoryProvider)),
);

final getCommentsUseCaseProvider = Provider(
  (ref) => GetCommentsUseCase(ref.watch(communityRepositoryProvider)),
);

final postCommentUseCaseProvider = Provider(
  (ref) => PostCommentUseCase(ref.watch(communityRepositoryProvider)),
);

final deleteCommentUseCaseProvider = Provider(
  (ref) => DeleteCommentUseCase(ref.watch(communityRepositoryProvider)),
);

final reportContentUseCaseProvider = Provider(
  (ref) => ReportContentUseCase(ref.watch(communityRepositoryProvider)),
);
