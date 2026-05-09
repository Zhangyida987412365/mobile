import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'models/creation.dart';
import 'pages/profile_page.dart';
import 'pages/explore_page.dart';
import 'pages/create_page.dart';
import 'pages/notifications_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aippy Mobile',
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        fontFamily: 'Inter', 
      ),
      home: const GameSwiperPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}



class GameSwiperPage extends StatefulWidget {
  const GameSwiperPage({super.key});

  @override
  State<GameSwiperPage> createState() => _GameSwiperPageState();
}

class _GameSwiperPageState extends State<GameSwiperPage> {
  final PageController _pageController = PageController();
  
  List<Creation> _creations = [];
  bool _isLoading = true;
  String _errorMessage = '';
  bool _showGamepad = false; // 全局手柄开关

  // 分页相关状态
  int _currentPage = 1;
  bool _hasMore = true;
  bool _isLoadingMore = false;
  int _currentIndex = 0; // 当前激活的页面索引

  // 全局唯一原生浏览器与加载状态
  late final WebViewController _rootWebViewController;
  bool _isRootLoading = true;
  Timer? _rootLoadingTimer;

  // 用户的本地交互状态（模拟真实互动）
  final Set<String> _likedIds = {};
  final Set<String> _favoritedIds = {};
  bool _hasUnreadNotifications = false;

