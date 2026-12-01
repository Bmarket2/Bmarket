import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../core/theme/app_theme.dart';
import '../services/feed_service.dart';

class HomeFeedStrip extends StatefulWidget {
  const HomeFeedStrip({super.key});

  @override
  State<HomeFeedStrip> createState() => _HomeFeedStripState();
}

class _HomeFeedStripState extends State<HomeFeedStrip> {
  final FeedService service = FeedService();
  late Future<List> feedFuture;
  final Map<String, bool> following = {};
  bool uploading = false;

  @override
  void initState() {
    super.initState();
    feedFuture = loadFeed();
  }

  Future<List> loadFeed() async {
    final videos = await service.getFeed();
    final user = Supabase.instance.client.auth.currentUser;

    if (user != null) {
      for (final video in videos) {
        final creatorId = video['creator_id']?.toString();
        if (creatorId != null && creatorId != user.id) {
          following[creatorId] = await service.isFollowing(creatorId);
        }
      }
    }

    return videos;
  }

  void reload() {
    setState(() {
      following.clear();
      feedFuture = loadFeed();
    });
  }

  void message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<bool> requireLogin() async {
    if (Supabase.instance.client.auth.currentUser != null) return true;
    message('Silakan login terlebih dahulu untuk menggunakan fitur Feed.');
    return false;
  }

