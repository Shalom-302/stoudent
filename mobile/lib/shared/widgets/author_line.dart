import 'package:flutter/material.dart';

import '../../core/config/app_theme.dart';
import '../../core/utils/time_ago.dart';
import '../../features/community/domain/entities/author.dart';

/// Initiale dans un rond : les membres n'ont pas de photo, le pseudo suffit
/// à les distinguer.
class AuthorAvatar extends StatelessWidget {
  const AuthorAvatar({super.key, required this.pseudo, this.size = 36});

  final String pseudo;
  final double size;

  @override
  Widget build(BuildContext context) {
    final name = pseudo.trim();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.ink,
          shape: BoxShape.circle,
        ),
        child: Text(
          name.isEmpty ? '?' : name.characters.first.toUpperCase(),
          style: TextStyle(
            color: AppColors.surface,
            fontSize: size * 0.4,
            fontWeight: FontWeight.w600,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Étiquette « PROF » d'un professeur vérifié.
class TeacherBadge extends StatelessWidget {
  const TeacherBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.school_rounded, size: 11, color: AppColors.surface),
          SizedBox(width: 3),
          Text(
            'PROF',
            style: TextStyle(
              color: AppColors.surface,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Qui a écrit, sur une ligne : pseudo, « PROF », réputation, filière,
/// niveau et ancienneté de la publication.
class AuthorLine extends StatelessWidget {
  const AuthorLine({super.key, required this.author, required this.time});

  final Author author;
  final DateTime time;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          author.pseudo,
          style: small?.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (author.isTeacher) const TeacherBadge(),
        Tooltip(
          message: 'Réputation',
          child: Text(
            '${author.reputation}',
            style: small?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        if (author.studyLine != null) Text('· ${author.studyLine}', style: small),
        Text('· ${timeAgo(time)}', style: small),
      ],
    );
  }
}

/// En-tête d'une publication, comme sur un réseau social : avatar, pseudo
/// et réputation, puis filière, niveau et ancienneté. [trailing] se place à
/// droite (filière de la question, badges d'une réponse).
class PostHeader extends StatelessWidget {
  const PostHeader({
    super.key,
    required this.author,
    required this.time,
    this.trailing,
  });

  final Author author;
  final DateTime time;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final study = author.studyLine;
    return Row(
      children: [
        AuthorAvatar(pseudo: author.pseudo),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      author.pseudo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                  ),
                  if (author.isTeacher) ...[
                    const SizedBox(width: 6),
                    const TeacherBadge(),
                  ],
                  const SizedBox(width: 6),
                  Tooltip(
                    message: 'Réputation',
                    child: Text(
                      '${author.reputation}',
                      style: textTheme.bodySmall?.copyWith(fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                study == null ? timeAgo(time) : '$study · ${timeAgo(time)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}