  @override
  void initState() {
    super.initState();
    _checkUnreadNotifications();
    
    _rootWebViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            _rootLoadingTimer?.cancel();
            if (mounted) {
              setState(() => _isRootLoading = false);
              _rootWebViewController.runJavaScript('window.dispatchEvent(new Event("resize"));').catchError((_) {});
            }
          },
        ),
      );

    _fetchGames();
  }

  void _loadGameIntoRoot(String html) {
    if (!mounted) return;
    setState(() => _isRootLoading = true);
    _rootLoadingTimer?.cancel();
    _rootLoadingTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() => _isRootLoading = false);
        _rootWebViewController.runJavaScript('window.dispatchEvent(new Event("resize"));').catchError((_) {});
      }
    });
    _rootWebViewController.loadHtmlString(html, baseUrl: 'https://localhost/');
  }

  @override
  void dispose() {
    _rootLoadingTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _fetchGames({bool isLoadMore = false}) async {
    if (isLoadMore) {
      if (!_hasMore || _isLoadingMore) return;
      setState(() => _isLoadingMore = true);
      _currentPage++;
    } else {
      _currentPage = 1;
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });
    }

    try {
      final response = await http.get(
        Uri.parse('http://192.140.182.73:3000/api/creations?page=$_currentPage&limit=10&t=${DateTime.now().millisecondsSinceEpoch}'),
        headers: {
          'Connection': 'close',
          'User-Agent': 'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
          'Accept': 'application/json',
        },
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['creations'] != null) {
          final List<dynamic> list = data['creations'];
          final newItems = list.map((item) => Creation.fromJson(item)).toList();
          
          setState(() {
            if (isLoadMore) {
              _creations.addAll(newItems);
              _isLoadingMore = false;
            } else {
              _creations = newItems;
              _isLoading = false;
              if (_creations.isNotEmpty) {
                _loadGameIntoRoot(_creations.first.html);
              }
            }
            _hasMore = data['hasMore'] ?? false;
          });
        }
      } else {
        setState(() {
          if (!isLoadMore) {
            _errorMessage = '请求失败: ${response.statusCode}';
            _isLoading = false;
          }
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      setState(() {
        if (!isLoadMore) {
          _errorMessage = '无法连接到本地服务器: $e';
          _isLoading = false;
        }
        _isLoadingMore = false;
      });
    }
  }

  String _formatNumber(int num) {
    if (num >= 10000) {
      return '${(num / 10000.0).toStringAsFixed(1)}万';
    }
    return num.toString();
  }

  void _showActionToast(String message) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.white24,
      ),
    );
  }

  void _onPageChanged(int index) {
    if (index != _currentIndex) {
      setState(() {
        _currentIndex = index;
      });
      if (_creations.length > index) {
        _loadGameIntoRoot(_creations[index].html);
      }
    }
    // 当滑到倒数第2个时，触发预加载下一页
    if (index >= _creations.length - 2) {
      _fetchGames(isLoadMore: true);
    }
  }

  // 模拟发送交互请求
  void _toggleLike() {
    if (_creations.isEmpty) return;
    HapticFeedback.selectionClick();
    final id = _creations[_currentIndex].id;
    setState(() {
      if (_likedIds.contains(id)) {
        _likedIds.remove(id);
      } else {
        _likedIds.add(id);
      }
    });
  }

  void _toggleFavorite() {
    if (_creations.isEmpty) return;
    HapticFeedback.selectionClick();
    final id = _creations[_currentIndex].id;
    setState(() {
      if (_favoritedIds.contains(id)) {
        _favoritedIds.remove(id);
      } else {
        _favoritedIds.add(id);
      }
    });
  }

  // 模拟发送按键给全局WebView
  void _simulateKeyEvent(String type, String key, String code, int keyCode) {
    String js = '''
      (function() {
        var event = new KeyboardEvent('$type', {
          key: '$key',
          code: '$code',
          keyCode: $keyCode,
          which: $keyCode,
          bubbles: true
        });
        Object.defineProperty(event, 'keyCode', {get: () => $keyCode});
        Object.defineProperty(event, 'which', {get: () => $keyCode});
        document.dispatchEvent(event);
        window.dispatchEvent(event);
      })();
    ''';
    _rootWebViewController.runJavaScript(js);
  }

  Widget _buildGameButton(IconData icon, String key, String code, int keyCode) {
    return GestureDetector(
      onPanDown: (_) {
        HapticFeedback.lightImpact();
        _simulateKeyEvent('keydown', key, code, keyCode);
      },
      onPanEnd: (_) => _simulateKeyEvent('keyup', key, code, keyCode),
      onPanCancel: () => _simulateKeyEvent('keyup', key, code, keyCode),
      child: Container(
        width: 45, height: 45,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15), 
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.3), width: 1)
        ),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }

  Widget _buildActionTextButton(String text, String key, String code, int keyCode) {
    return GestureDetector(
      onPanDown: (_) {
        HapticFeedback.lightImpact();
        _simulateKeyEvent('keydown', key, code, keyCode);
      },
      onPanEnd: (_) => _simulateKeyEvent('keyup', key, code, keyCode),
      onPanCancel: () => _simulateKeyEvent('keyup', key, code, keyCode),
      child: Container(
        width: 55, height: 55,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2), 
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.4), width: 1),
          boxShadow: [const BoxShadow(color: Colors.white10, blurRadius: 10)]
        ),
        child: Center(
          child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
        ),
      ),
    );
  }

  void _injectAndPlay(Creation creation) {
    // 检查这个游戏是否已经在当前的列表中
    int index = _creations.indexWhere((c) => c.id == creation.id);
    
    if (index != -1) {
      // 如果已经在这个列表里，直接无缝跳过去
      _pageController.jumpToPage(index);
    } else {
      // 如果不在，说明是探索页新刷出来的数据。
      // 我们把它“插队”到当前播放的下一个位置，并平滑切过去。
      setState(() {
        _creations.insert(_currentIndex + 1, creation);
      });
      // 稍微延迟一下等 UI 树更新，然后滑过去
      Future.delayed(const Duration(milliseconds: 50), () {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      });
    }
  }

  void _handleSwipe(DragEndDetails details) {
    if (details.primaryVelocity != null) {
      if (details.primaryVelocity! < -50) {
        HapticFeedback.mediumImpact();
        _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      } else if (details.primaryVelocity! > 50) {
        HapticFeedback.mediumImpact();
        _pageController.previousPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    }
  }

  Future<void> _checkUnreadNotifications() async {
    try {
      final response = await http.get(Uri.parse('http://192.140.182.73:3000/api/mobile-notifications'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          if (mounted) {
            setState(() {
              _hasUnreadNotifications = data['unreadCount'] > 0;
            });
          }
        }
      }
    } catch (e) {
      // 忽略网络错误
    }
  }

  @override
  Widget build(BuildContext context) {
    // 提取当前游戏的ID判断状态
    final currentId = _creations.isNotEmpty ? _creations[_currentIndex].id : '';
    final isLiked = _likedIds.contains(currentId);
    final isFavorited = _favoritedIds.contains(currentId);

    return Scaffold(
      backgroundColor: Colors.black,
      body: _isLoading 
          ? const GhostLoadingWidget()
          : _errorMessage.isNotEmpty
              ? Center(child: Text(_errorMessage, style: const TextStyle(color: Colors.redAccent)))
              : _creations.isEmpty
                  ? const Center(child: Text("没有数据"))
                  : Stack(
                      children: [
                        // 1. 最底层的唯一 WebView 实例，永不销毁，永不重建！彻底告别 OOM 崩溃
                        Positioned(
                          left: 0, right: 0, top: 0, bottom: 180,
                          child: WebViewWidget(controller: _rootWebViewController),
                        ),

                        // 2. 覆盖在上的透明 PageView（仅负责播放幽灵加载动画，完全不拦截触摸！）
                        IgnorePointer(
                          child: PageView.builder(
                            controller: _pageController,
                            scrollDirection: Axis.vertical,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _creations.length,
                            onPageChanged: _onPageChanged,
                            itemBuilder: (context, index) {
                              bool isActive = (index == _currentIndex);
                              if (!isActive || (isActive && _isRootLoading)) {
                                return Container(
                                  color: Colors.black,
                                  child: const GhostLoadingWidget(),
                                );
                              }
                              return const SizedBox.shrink(); // 当前页透明且不占位
                            },
                          ),
                        ),

                        // 3. 顶层：全局悬浮 UI 覆盖层
                        Positioned.fill(
                          child: Stack(
                            children: [
                              // 原有的底部和侧滑区域
                              Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    GestureDetector(
                                      onVerticalDragUpdate: (_) {},
                                      onVerticalDragEnd: _handleSwipe,
                                      behavior: HitTestBehavior.translucent,
                                      child: Container(width: 40),
                                    ),
                                    Expanded(child: IgnorePointer()),
                                    GestureDetector(
                                      onVerticalDragUpdate: (_) {},
                                      onVerticalDragEnd: _handleSwipe,
                                      behavior: HitTestBehavior.translucent,
                                      child: Container(width: 40),
                                    ),
                                  ],
                                )
                              ),

                              GestureDetector(
                                onVerticalDragUpdate: (_) {},
                                onVerticalDragEnd: _handleSwipe,
                                child: Container(
                                  width: double.infinity,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Colors.transparent, Colors.black87, Colors.black],
                                      stops: [0.0, 0.4, 1.0]
                                    )
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                                        child: Row(
                                          children: [
                                            _buildDataIcon(Icons.play_circle_fill, _creations.isNotEmpty ? _formatNumber(_creations[_currentIndex].views) : "0"),
                                            const SizedBox(width: 12),
                                            const Spacer(),
                                            GestureDetector(
                                              onTap: _toggleFavorite,
                                              child: _buildDataIcon(
                                                isFavorited ? Icons.bookmark : Icons.bookmark_outline, 
                                                _creations.isNotEmpty ? _formatNumber(_creations[_currentIndex].favorites + (isFavorited ? 1 : 0)) : "0",
                                                color: isFavorited ? Colors.yellow : Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 16),
                                            GestureDetector(
                                              onTap: _toggleLike,
                                              child: _buildDataIcon(
                                                isLiked ? Icons.favorite : Icons.favorite_outline, 
                                                _creations.isNotEmpty ? _formatNumber(_creations[_currentIndex].likes + (isLiked ? 1 : 0)) : "0",
                                                color: isLiked ? Colors.redAccent : Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 16),
                                            GestureDetector(
                                              onTap: () {
                                                if (_creations.isNotEmpty) {
                                                  final game = _creations[_currentIndex];
                                                  Share.share('https://aippy.com/game/${game.id}');
                                                }
                                              },
                                              child: _buildDataIcon(Icons.reply, "分享"),
                                            ),
                                          ],
                                        ),
                                      ),

                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Stack(
                                              clipBehavior: Clip.none,
                                              children: [
                                                const CircleAvatar(
                                                  radius: 20,
                                                  backgroundImage: NetworkImage('https://picsum.photos/100'),
                                                ),
                                                Positioned(
                                                  bottom: -4,
                                                  right: -4,
                                                  child: GestureDetector(
                                                    onTap: () => _showActionToast("已关注该创作者"),
                                                    child: Container(
                                                      padding: const EdgeInsets.all(2),
                                                      decoration: const BoxDecoration(
                                                        color: Colors.green,
                                                        shape: BoxShape.circle,
                                                      ),
                                                      child: const Icon(Icons.add, size: 12, color: Colors.white),
                                                    ),
                                                  ),
                                                )
                                              ],
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    _creations.isNotEmpty && _pageController.hasClients
                                                        ? _creations[_pageController.page?.round() ?? 0].title
                                                        : "加载中...",
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  Row(
                                                    children: [
                                                      Text(
                                                        "Aippy 官方创作者",
                                                        style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      const Icon(Icons.check_circle, color: Colors.amber, size: 14),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                const Icon(Icons.fullscreen, color: Colors.white, size: 24),
                                                const SizedBox(width: 16),
                                                Row(
                                                  children: const [
                                                    Icon(Icons.shuffle, color: Colors.white, size: 20),
                                                    SizedBox(width: 4),
                                                    Text("438", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                                  ],
                                                )
                                              ],
                                            )
                                          ],
                                        ),
                                      ),

                                      const SizedBox(height: 16),

                                      SafeArea(
                                        top: false,
                                        child: Padding(
                                          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
                                          child: Container(
                                            height: 60,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF1C1C1E),
                                              borderRadius: BorderRadius.circular(30),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                              children: [
                                                GestureDetector(
                                                  onTap: () {},
                                                  child: const Icon(Icons.videogame_asset, color: Colors.white),
                                                ),
                                                GestureDetector(
                                                  onTap: () async {
                                                    final result = await Navigator.push(
                                                      context, 
                                                      MaterialPageRoute(builder: (context) => const ExplorePage())
                                                    );
                                                    if (result != null && result is Creation) {
                                                      _injectAndPlay(result);
                                                    }
                                                  },
                                                  child: const Icon(Icons.explore, color: Colors.white54),
                                                ),
                                                GestureDetector(
                                                  onTap: () async {
                                                    await Navigator.push(context, MaterialPageRoute(builder: (context) => const NotificationsPage()));
                                                    _checkUnreadNotifications();
                                                  },
                                                  child: Stack(
                                                    children: [
                                                      const Icon(Icons.notifications, color: Colors.white54),
                                                      if (_hasUnreadNotifications)
                                                        Positioned(
                                                          right: 0,
                                                          top: 0,
                                                          child: Container(
                                                            width: 8, height: 8,
                                                            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                                          ),
                                                        )
                                                    ],
                                                  ),
                                                ),
                                                GestureDetector(
                                                  onTap: () {
                                                    Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfilePage()));
                                                  },
                                                  child: const Icon(Icons.person, color: Colors.white54),
                                                ),
                                                GestureDetector(
                                                  onTap: () async {
                                                    final result = await Navigator.push(
                                                      context,
                                                      PageRouteBuilder(
                                                        pageBuilder: (context, animation, secondaryAnimation) => const CreatePage(),
                                                        transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                                          const begin = Offset(0.0, 1.0); // 从底部往上滑
                                                          const end = Offset.zero;
                                                          const curve = Curves.easeOutQuart;
                                                          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                                                          return SlideTransition(position: animation.drive(tween), child: child);
                                                        },
                                                      ),
                                                    );
                                                    if (result != null && result is Creation) {
                                                      // 生成完毕后，把新游戏直接插入列表并播放
                                                      _injectAndPlay(result);
                                                    }
                                                  },
                                                  child: Container(
                                                    width: 44,
                                                    height: 44,
                                                    decoration: BoxDecoration(
                                                      color: Colors.white.withOpacity(0.1),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: const Icon(Icons.add, color: Colors.white),
                                                  ),
                                                )
                                              ],
                                            ),
                                          ),
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        // ================= 插入：顶部的游戏 Title 和 Gamepad UI =================
                        if (_creations.isNotEmpty)
                          Positioned(
                            top: 0, left: 0, right: 0,
                            child: Container(
                              padding: const EdgeInsets.only(left: 16, right: 16, top: 40, bottom: 20),
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.black87, Colors.transparent],
                                )
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      _creations[_currentIndex].prompt,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        shadows: [Shadow(color: Colors.black, blurRadius: 4)]
                                      ),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.gamepad, 
                                      color: _showGamepad ? Colors.greenAccent : Colors.white54, 
                                      size: 28
                                    ),
                                    onPressed: () {
                                      setState(() => _showGamepad = !_showGamepad);
                                    },
                                  )
                                ],
                              ),
                            ),
                          ),

                        // 插入：游戏手柄本体
                        if (_showGamepad)
                          Positioned(
                            bottom: 210, left: 16, right: 16,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                SizedBox(
                                  width: 140, height: 140,
                                  child: Stack(
                                    children: [
                                      Positioned(top: 0, left: 47.5, child: _buildGameButton(Icons.arrow_drop_up, 'ArrowUp', 'ArrowUp', 38)),
                                      Positioned(bottom: 0, left: 47.5, child: _buildGameButton(Icons.arrow_drop_down, 'ArrowDown', 'ArrowDown', 40)),
                                      Positioned(top: 47.5, left: 0, child: _buildGameButton(Icons.arrow_left, 'ArrowLeft', 'ArrowLeft', 37)),
                                      Positioned(top: 47.5, right: 0, child: _buildGameButton(Icons.arrow_right, 'ArrowRight', 'ArrowRight', 39)),
                                      Positioned(
                                        top: 60, left: 60,
                                        child: Container(width: 20, height: 20, decoration: const BoxDecoration(color: Colors.white10, shape: BoxShape.circle)),
                                      )
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 20),
                                  child: Row(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 40.0),
                                        child: _buildActionTextButton('B', 'Enter', 'Enter', 13),
                                      ),
                                      const SizedBox(width: 15),
                                      _buildActionTextButton('A', ' ', 'Space', 32),
                                    ],
                                  ),
                                )
                              ]
                            )
                          ),
                        // ================= 插入结束 =================
                            ],
                          ),
                        ),
                      ],
                    ),
    );
  }

  Widget _buildDataIcon(IconData icon, String text, {Color color = Colors.white}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}

// ==========================================
// 👻 幽灵加载动画组件
// ==========================================
class GhostLoadingWidget extends StatefulWidget {
  const GhostLoadingWidget({super.key});

  @override
  State<GhostLoadingWidget> createState() => _GhostLoadingWidgetState();
}

class _GhostLoadingWidgetState extends State<GhostLoadingWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this, 
      duration: const Duration(milliseconds: 1000)
    )..repeat(reverse: true);
    
    // 幽灵上下浮动的幅度 (-15 到 15)
    _animation = Tween<double>(begin: -15, end: 15).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine)
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black, // 纯黑背景完美遮住 WebView 未加载完的白屏或卡顿
      child: Center(
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, _animation.value), // 只在 Y 轴平移
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("👻", style: TextStyle(fontSize: 70)),
                  SizedBox(height: 16),
                  Text(
                    "召唤游戏中...", 
                    style: TextStyle(
                      color: Colors.white70, 
                      fontSize: 16, 
                      fontWeight: FontWeight.bold, 
                      letterSpacing: 3
                    )
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
