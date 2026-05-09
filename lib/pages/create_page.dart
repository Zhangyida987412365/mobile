import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/creation.dart';

class CreatePage extends StatefulWidget {
  const CreatePage({super.key});

  @override
  State<CreatePage> createState() => _CreatePageState();
}

class _CreatePageState extends State<CreatePage> with SingleTickerProviderStateMixin {
  final TextEditingController _promptController = TextEditingController();
  bool _isGenerating = false;
  
  // 灵感标签
  final List<String> _inspirations = [
    "🎲 像素风地牢冒险",
    "🏎️ 极速物理漂移赛车",
    "🍉 合成大西瓜变种",
    "👻 沉浸式恐怖解谜",
    "⚔️ 割草无双生存",
    "🧩 三消策略方块",
  ];

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _startGeneration() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('请先输入你的创意咒语~'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 收起键盘
    FocusScope.of(context).unfocus();

    setState(() {
      _isGenerating = true;
    });

    try {
      // 请求我们刚刚在服务端写的手机端专用 API
      final response = await http.post(
        Uri.parse('http://192.140.182.73:3000/api/mobile-generate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'prompt': prompt}),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final newCreation = Creation(
            id: data['id'] ?? 'new_${DateTime.now().millisecondsSinceEpoch}',
            prompt: prompt,
            html: data['html'],
            title: prompt.length > 15 ? "${prompt.substring(0, 15)}..." : prompt,
            author: "Aippy 移动端见习法师",
            likes: 0,
            views: 1,
            favorites: 0,
          );
          // 生成完毕，直接把新游戏传回主页进行试玩！
          Navigator.pop(context, newCreation);
        } else {
          throw Exception(data['error'] ?? '生成失败');
        }
      } else {
        throw Exception('服务器连接失败: ${response.statusCode}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false; // 恢复 UI 状态
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('召唤失败，请重试: $e'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 半透明深色背景
      backgroundColor: const Color(0xFF0F0F13), 
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 32),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: _isGenerating ? _buildGeneratingView() : _buildInputView(),
        ),
      ),
    );
  }

  Widget _buildInputView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        const Text(
          "创造你的世界",
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "输入一句话，Aippy 将为你编写专属游戏。",
          style: TextStyle(
            fontSize: 14,
            color: Colors.white54,
          ),
        ),
        const SizedBox(height: 30),
        
        // 输入框
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C1E),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 10,
                offset: const Offset(0, 5),
              )
            ]
          ),
          child: TextField(
            controller: _promptController,
            maxLines: 5,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            cursorColor: const Color(0xFF8E2DE2),
            decoration: const InputDecoration(
              hintText: "例如：一个赛博朋克风格的跑酷游戏...",
              hintStyle: TextStyle(color: Colors.white24),
              contentPadding: EdgeInsets.all(20),
              border: InputBorder.none,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // 灵感胶囊
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: _inspirations.map((tag) => Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    // 点击标签自动填入，去掉前面的 emoji
                    final parts = tag.split(' ');
                    _promptController.text = parts.length > 1 ? parts[1] : tag;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Text(tag, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ),
              ),
            )).toList(),
          ),
        ),

        const Spacer(),

        // 召唤按钮
        GestureDetector(
          onTap: _startGeneration,
          child: Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF8E2DE2), Color(0xFF4A00E0)],
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8E2DE2).withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                )
              ]
            ),
            child: const Center(
              child: Text(
                "✨ 开始召唤",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 30),
      ],
    );
  }

  Widget _buildGeneratingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ScaleTransition(
            scale: _pulseAnimation,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [Color(0xFF8E2DE2), Color(0xFF4A00E0), Colors.transparent],
                  stops: [0.3, 0.7, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8E2DE2).withOpacity(0.6),
                    blurRadius: 50,
                    spreadRadius: 10,
                  )
                ]
              ),
              child: const Center(
                child: Icon(Icons.auto_awesome, size: 50, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 60),
          const Text(
            "正在注入灵魂代码...",
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "Aippy 大模型正在为你构建世界，请稍候",
            style: TextStyle(
              color: Colors.white54,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 100), // 往上顶一点
        ],
      ),
    );
  }
}
