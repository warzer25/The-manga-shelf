import '../domain/entities/tag.dart';

/// Tag names considered adult content.
///
/// Hidden from tag chip rows and the More Filters sheet when the NSFW
/// toggle is off. When NSFW is on, they appear like any other tag.
const kNsfwTagNames = <String>{
  'smut',
  'ecchi',
  'loli',
  'shota',
  'incest',
  'hentai',
  'adult',
  'mature',
  'sexual violence',
};

bool isNsfwTag(Tag tag) {
  return kNsfwTagNames.contains(tag.name.toLowerCase().trim());
}