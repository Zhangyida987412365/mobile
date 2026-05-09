import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/creation.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final ScrollController _scrollController = ScrollController();
  List<Creation> _creations = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 1;

  List<Color> _getGradientColors(String id) {
    // 基于 ID 生成稳定的渐变色彩，让每个游戏都有固定的漂亮背景
    final int hash = id.hashCode;
    final List<List<Color>> palettes = [
      [const Color(0xFF2C3E50), const Color(0xFF3498DB)], // 深蓝
      [const Color(0xFF8E2DE2), const Color(0xFF4A00E0)], // 紫色
      [const Color(0xFF1D976C), const Color(0xFF93F9B9)], // 绿色
      [const Color(0xFFEB3349), const Color(0xFFF45C43)], // 橙红
      [const Color(0xFF4CB8C4), const Color(0xFF3CD3AD)], // 青色
      [const Color(0xFF1F1C2C), const Color(0xFF928DAB)], // 灰紫
      [const Color(0xFFB92B27), const Color(0xFF1565C0)], // 红蓝交织
      [const Color(0xFF373B44), const Color(0xFF4286F4)], // 科技蓝
    ];
    return palettes[hash.abs() % palettes.length];
  }

  @override
  void initState() {
    super.initState();
    _fetchGames();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
        _fetchGames(isLoadMore: true);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchGames({bool isLoadMore = false}) async {
    if (isLoadMore) {
      if (!_hasMore || _isLoadingMore) return;
      setState(() => _isLoadingMore = true);
      _currentPage++;
    } else {
      _currentPage = 1;
      setState(() => _isLoading = true);
    }

    try {
      final response = await http.get(
        Uri.parse('http://192.140.182.73:3000/api/creations?page=$_currentPage&limit=16&t=${DateTime.now().millisecondsSinceEpoch}'),
        headers: {
          'Connection': 'close',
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
            }
            _hasMore = data['hasMore'] ?? false;
          });
        }
      } else {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('探索游戏', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : RefreshIndicator(
              onRefresh: () => _fetchGames(isLoadMore: false),
              color: Colors.black,
              backgroundColor: Colors.white,
              child: GridView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.72, // 控制网格比例，让封面显得修长一些
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: _creations.length + (_hasMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _creations.length) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: CircularProgressIndicator(color: Colors.white54, strokeWidth: 2),
                      ),
                    );
                  }
                  
                  final creation = _creations[index];
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(context, creation); // 把选中的游戏数据传回主页
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1C1E),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white10, width: 0.5),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: _getGradientColors(creation.id),
                                    ),
                                  ),
                                  padding: const EdgeInsets.all(12),
                                  child: Text(
                                    creation.prompt.isNotEmpty ? creation.prompt : '<!DOCTYPE html>\n<html>\n<body>\n  <canvas></canvas>\n</body>\n</html>',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.8),
                                      fontSize: 10,
                                      height: 1.4,
                                      fontFamily: 'monospace', // 使用等宽代码字体，增加极客感
                                      letterSpacing: 0.5,
                                    ),
                                    maxLines: 9,
                                    overflow: TextOverflow.fade,
                                  ),
                                ),
                                Positioned(
                                  bottom: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.play_arrow, color: Colors.white, size: 12),
                                        const SizedBox(width: 2),
                                        Text(_formatNumber(creation.views), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                                )
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  creation.title,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14, height: 1.2),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const CircleAvatar(
                                      radius: 8,
                                      backgroundImage: NetworkImage('https://picsum.photos/100'), // 头像占位
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        creation.author,
                                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const Icon(Icons.favorite_outline, color: Colors.white54, size: 12),
                                    const SizedBox(width: 3),
                                    Text(_formatNumber(creation.likes), style: const TextStyle(color: Colors.white54, fontSize: 11)),
                                  ],
                                )
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
