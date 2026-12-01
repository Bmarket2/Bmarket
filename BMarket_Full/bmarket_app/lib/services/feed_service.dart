import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FeedService {
  final SupabaseClient _db = Supabase.instance.client;

  // Mengambil video Feed dan data profil, toko, produk serta interaksi.
  Future<List<Map<String, dynamic>>> getFeed() async {
    final videos = await _db
        .from('bmarket_feed_videos')
        .select()
        .eq('status', 'published')
        .order('created_at', ascending: false);

    final List<Map<String, dynamic>> result = [];

    for (final raw in videos) {
      final video = Map<String, dynamic>.from(raw);
      final creatorId = video['creator_id']?.toString();
      final videoId = video['id']?.toString();

      if (videoId == null) continue;

      Map<String, dynamic>? profile;
      Map<String, dynamic>? store;
      Map<String, dynamic>? product;

      if (creatorId != null) {
        profile = await _db
            .from('profiles')
            .select()
            .eq('id', creatorId)
            .maybeSingle();

        store = await _db
            .from('bmarket_stores')
            .select()
            .eq('owner_id', creatorId)
            .maybeSingle();
      }

      final productId = video['product_id']?.toString();

      if (productId != null) {
        product = await _db
            .from('bmarket_products')
            .select()
            .eq('id', productId)
            .maybeSingle();
      }

      final likes = await _db
          .from('bmarket_feed_likes')
          .select('id')
          .eq('video_id', videoId);

      final comments = await _db
          .from('bmarket_feed_comments')
          .select('id')
          .eq('video_id', videoId);

      final user = _db.auth.currentUser;
      var liked = false;

      if (user != null) {
        final myLike = await _db
            .from('bmarket_feed_likes')
            .select('id')
            .eq('video_id', videoId)
            .eq('user_id', user.id)
            .maybeSingle();

        liked = myLike != null;
      }

      video['profile'] = profile;
      video['store'] = store;
      video['product'] = product;
      video['like_count'] = likes.length;
      video['comment_count'] = comments.length;
      video['liked'] = liked;

      result.add(video);
    }

    return result;
  }

  // Upload video ke Storage Supabase.
  Future<String> uploadVideo(XFile file) async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final extension = file.name.split('.').last.toLowerCase();

    const allowed = ['mp4', 'webm', 'mov'];
    if (!allowed.contains(extension)) {
      throw Exception('Format video harus MP4, WebM, atau MOV.');
    }

    final mimeTypes = {
      'mp4': 'video/mp4',
      'webm': 'video/webm',
      'mov': 'video/quicktime',
    };

    final fileName = '${DateTime.now().microsecondsSinceEpoch}.$extension';
    final path = '${user.id}/$fileName';

    await _db.storage.from('bmarket-feed-videos').uploadBinary(
          path,
          await file.readAsBytes(),
          fileOptions: FileOptions(
            contentType: mimeTypes[extension],
            upsert: false,
          ),
        );

    return _db.storage.from('bmarket-feed-videos').getPublicUrl(path);
  }

  // Membuat video Feed.
  Future<Map<String, dynamic>> createVideo({
    required String videoUrl,
    String caption = '',
    String? productId,
    String? storeId,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final result = await _db
        .from('bmarket_feed_videos')
        .insert({
          'creator_id': user.id,
          'video_url': videoUrl,
          'caption': caption.trim(),
          'product_id': productId,
          'store_id': storeId,
          'status': 'published',
        })
        .select()
        .single();

    return Map<String, dynamic>.from(result);
  }

  // Like dan unlike.
  Future<void> toggleLike(String videoId) async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final existing = await _db
        .from('bmarket_feed_likes')
        .select('id')
        .eq('video_id', videoId)
        .eq('user_id', user.id)
        .maybeSingle();

    if (existing != null) {
      await _db
          .from('bmarket_feed_likes')
          .delete()
          .eq('video_id', videoId)
          .eq('user_id', user.id);
    } else {
      await _db.from('bmarket_feed_likes').insert({
        'video_id': videoId,
        'user_id': user.id,
      });
    }
  }

  // Mengambil komentar.
  Future<List<Map<String, dynamic>>> getComments(
    String videoId,
  ) async {
    final rows = await _db
        .from('bmarket_feed_comments')
        .select()
        .eq('video_id', videoId)
        .order('created_at');

    final List<Map<String, dynamic>> result = [];

    for (final raw in rows) {
      final comment = Map<String, dynamic>.from(raw);
      final userId = comment['user_id']?.toString();

      if (userId != null) {
        comment['profile'] =
            await _db.from('profiles').select().eq('id', userId).maybeSingle();
      }

      result.add(comment);
    }

    return result;
  }

  // Mengirim komentar.
  Future<void> addComment({
    required String videoId,
    required String comment,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    if (comment.trim().isEmpty) return;

    await _db.from('bmarket_feed_comments').insert({
      'video_id': videoId,
      'user_id': user.id,
      'comment': comment.trim(),
    });
  }

  // Menghapus komentar milik pengguna.
  Future<void> deleteComment(String commentId) async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    await _db
        .from('bmarket_feed_comments')
        .delete()
        .eq('id', commentId)
        .eq('user_id', user.id);
  }

  // Mengikuti atau berhenti mengikuti kreator.
  Future<void> toggleFollow(String creatorId) async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    if (user.id == creatorId) {
      throw Exception('Anda tidak dapat mengikuti akun sendiri.');
    }

    final existing = await _db
        .from('bmarket_feed_follows')
        .select('id')
        .eq('follower_id', user.id)
        .eq('following_id', creatorId)
        .maybeSingle();

    if (existing != null) {
      await _db
          .from('bmarket_feed_follows')
          .delete()
          .eq('follower_id', user.id)
          .eq('following_id', creatorId);
    } else {
      await _db.from('bmarket_feed_follows').insert({
        'follower_id': user.id,
        'following_id': creatorId,
      });
    }
  }

  // Memeriksa apakah pengguna sedang mengikuti kreator.
  Future<bool> isFollowing(String creatorId) async {
    final user = _db.auth.currentUser;
    if (user == null) return false;

    final row = await _db
        .from('bmarket_feed_follows')
        .select('id')
        .eq('follower_id', user.id)
        .eq('following_id', creatorId)
        .maybeSingle();

    return row != null;
  }

  // Mengambil produk aktif untuk tautan video.
  Future<List<Map<String, dynamic>>> getProducts() async {
    final rows = await _db
        .from('bmarket_products')
        .select('id, name, price, image_url, store_id, stock')
        .eq('status', 'active')
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  // Mengambil profil kreator.
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    final result =
        await _db.from('profiles').select().eq('id', userId).maybeSingle();

    if (result == null) return null;
    return Map<String, dynamic>.from(result);
  }

  // Menghitung pengikut.
  Future<int> getFollowerCount(String userId) async {
    final rows = await _db
        .from('bmarket_feed_follows')
        .select('id')
        .eq('following_id', userId);

    return rows.length;
  }

  // Menghitung akun yang diikuti.
  Future<int> getFollowingCount(String userId) async {
    final rows = await _db
        .from('bmarket_feed_follows')
        .select('id')
        .eq('follower_id', userId);

    return rows.length;
  }

  // Mengambil video milik kreator.
  Future<List<Map<String, dynamic>>> getCreatorVideos(
    String userId,
  ) async {
    final rows = await _db
        .from('bmarket_feed_videos')
        .select()
        .eq('creator_id', userId)
        .eq('status', 'published')
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }
}
