import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:timeago/timeago.dart' as timeago;

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<dynamic> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // 设置 timeago 为中文
    timeago.setLocaleMessages('zh_CN', timeago.ZhCnMessages());
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    try {
      // 请求真实的服务端数据，暂时为了展示全网动态，省略了传特定 userId
      final response = await http.get(Uri.parse('http://192.140.182.73:3000/api/mobile-notifications'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          setState(() {
            _notifications = data['notifications'];
            _isLoading = false;
          });
        } else {
          throw Exception(data['error'] ?? '请求失败');
        }
      } else {
        throw Exception('服务器错误');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('加载真实通知失败: $e')),
      );
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      final response = await http.post(
        Uri.parse('http://192.140.182.73:3000/api/mobile-notifications'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          setState(() {
            for (var item in _notifications) {
              item['read'] = true;
            }
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('已标记为全部已读'), behavior: SnackBarBehavior.floating),
            );
          }
        }
      } else {
        throw Exception('服务器错误');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败: $e'), backgroundColor: Colors.redAccent, behavior: SnackBarBehavior.floating),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F13), // 极简深色背景
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0F13),
        elevation: 0,
        title: const Text(
          "消息通知",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all, color: Colors.white54, size: 24),
            tooltip: "全部已读",
            onPressed: _markAllAsRead,
          )
        ],
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF8E2DE2)))
          : _notifications.isEmpty 
              ? const Center(
                  child: Text("暂无新通知", style: TextStyle(color: Colors.white54, fontSize: 16))
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: _notifications.length,
                  separatorBuilder: (context, index) => Divider(color: Colors.white.withOpacity(0.05), height: 32),
                  itemBuilder: (context, index) {
                    final item = _notifications[index];
                    return _buildNotificationTile(item);
                  },
                ),
    );
  }

  Widget _buildNotificationTile(Map<String, dynamic> item) {
    IconData actionIcon;
    Color actionColor;
    String actionText;

    switch (item['type']) {
      case 'LIKE':
        actionIcon = Icons.favorite;
        actionColor = Colors.redAccent;
        actionText = "赞了你的游戏";
        break;
      case 'FAVORITE':
        actionIcon = Icons.star;
        actionColor = Colors.amber;
        actionText = "收藏了你的游戏";
        break;
      case 'COMMENT':
        actionIcon = Icons.chat_bubble;
        actionColor = Colors.blueAccent;
        actionText = "评论了你的游戏";
        break;
      case 'SYSTEM':
        actionIcon = Icons.campaign;
        actionColor = const Color(0xFF8E2DE2); // 品牌紫
        actionText = "";
        break;
      default:
        actionIcon = Icons.notifications;
        actionColor = Colors.white;
        actionText = "与你互动";
    }

    final String avatarUrl = item['actor']?['image'] ?? "https://api.dicebear.com/7.x/avataaars/png?seed=${item['actorId']}";
    final String actorName = item['actor']?['name'] ?? "未知玩家";
    final String gameTitle = item['game']?['title'] ?? "已删除的游戏";
    final bool isRead = item['read'] ?? false;
    
    // 解析时间
    final DateTime createdAt = DateTime.parse(item['createdAt']);
    final String timeAgo = timeago.format(createdAt, locale: 'zh_CN');

    return Container(
      decoration: BoxDecoration(
        color: isRead ? Colors.transparent : Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 头像与右下角状态角标
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white10,
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                  image: DecorationImage(
                    image: NetworkImage(avatarUrl),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Positioned(
                bottom: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFF0F0F13),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(actionIcon, size: 14, color: actionColor),
                ),
              )
            ],
          ),
          const SizedBox(width: 16),
          
          // 右侧内容区
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 15, color: Colors.white70, height: 1.4),
                    children: [
                      TextSpan(
                        text: "$actorName ",
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      if (actionText.isNotEmpty) TextSpan(text: "$actionText "),
                      if (gameTitle.isNotEmpty)
                        TextSpan(
                          text: "《$gameTitle》",
                          style: TextStyle(color: actionColor, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ),
                if (item.containsKey('content') && item['content'] != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                    ),
                    child: Text(
                      item['content'],
                      style: const TextStyle(color: Colors.white54, fontSize: 14, height: 1.4),
                    ),
                  )
                ],
                const SizedBox(height: 10),
                Text(
                  timeAgo,
                  style: const TextStyle(color: Colors.white30, fontSize: 12),
                ),
              ],
            ),
          ),
          
          // 未读红点
          if (!isRead)
            Container(
              margin: const EdgeInsets.only(top: 8, left: 8),
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.redAccent, blurRadius: 4, spreadRadius: 1)
                ]
              ),
            )
        ],
      ),
    );
  }
}
