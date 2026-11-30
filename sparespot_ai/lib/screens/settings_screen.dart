import 'package:flutter/material.dart';
import '../services/app_localizations.dart';
import '../services/hybrid_ai_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final HybridAIService _aiService = HybridAIService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          L10n.t('settings_title'),
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _aiService,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Hackathon Architecture Explanation
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.amber,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.hub, color: Colors.black, size: 18),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Firebase AI Logic Architecture',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'SpareSpot AI implements client-side hybrid routing: fast text queries run on-device via Gemini Nano for zero latency & offline resilience; multimodal visual part scans and deep symptom reasoning route to Firebase Cloud Gemini Flash.',
                      style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Inference Mode Selection
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hybrid Inference Mode',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Choose how search queries are routed between On-Device and Cloud.',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(height: 12),

                    _buildModeOption(
                      mode: HybridInferenceMode.autoHybrid,
                      title: '⚡ Auto Hybrid (Recommended)',
                      subtitle: 'Smart routing based on query complexity and image presence',
                      badge: 'HYBRID',
                    ),
                    const SizedBox(height: 8),
                    _buildModeOption(
                      mode: HybridInferenceMode.preferOnDevice,
                      title: '⚡ Prefer On-Device (Gemini Nano)',
                      subtitle: 'Prioritizes local processing, falls back if necessary',
                      badge: 'NANO',
                    ),
                    const SizedBox(height: 8),
                    _buildModeOption(
                      mode: HybridInferenceMode.onlyOnDevice,
                      title: '📴 Only On-Device (Offline Mode)',
                      subtitle: '100% offline local cache execution. Zero network calls.',
                      badge: 'OFFLINE',
                    ),
                    const SizedBox(height: 8),
                    _buildModeOption(
                      mode: HybridInferenceMode.preferInCloud,
                      title: '☁️ Prefer Cloud (Gemini Flash)',
                      subtitle: 'Routes everything to Firebase Cloud for maximum intelligence',
                      badge: 'CLOUD',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Offline Simulation Toggle (Hackathon Demo Test)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SwitchListTile(
                  title: const Text(
                    'Simulate Basement / No Signal',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Simulates complete internet disconnect to showcase seamless on-device offline fallback.',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _aiService.simulateOffline,
                  activeThumbColor: const Color(0xFFEF4444),
                  onChanged: (val) => _aiService.setSimulateOffline(val),
                ),
              ),
              const SizedBox(height: 20),

              // Firebase AI Logic Auth & App Check Status (no manual API key needed)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD1FAE5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.verified_user_rounded,
                            color: Color(0xFF059669),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Firebase AI Logic • Zero-Key Auth',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'No manual Gemini API key is required. Cloud inference is authenticated automatically via your Firebase project (google-services.json) and protected with Firebase App Check.',
                      style: TextStyle(
                        color: Color(0xFF475569),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildModeOption({
    required HybridInferenceMode mode,
    required String title,
    required String subtitle,
    required String badge,
  }) {
    final isSelected = _aiService.mode == mode;
    return GestureDetector(
      onTap: () => _aiService.setMode(mode),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF2563EB) : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? const Color(0xFF2563EB) : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isSelected ? const Color(0xFF1E40AF) : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF2563EB) : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
