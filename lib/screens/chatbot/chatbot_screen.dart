import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  ChatMessage(this.text, this.isUser);
}

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final _controller = TextEditingController();
  final List<ChatMessage> _messages = [
    ChatMessage("Hello! I am your AI Health Assistant. I monitor your schedule and stock. How can I help you today?", false)
  ];
  bool _isTyping = false;
  
    // TODO: Replace with actual Groq API key for production
    static const _apiKey = 'key';
    // Groq model identifier
    static const _modelName = 'llama-3.3-70b-versatile';
  final ScrollController _scrollController = ScrollController();

  final List<String> _quickActions = [
    "What's the next medicine?",
    "Did I miss any doses today?",
    "Which medicines are low on stock?",
    "Summarize my day."
  ];

    // No need to initialize GenerativeModel; we'll use HTTP calls per request
    // Placeholder variables removed

  void _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(text, true));
      _controller.clear();
      _isTyping = true;
    });
    
    _scrollToBottom();

    String response = await _processQueryWithAI(text);

    setState(() {
      _messages.add(ChatMessage(response, false));
      _isTyping = false;
    });
    
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<String> _processQueryWithAI(String query) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    final elderId = authService.currentUser?.role == 'elder' 
        ? authService.currentUser?.id 
        : authService.currentUser?.linkedUserId;

    if (elderId == null) {
      return "No active elder profile linked.";
    }

    String contextStr = "Elder's current data context:\n";
    
    try {
      final adherenceStream = firestoreService.getTodayAdherence(elderId);
      final adherenceList = await adherenceStream.first;
      if (adherenceList.isNotEmpty) {
        contextStr += "Today's Schedule:\n";
        for (var a in adherenceList) {
          contextStr += "- ${a.medicineName} at ${a.scheduledTime} is ${a.status}\n";
        }
      }
      
      final stockStream = firestoreService.getMedicines(elderId);
      final stockList = await stockStream.first;
      if (stockList.isNotEmpty) {
        contextStr += "Medicine Stock:\n";
        for (var m in stockList) {
          contextStr += "- ${m.name}: ${m.stock} left\n";
        }
      }
    } catch (e) {
      debugPrint("Failed to fetch context: $e");
    }

    // Build the prompt with context as before
    String prompt = "You are a helpful, compassionate AI assistant for a medication adherence app. You help both elders and caregivers. Use the following real-time data to answer the user's question accurately, briefly, and politely. Keep answers under 3 sentences if possible.\n\n$contextStr\n\nUser Question: $query";

    try {
      // Build the request payload for Groq (system + user messages)
      final Map<String, dynamic> payload = {
        'model': _modelName,
        'messages': [
          {'role': 'system', 'content': 'You are a helpful AI assistant.'},
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.7,
        'max_tokens': 512,
      };
      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode(payload),
      );
      // Debug output
      debugPrint('Groq response status: ${response.statusCode}');
      debugPrint('Groq response body: ${response.body}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> choices = data['choices'];
        if (choices.isNotEmpty) {
          final message = choices[0]['message'];
          return message['content']?.trim() ?? "I'm sorry, I couldn't process that request right now.";
        }
      }
      
      try {
        final errorData = jsonDecode(response.body);
        return "AI Error: ${errorData['error']['message'] ?? response.reasonPhrase}";
      } catch (_) {
        return "Error from AI: ${response.statusCode} - ${response.reasonPhrase}";
      }
    } catch (e) {
      return "Network Error: $e";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.teal),
            SizedBox(width: 8),
            Text('AI Assistant', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return _buildMessageBubble(msg).animate().scale(duration: 300.ms, curve: Curves.easeOutBack).fade();
              },
            ),
          ),
          
          if (_isTyping)
            Padding(
              padding: const EdgeInsets.only(left: 24.0, bottom: 8.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: const Text('AI is thinking...', style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic))
                    .animate(onPlay: (c) => c.repeat(reverse: true)).fade(begin: 0.3, end: 1.0),
              ),
            ),
            
          // Quick Actions
          if (_messages.length < 3)
            SizedBox(
              height: 50,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _quickActions.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ActionChip(
                      backgroundColor: Colors.teal.shade50,
                      side: BorderSide(color: Colors.teal.shade200),
                      label: Text(_quickActions[index], style: const TextStyle(color: Colors.teal)),
                      onPressed: () => _sendMessage(_quickActions[index]),
                    ).animate().fade(delay: Duration(milliseconds: 100 * index)).slideX(),
                  );
                },
              ),
            ),
            
          const SizedBox(height: 8),
            
          // Input Area
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5))],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: 'Ask anything...',
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      ),
                      onSubmitted: _sendMessage,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.teal,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: () => _sendMessage(_controller.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: msg.isUser ? Colors.teal : Colors.white,
          border: msg.isUser ? null : Border.all(color: Colors.grey.shade200),
          boxShadow: [if (!msg.isUser) BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))],
          borderRadius: BorderRadius.circular(20).copyWith(
            bottomRight: msg.isUser ? const Radius.circular(0) : const Radius.circular(20),
            bottomLeft: !msg.isUser ? const Radius.circular(0) : const Radius.circular(20),
          ),
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            color: msg.isUser ? Colors.white : Colors.black87,
            fontSize: 16,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}
