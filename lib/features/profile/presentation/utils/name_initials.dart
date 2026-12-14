/// Initials shown inside an avatar.
///
/// Two words or more give the first and last initial
/// (`Syelly Nawilna Imroatus Sholikha` → `SS`); a single word gives its first
/// letter; a blank name gives `?`.
String nameInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'))
    ..removeWhere((part) => part.isEmpty);
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

/// First letter only, for the single-letter avatar on Profil saya.
String nameInitial(String name) => nameInitials(name).substring(0, 1);
