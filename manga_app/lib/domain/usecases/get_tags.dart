import '../entities/tag.dart';
import '../repositories/manga_repository.dart';

class GetTags {
  const GetTags(this._mangaRepository);

  final MangaRepository _mangaRepository;

  Future<List<Tag>> execute({required String sourceId}) {
    return _mangaRepository.getTags(sourceId: sourceId);
  }
}