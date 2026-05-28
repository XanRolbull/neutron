import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui' as ui;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Нейтрон',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.transparent,
      ),
      home: const GlassAssistant(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class GlassAssistant extends StatefulWidget {
  const GlassAssistant({super.key});

  @override
  GlassAssistantState createState() => GlassAssistantState();
}

class GlassAssistantState extends State<GlassAssistant> {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _isListening = false;
  String _responseText = "Нажми на микрофон и спроси меня о чём угодно";

  final String _apiKey =
      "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";

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  void _initSpeech() async {
    await _speech.initialize(
      onStatus: (status) => debugPrint(status),
      onError: (error) =>
          debugPrint(error.errorMsg), // исправлено: используем errorMsg
    );
  }

  Future<void> _listen() async {
    bool available = await _speech.initialize();
    if (available) {
      setState(() => _isListening = true);
      _speech.listen(
        onResult: (result) async {
          setState(() {
            _isListening = false;
            _responseText = "Думаю...";
          });
          String question = result.recognizedWords;
          String answer = await _askNeuron(question);
          setState(() {
            _responseText = answer;
          });
          await _tts.speak(answer);
        },
      );
    }
  }

  Future<String> _askNeuron(String question) async {
    final url = Uri.parse("https://openrouter.ai/api/v1/chat/completions");
    try {
      final response = await http.post(
        url,
        headers: {
          "Authorization": "Bearer $_apiKey",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "model": "mistralai/mistral-7b-instruct:free",
          "messages": [
            {"role": "user", "content": question},
          ],
        }),
      );
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        return data["choices"][0]["message"]["content"];
      } else {
        return "Ошибка: ${response.statusCode}";
      }
    } catch (e) {
      return "Не удалось подключиться к нейросети. Проверьте интернет.";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [Color(0xFF1E3C72), Color(0xFF2A5298)],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(40),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _responseText,
                        style: const TextStyle(
                          fontSize: 22,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 40),
                      GestureDetector(
                        onTap: _listen,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isListening
                                ? Colors.redAccent
                                : Colors.white,
                          ),
                          child: Icon(
                            _isListening ? Icons.mic : Icons.mic_none,
                            size: 40,
                            color: _isListening ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        _isListening ? "Слушаю..." : "Нажми на микрофон",
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
