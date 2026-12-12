/// Normalização de texto para a pesquisa de DMs/conexões:
/// minúsculas, sem acentos e sem `@` inicial (ex.: "@João" -> "joao").
class DmSearchHelper {
  static const _from = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
  static const _to = 'aaaaaaceeeeiiiinooooouuuuyy';

  static String normalize(String? value) {
    final lower = (value ?? '').trim().toLowerCase();
    final buffer = StringBuffer();
    for (final ch in lower.split('')) {
      final i = _from.indexOf(ch);
      buffer.write(i >= 0 ? _to[i] : ch);
    }
    final result = buffer.toString();
    return result.startsWith('@') ? result.substring(1) : result;
  }

  /// `true` se o nome ou o username do contacto contém a pesquisa.
  static bool contactMatches(Map<String, dynamic> contact, String query) {
    final q = normalize(query);
    if (q.isEmpty) return true;
    final name = normalize(
      (contact['name'] ?? contact['player_name'] ?? '').toString(),
    );
    final username = normalize((contact['username'] ?? '').toString());
    return name.contains(q) || username.contains(q);
  }

  /// Id do utilizador do contacto (como String), ou '' se não existir.
  static String contactId(Map<String, dynamic> contact) =>
      (contact['id'] ?? contact['user_id'] ?? '').toString().trim();
}
