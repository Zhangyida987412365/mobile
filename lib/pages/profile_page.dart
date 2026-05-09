import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import '../models/creation.dart';
import 'edit_profile_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _tabs = ['自己建的', '玩过的', '点赞过的'];
  final List<String> _modes = ['creations', 'played', 'likes'];
  
  Map<String, List<Creation>> _creationsMap = {'creations': [], 'played': [], 'likes': []};
  Map<String, bool> _loadingMap = {'creations': true, 'played': true, 'likes': true};
  Map<String, int> _countsMap = {'creations': 0, 'played': 0, 'likes': 0};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _loadData(_modes[_tabController.index]);
      }
    });
    // Load initial tab data
    _loadData(_modes[0]);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData(String mode) async {
    setState(() => _loadingMap[mode] = true);
    try {
      final response = await http.get(
        Uri.parse('http://192.140.182.73:3000/api/creations?page=1&limit=20&mode=$mode&userId=cmoutv1ye0000yw9yx80fmhod&t=${DateTime.now().millisecondsSinceEpoch}'),
        headers: {'Connection': 'close', 'Accept': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['creations'] != null) {
          final List<dynamic> list = data['creations'];
          setState(() {
            _creationsMap[mode] = list.map((item) => Creation.fromJson(item)).toList();
            _loadingMap[mode] = false;
            if (data['total'] != null) {
               _countsMap[mode] = data['total'];
            }
          });
        }
      } else {
        setState(() => _loadingMap[mode] = false);
      }
    } catch (e) {
      setState(() => _loadingMap[mode] = false);
    }
  }

  String _formatNumber(int num) {
    if (num >= 10000) return '${(num / 10000).toStringAsFixed(1)}万';
    return num.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('aippy', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: false,
      ),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverToBoxAdapter(
              child: _buildProfileHeader(),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverAppBarDelegate(
                TabBar(
                  controller: _tabController,
                  indicatorColor: Colors.white,
                  indicatorWeight: 3,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white54,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  tabs: List.generate(3, (index) {
                    final mode = _modes[index];
                    final count = _countsMap[mode] ?? 0;
                    return Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_tabs[index]),
                          if (count > 0) ...[
                            const SizedBox(width: 4),
                            Text('$count', style: const TextStyle(fontSize: 12, color: Colors.white54)),
                          ]
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: _modes.map((mode) => _buildGrid(mode)).toList(),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [Colors.blue, Colors.purple]),
                  border: Border.all(color: Colors.black, width: 2),
                  boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 10)]
                ),
                child: const Center(
                  child: Text('U', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                ),
              ),
              const Spacer(),
              _buildStatColumn('0', '获赞'),
              const SizedBox(width: 20),
              _buildStatColumn('0', '关注'),
              const SizedBox(width: 20),
              _buildStatColumn('0', '粉丝'),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Aippy User', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('@user', style: TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 12),
          const Text('这个人很酷，什么也没留下。', style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EditProfilePage(),
                        fullscreenDialog: true, // 以底部弹窗形式打开
                      ),
                    );
                  },
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: const Center(
                      child: Text('编辑个人资料', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 1,
                child: GestureDetector(
                  onTap: () {
                    Share.share('https://aippy.com/@user');
                  },
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: const Center(
                      child: Icon(Icons.share, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String val, String label) {
    return Column(
      children: [
        Text(val, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
      ],
    );
  }

  Widget _buildGrid(String mode) {
    if (_loadingMap[mode] == true) {
      return const Center(child: CircularProgressIndicator(color: Colors.white54));
    }
    
    final list = _creationsMap[mode] ?? [];
    if (list.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.videogame_asset_off, color: Colors.white24, size: 64),
            SizedBox(height: 16),
            Text('这里空空如也', style: TextStyle(color: Colors.white54, fontSize: 16)),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.75,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final game = list[index];
        return GestureDetector(
          onTap: () {
            // Can pass ID to parent to play this game, or push a new GameSwiperPage
          },
          child: Container(
            color: const Color(0xFF1A1A1A),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 封面占位符
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF2A2A35), Color(0xFF151520)],
                    )
                  ),
                  child: Center(
                    child: Icon(Icons.videogame_asset, color: Colors.white.withOpacity(0.1), size: 40),
                  ),
                ),
                // 标题遮罩
                Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black87, Colors.transparent],
                      )
                    ),
                    child: Text(
                      game.title,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                // 播放数
                if (game.views > 0)
                  Positioned(
                    bottom: 6, right: 6,
                    child: Row(
                      children: [
                        const Icon(Icons.play_arrow_outlined, color: Colors.white, size: 12),
                        const SizedBox(width: 2),
                        Text(_formatNumber(game.views), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;
  _SliverAppBarDelegate(this._tabBar);

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: const Color(0xFF0A0A0A),
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
}
