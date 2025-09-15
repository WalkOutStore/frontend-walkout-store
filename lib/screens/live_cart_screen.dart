import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';

class LiveCartScreen extends StatefulWidget {
  final int sessionId;
  const LiveCartScreen({super.key, required this.sessionId});

  @override
  State<LiveCartScreen> createState() => _LiveCartScreenState();
}

class _LiveCartScreenState extends State<LiveCartScreen> {
  late final WebSocketChannel channel;
  final String _baseUrl = "http://192.168.197.142:8000";

  @override
  void initState() {
    super.initState();
    final httpUri = Uri.parse(_baseUrl);
    final wsUrl = Uri(
      scheme: httpUri.scheme == "https" ? "wss" : "ws",
      host: httpUri.host,
      port: httpUri.port,
      path: '/ws/cart/${widget.sessionId}',
    );
    channel = WebSocketChannel.connect(wsUrl);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "السلة المباشرة (جلسة #${widget.sessionId})",
          style: GoogleFonts.ibmPlexSansArabic(
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder(
        stream: channel.stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                "خطأ في الاتصال. حاول مرة أخرى.",
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting || !snapshot.hasData) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    "في انتظار تحديثات السلة...",
                    style: TextStyle(fontFamily: 'IBMPlexSansArabic'),
                  ),
                ],
              ),
            );
          }
          try {
            final cartData = json.decode(snapshot.data);
            final List<dynamic> items = cartData['items'];
            final double total = (cartData['current_total'] as num).toDouble();
            return Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.shopping_basket, color: Color(0xFF1A237E)),
                          title: Text(
                            item['name'] ?? 'منتج غير معروف',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          subtitle: Text(
                            "الكمية: ${item['quantity']}",
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          trailing: Text(
                            "${(item['price'] as num).toStringAsFixed(2)} \$",
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  color: const Color(0xFF1A237E),
                                ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Text(
                    "الإجمالي: ${total.toStringAsFixed(2)} \$",
                    style: Theme.of(context).textTheme.displayLarge,
                  ),
                ),
              ],
            );
          } catch (e) {
            return Center(
              child: Text(
                "بيانات غير صالحة من الخادم.",
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            );
          }
        },
      ),
    );
  }

  @override
  void dispose() {
    channel.sink.close();
    super.dispose();
  }
}