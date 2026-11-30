import 'package:flutter/material.dart';
import '../services/speech_service.dart';

class VoiceSearchDialog extends StatefulWidget {
  final Function(String transcribedText) onQuerySubmitted;

  const VoiceSearchDialog({
    super.key,
    required this.onQuerySubmitted,
  });

  @override
  State<VoiceSearchDialog> createState() => _VoiceSearchDialogState();
}

class _VoiceSearchDialogState extends State<VoiceSearchDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  final SpeechService _speechService = SpeechService();
  String _currentText = '';

  final List<String> _sampleVoiceCommands = [
    'Splendor clutch wire',
    'Pulsar 150 front disc pad',
    'Bearing 6203 rear wheel',
    'Activa rear brake shoe',
    'Royal Enfield air filter',
    'Spark plug NGK',
    'Fork oil seal 31mm',
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _initAndListen();
  }

  Future<void> _initAndListen() async {
    final available = await _speechService.initSpeech();
    if (available && mounted) {
      await _speechService.startListening(
        onResult: (text) {
          if (mounted) {
            setState(() => _currentText = text);
          }
        },
      );
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _speechService.stopListening();
    super.dispose();
  }

  void _submitText(String text) {
    _speechService.stopListening();
    Navigator.of(context).pop();
    widget.onQuerySubmitted(text);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Hands-Free Voice Search',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Speak bike model or part name (e.g. "Splendor clutch wire")',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          const SizedBox(height: 28),

          // Animated Pulsing Mic
          AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              return Container(
                padding: EdgeInsets.all(18 + (_animController.value * 8)),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFEF4444).withValues(
                    alpha: 0.15 + (_animController.value * 0.15),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFEF4444),
                  ),
                  child: const Icon(
                    Icons.mic,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Transcribed or recognized text
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Text(
              _currentText.isNotEmpty
                  ? '“$_currentText”'
                  : 'Listening... (or tap any quick sample below)',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: _currentText.isNotEmpty ? FontWeight.w600 : FontWeight.normal,
                fontStyle: _currentText.isEmpty ? FontStyle.italic : FontStyle.normal,
                color: _currentText.isNotEmpty ? const Color(0xFF0F172A) : Colors.grey,
              ),
            ),
          ),

          if (_currentText.isNotEmpty) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _submitText(_currentText),
              icon: const Icon(Icons.search),
              label: const Text('Search Recognized Query'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],

          const SizedBox(height: 24),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Quick Voice Test Prompts:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.black54,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Quick prompt chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _sampleVoiceCommands.map((prompt) {
              return ActionChip(
                avatar: const Icon(Icons.record_voice_over, size: 14),
                label: Text(
                  prompt,
                  style: const TextStyle(fontSize: 12),
                ),
                backgroundColor: const Color(0xFFF1F5F9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                onPressed: () => _submitText(prompt),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
