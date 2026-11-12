import 'package:equatable/equatable.dart';

/// A MangaDex tag. Each has a stable UUID; search filters by IDs.
///
/// Groups (from MangaDex):
///   - 'genre'         (Action, Romance, ...)
///   - 'theme'         (Isekai, School Life, ...)
///   - 'format'        (Oneshot, 4-Koma, ...)
///   - 'demographic'   (Shounen, Seinen, Josei, Shoujo)
class Tag extends Equatable {
  const Tag({
    required this.id,
    required this.name,
    required this.group,
  });

  final String id;
  final String name;
  final String group;

  @override
  List<Object?> get props => [id, name, group];
}