  Future<void> toggleLike(Map<String, dynamic> video) async {
    if (!await requireLogin()) return;

    final id = video['id'].toString();
    final wasLiked = video['liked'] == true;
    final oldCount = (video['like_count'] as num?)?.toInt() ?? 0;

    setState(() {
      video['liked'] = !wasLiked;
      video['like_count'] = oldCount + (wasLiked ? -1 : 1);
    });

    try {
      await service.toggleLike(id);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        video['liked'] = wasLiked;
        video['like_count'] = oldCount;
      });
      message('Gagal memperbarui like: $e');
    }
  }

  Future<void> toggleFollow(String creatorId) async {
    if (!await requireLogin()) return;

    final user = Supabase.instance.client.auth.currentUser!;
    if (creatorId == user.id) return;

    final oldValue = following[creatorId] ?? false;
    setState(() => following[creatorId] = !oldValue);

    try {
      await service.toggleFollow(creatorId);
    } catch (e) {
      if (!mounted) return;
      setState(() => following[creatorId] = oldValue);
      message('Gagal memperbarui follow: $e');
    }
  }

  Future<void> uploadVideo() async {
    if (!await requireLogin()) return;
    if (uploading) return;

    try {
      final picker = ImagePicker();
      final file = await picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 3),
      );

      if (file == null || !mounted) return;

      setState(() => uploading = true);
      message('Mengunggah video...');

      final url = await service.uploadVideo(file);

      if (!mounted) return;

      final captionController = TextEditingController();
      final caption = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Keterangan video'),
          content: TextField(
            controller: captionController,
            maxLines: 3,
            maxLength: 300,
            decoration: const InputDecoration(
              hintText: 'Tulis keterangan video...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                captionController.text,
              ),
              child: const Text('Terbitkan'),
            ),
          ],
        ),
      );

      captionController.dispose();

      if (caption == null || !mounted) {
        message('Video sudah diunggah, tetapi belum diterbitkan.');
        return;
      }

      await service.createVideo(
        videoUrl: url,
        caption: caption,
      );

      if (!mounted) return;
      reload();
      message('Video berhasil diterbitkan!');
    } catch (e) {
      message('Upload video gagal: $e');
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  void openComments(String videoId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FeedCommentsSheet(videoId: videoId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Video Feed',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(
                tooltip: uploading ? 'Mengunggah video' : 'Buat video',
                onPressed: uploading ? null : uploadVideo,
                icon: uploading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add, size: 28),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List>(
            future: feedFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Feed gagal dimuat.'),
                      TextButton(
                        onPressed: reload,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                );
              }

              final videos = snapshot.data ?? [];

              if (videos.isEmpty) {
                return RefreshIndicator(
                  onRefresh: () async => reload(),
                  child: ListView(
                    children: const [
                      SizedBox(height: 120),
                      Icon(Icons.video_library_outlined, size: 64),
                      SizedBox(height: 12),
                      Center(child: Text('Belum ada video Feed.')),
                      Center(
                          child: Text('Jadilah kreator pertama di BMarket!')),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async => reload(),
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                  itemCount: videos.length,
                  itemBuilder: (context, index) {
                    final video = Map<String, dynamic>.from(videos[index]);
                    final profile =
                        video['profile'] as Map<String, dynamic>? ?? {};
                    final creatorId = video['creator_id']?.toString() ?? '';
                    final currentUser =
                        Supabase.instance.client.auth.currentUser;
                    final isOwnVideo = currentUser?.id == creatorId;
                    final username = profile['username']?.toString() ??
                        profile['name']?.toString() ??
                        'Kreator BMarket';
                    final caption = video['caption']?.toString() ?? '';
                    final videoId = video['id'].toString();

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  AppTheme.green.withValues(alpha: 0.15),
                              child: const Icon(Icons.person),
                            ),
                            title: Text(
                              username,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            trailing: isOwnVideo
                                ? const Text('Video saya')
                                : OutlinedButton(
                                    onPressed: creatorId.isEmpty
                                        ? null
                                        : () => toggleFollow(creatorId),
                                    child: Text(
                                      following[creatorId] == true
                                          ? 'Mengikuti'
                                          : 'Ikuti',
                                    ),
                                  ),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FeedVideoPlayer(video: video),
                                ),
                              );
                            },
                            child: Container(
                              height: 300,
                              width: double.infinity,
                              color: Colors.black,
                              child: const Center(
                                child: Icon(
                                  Icons.play_circle_fill,
                                  color: Colors.white,
                                  size: 64,
                                ),
                              ),
                            ),
                          ),
                          if (caption.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                              child: Text(caption),
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  onPressed: () => toggleLike(video),
                                  icon: Icon(
                                    video['liked'] == true
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: video['liked'] == true
                                        ? Colors.red
                                        : null,
                                  ),
                                ),
                                Text('${video['like_count'] ?? 0}'),
                                const SizedBox(width: 16),
                                IconButton(
                                  onPressed: () => openComments(videoId),
                                  icon: const Icon(Icons.chat_bubble_outline),
                                ),
                                Text('${video['comment_count'] ?? 0}'),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'Putar video',
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            FeedVideoPlayer(video: video),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.play_arrow),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class FeedCommentsSheet extends StatefulWidget {
  final String videoId;

  const FeedCommentsSheet({super.key, required this.videoId});

  @override
  State<FeedCommentsSheet> createState() => _FeedCommentsSheetState();
}

class _FeedCommentsSheetState extends State<FeedCommentsSheet> {
  final FeedService service = FeedService();
  final TextEditingController controller = TextEditingController();
  late Future<List> commentsFuture;
  bool sending = false;

  @override
  void initState() {
    super.initState();
    commentsFuture = service.getComments(widget.videoId);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> sendComment() async {
    final text = controller.text.trim();
    if (text.isEmpty || sending) return;

    if (Supabase.instance.client.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login untuk berkomentar.')),
      );
      return;
    }

    setState(() => sending = true);

    try {
      await service.addComment(
        videoId: widget.videoId,
        comment: text,
      );

      controller.clear();
      setState(() {
        commentsFuture = service.getComments(widget.videoId);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim komentar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Komentar',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: FutureBuilder<List>(
              future: commentsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                      child: Text('Gagal memuat komentar: ${snapshot.error}'));
                }

                final comments = snapshot.data ?? [];

                if (comments.isEmpty) {
                  return const Center(child: Text('Belum ada komentar.'));
                }

                return ListView.builder(
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    final comment = comments[index];
                    final profile =
                        comment['profile'] as Map<String, dynamic>? ?? {};
                    final userId =
                        Supabase.instance.client.auth.currentUser?.id;
                    final isMine = comment['user_id']?.toString() == userId;

                    return ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person),
                      ),
                      title: Text(
                        profile['username']?.toString() ??
                            profile['name']?.toString() ??
                            'Pengguna BMarket',
                      ),
                      subtitle: Text(comment['comment']?.toString() ?? ''),
                      trailing: isMine
                          ? IconButton(
                              tooltip: 'Hapus komentar',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                try {
                                  await service.deleteComment(
                                    comment['id'].toString(),
                                  );
                                  setState(() {
                                    commentsFuture =
                                        service.getComments(widget.videoId);
                                  });
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Gagal menghapus: $e'),
                                      ),
                                    );
                                  }
                                }
                              },
                            )
                          : null,
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              8,
              12,
              MediaQuery.of(context).viewInsets.bottom + 12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      hintText: 'Tulis komentar...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => sendComment(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: sending ? null : sendComment,
                  icon: sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FeedVideoPlayer extends StatefulWidget {
  final Map<String, dynamic> video;

  const FeedVideoPlayer({super.key, required this.video});

  @override
  State<FeedVideoPlayer> createState() => _FeedVideoPlayerState();
}

class _FeedVideoPlayerState extends State<FeedVideoPlayer> {
  late VideoPlayerController controller;
  bool initialized = false;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.video['video_url'].toString()),
    );
    initializeVideo();
  }

  Future<void> initializeVideo() async {
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.play();

      if (mounted) setState(() => initialized = true);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final caption = widget.video['caption']?.toString() ?? '';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Video Feed'),
      ),
      body: Center(
        child: failed
            ? const Text(
                'Video tidak dapat diputar.',
                style: TextStyle(color: Colors.white),
              )
            : initialized
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AspectRatio(
                        aspectRatio: controller.value.aspectRatio,
                        child: VideoPlayer(controller),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          caption,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      IconButton(
                        color: Colors.white,
                        iconSize: 40,
                        onPressed: () {
                          setState(() {
                            if (controller.value.isPlaying) {
                              controller.pause();
                            } else {
                              controller.play();
                            }
                          });
                        },
                        icon: Icon(
                          controller.value.isPlaying
                              ? Icons.pause_circle
                              : Icons.play_circle,
                        ),
                      ),
                    ],
                  )
                : const CircularProgressIndicator(color: Colors.white),
      ),
    );
  }
}
