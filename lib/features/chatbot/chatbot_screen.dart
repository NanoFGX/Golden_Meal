import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// IMPORTANT (real apps):
// Don’t hardcode API keys in production.
// For assignment/demo it's okay, but rotate the key if you already shared it.
const String geminiApiKey = "AIzaSyBY3ImF6_-8tQ1uaX7Wvm8Ih86ta18jF-Q";

// Use a currently supported model id (from Gemini models docs)
// Keep your model here:
const String geminiModel = "gemini-2.5-flash";

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final List<_ChatMessage> _messages = <_ChatMessage>[
    _ChatMessage(text: "Hello! How can I help you today?", isMe: false),
  ];

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() {
      _messages.add(_ChatMessage(text: text, isMe: true));
      _isSending = true;
      _controller.clear();
    });

    _scrollToBottom();

    try {
      final reply = await _callGeminiWithHistory();

      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(text: reply, isMe: false));
      });

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(
          text: "Sorry, I couldn’t reach the AI right now. Please try again.\n\n$e",
          isMe: false,
        ));
      });

      _scrollToBottom();
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  /// Build conversation history for Gemini (last N messages).
  /// We map:
  /// - user messages -> role "user"
  /// - assistant messages -> role "model"
  List<Map<String, dynamic>> _buildContents({int maxTurns = 12}) {
    // maxTurns = number of messages, not pairs.
    // We keep the last messages so Gemini remembers context.
    final start = (_messages.length - maxTurns) < 0 ? 0 : (_messages.length - maxTurns);
    final slice = _messages.sublist(start);

    final contents = <Map<String, dynamic>>[];

    for (final m in slice) {
      contents.add({
        "role": m.isMe ? "user" : "model",
        "parts": [
          {"text": m.text}
        ],
      });
    }

    return contents;
  }

  Future<String> _callGeminiWithHistory() async {
    final uri = Uri.parse(
      "https://generativelanguage.googleapis.com/v1beta/models/$geminiModel:generateContent",
    );

    // A clear instruction prompt to reduce weird “incomplete” responses.
    final systemInstruction = {
      "parts": [
        {
          "text":
          "You are Golden Meal AI assistant for elderly meal tracking.\n"
              "Your job:\n"
              "- Give safe, simple, practical nutrition and light-exercise guidance for seniors.\n"
              "- Keep answers short and clear (2–6 short sentences).\n"
              "- If the user mentions conditions like diabetes, high blood pressure, kidney issues, or medication, give general diet tips and suggest checking with a doctor/dietitian.\n"
              "- If the user asks something unclear, ask ONE short clarifying question.\n"
              "- Do NOT invent medical diagnoses.\n"
        }
      ]
    };

    // Build conversation history + the latest message already in _messages.
    final contents = _buildContents(maxTurns: 14);

    // Try to avoid cut-offs:
    // - higher token limit
    // - if it still truncates, we auto-continue
    String finalText = "";
    int safetyLoops = 0;

    // We'll attempt up to 3 total calls:
    // 1) main answer
    // 2) continue if truncated
    // 3) continue if still truncated
    for (int attempt = 0; attempt < 3; attempt++) {
      final body = {
        "systemInstruction": systemInstruction,
        "contents": attempt == 0
            ? contents
            : [
          ...contents,
          {
            "role": "user",
            "parts": [
              {
                "text":
                "Continue your previous answer. Finish the last sentence and complete the response."
              }
            ]
          }
        ],
        "generationConfig": {
          "temperature": 0.5,
          "maxOutputTokens": 512,
        }
      };

      final res = await http.post(
        uri,
        headers: {
          "Content-Type": "application/json",
          "x-goog-api-key": geminiApiKey,
        },
        body: jsonEncode(body),
      );

      if (res.statusCode != 200) {
        throw Exception("HTTP ${res.statusCode}: ${res.body}");
      }

      final data = jsonDecode(res.body);

      final candidates = data["candidates"];
      if (candidates == null || candidates is! List || candidates.isEmpty) {
        return "I’m not sure how to answer that yet.";
      }

      final first = candidates[0];

      // Gemini may return multiple parts (we must join them).
      final content = first["content"];
      final parts = content?["parts"];

      String chunk = "";
      if (parts != null && parts is List && parts.isNotEmpty) {
        final buffer = StringBuffer();
        for (final p in parts) {
          final t = p?["text"];
          if (t is String && t.trim().isNotEmpty) {
            if (buffer.isNotEmpty) buffer.write("\n");
            buffer.write(t.trim());
          }
        }
        chunk = buffer.toString().trim();
      }

      if (chunk.isEmpty) {
        chunk = "I’m not sure how to answer that yet.";
      }

      // Append chunk to final answer if continuing.
      if (finalText.isEmpty) {
        finalText = chunk;
      } else {
        // Avoid doubling punctuation when continuing.
        finalText = (finalText.trimRight() + "\n" + chunk.trimLeft()).trim();
      }

      // Detect truncation / incomplete finish.
      // finishReason can be: STOP, MAX_TOKENS, SAFETY, etc.
      final finishReason = first["finishReason"];

      // If we hit max tokens, we try to continue.
      if (finishReason == "MAX_TOKENS") {
        // add a small guard in case it keeps looping
        safetyLoops++;
        if (safetyLoops >= 2) break;
        continue;
      }

      // If it didn't max out, we stop.
      break;
    }

    // Optional clean-up: if the model ends mid-word, add a period.
    final trimmed = finalText.trim();
    if (trimmed.isNotEmpty &&
        !trimmed.endsWith(".") &&
        !trimmed.endsWith("!") &&
        !trimmed.endsWith("?") &&
        !trimmed.endsWith(")")) {
      return "$trimmed.";
    }

    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("AI Assistant")),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final m = _messages[index];
                return _Bubble(m.text, m.isMe);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: "Type your message...",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 50,
                  width: 50,
                  child: ElevatedButton(
                    onPressed: _isSending ? null : _sendMessage,
                    child: _isSending
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.send),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isMe;
  _ChatMessage({required this.text, required this.isMe});
}

class _Bubble extends StatelessWidget {
  final String text;
  final bool isMe;
  const _Bubble(this.text, this.isMe);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: isMe ? Colors.green.shade200 : Colors.grey.shade300,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text, style: const TextStyle(fontSize: 16)),
      ),
    );
  }
}
