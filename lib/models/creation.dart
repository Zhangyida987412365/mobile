class Creation {
  final String id;
  final String prompt;
  final String html;
  final String author;
  final String title;
  final int views;
  final int likes;
  final int favorites;

  Creation({
    required this.id, 
    required this.prompt, 
    required this.html,
    required this.author,
    required this.title,
    this.views = 0,
    this.likes = 0,
    this.favorites = 0,
  });

  factory Creation.fromJson(Map<String, dynamic> json) {
    String promptStr = json['prompt'] ?? '';
    return Creation(
      id: json['id'] ?? '',
      prompt: promptStr,
      html: json['html'] ?? '',
      title: promptStr.length > 15 ? promptStr.substring(0, 15) + "..." : (promptStr.isEmpty ? "Aippy 游戏" : promptStr),
      author: json['author'] ?? "Aippy 官方创作者", 
      views: json['views'] ?? 0,
      likes: json['likes'] ?? 0,
      favorites: json['favorites'] ?? 0,
    );
  }
}
