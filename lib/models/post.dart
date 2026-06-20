class Post {
  final String id;
  final DateTime createdAt;

  final String mediaThumbUrl;
  final String mediaMobileUrl;
  final String mediaRawUrl;

  final int likeCount;
  final bool isLiked;

  const Post({
    required this.id,
    required this.createdAt,
    required this.mediaThumbUrl,
    required this.mediaMobileUrl,
    required this.mediaRawUrl,
    required this.likeCount,
    required this.isLiked,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      mediaThumbUrl: json['media_thumb_url'] as String,
      mediaMobileUrl: json['media_mobile_url'] as String,
      mediaRawUrl: json['media_raw_url'] as String,
      likeCount: (json['like_count'] as num).toInt(),
      isLiked: json['is_liked'] as bool? ?? false,
    );
  }

  Post copyWith({
    int? likeCount,
    bool? isLiked,
  }) {
    return Post(
      id: id,
      createdAt: createdAt,
      mediaThumbUrl: mediaThumbUrl,
      mediaMobileUrl: mediaMobileUrl,
      mediaRawUrl: mediaRawUrl,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
    );
  }
}
