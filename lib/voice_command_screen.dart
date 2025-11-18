
import 'package:flutter/material.dart';
import 'package:vosk_flutter_2/vosk_flutter_2.dart';
import 'dart:convert';

class VoiceCommandScreen extends StatefulWidget {
  const VoiceCommandScreen({super.key});

  @override
  State<VoiceCommandScreen> createState() => _VoiceCommandScreenState();
}

class _VoiceCommandScreenState extends State<VoiceCommandScreen> {
  bool _isListening = false;
  String _transcription = '';
  late final VoskFlutter _vosk;
  late final SpeechService _speechService;

  @override
  void initState() {
    super.initState();
    _vosk = VoskFlutter();
    _loadVoskModel();
  }

  Future<void> _loadVoskModel() async {
    try {
      final model = await _vosk.createModel('assets/models/vosk-model-ar');
      _speechService = await _vosk.createRecognizer(model: model, sampleRate: 16000);
      _speechService.onPartial().forEach((result) {
        final partialResult = jsonDecode(result as String)['partial'] as String;
        setState(() {
          _transcription = partialResult;
        });
      });
      _speechService.onResult().forEach((result) {
        final fullResult = jsonDecode(result as String)['text'] as String;
        setState(() {
          _transcription = fullResult;
        });
        // Here you can process the final result, e.g., send it to Supabase
        if (fullResult.isNotEmpty) {
          _processCommand(fullResult);
        }
      });
    } catch (e) {
      print('Error loading Vosk model: $e');
    }
  }

  void _processCommand(String command) {
    // Implement your logic to send the command to Supabase or handle it locally
    print('Voice Command: $command');
    // Example:
    // if (command.contains('turn on light')) { ... }
  }

  void _toggleListening() {
    if (_isListening) {
      _speechService.stop();
    } else {
      _speechService.start();
    }
    setState(() {
      _isListening = !_isListening;
    });
  }

  @override
  void dispose() {
    _speechService.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Commands'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              'Press the button and speak',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),
            IconButton(
              icon: Icon(_isListening ? Icons.mic_off : Icons.mic),
              iconSize: 50,
              onPressed: _toggleListening,
            ),
            const SizedBox(height: 20),
            Text(
              _transcription,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
