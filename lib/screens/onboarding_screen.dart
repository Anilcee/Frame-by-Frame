import 'package:material_ui/material_ui.dart';

import '../services/profile_service.dart';
import '../theme/app_tokens.dart';
import '../utils/game_rules.dart';
import '../widgets/cinema_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.uid,
    required this.onCompleted,
  });

  final String uid;
  final VoidCallback onCompleted;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = TextEditingController();
  bool _saving = false;
  String? _errorText;

  Future<void> _submit() async {
    final valid = GameRules.validateUsername(_controller.text);
    if (valid == null) {
      setState(
        () => _errorText = 'Kullanıcı adı 2 ile 20 karakter arasında olmalı.',
      );
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      await ProfileService.createProfile(widget.uid, valid);
      if (mounted) widget.onCompleted();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorText = 'Profil oluşturulamadı. Bağlantını ve kuralları kontrol et.';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: CinemaSpotlightBackdrop(
        intensity: 0.28,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTokens.xxl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: CinemaBrandMark(size: 72)),
                    const SizedBox(height: AppTokens.xl),
                    Text(
                      'FRAME BY FRAME · SİNEMA ARENASI',
                      textAlign: TextAlign.center,
                      style: AppTokens.mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: AppTokens.accent,
                        letterSpacing: 2.2,
                      ),
                    ),
                    const SizedBox(height: AppTokens.sm),
                    Text(
                      'Perde Açılıyor',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineMedium?.copyWith(fontSize: 32),
                    ),
                    const SizedBox(height: AppTokens.xs),
                    Text(
                      '“Her kare bir hikâye, her soru bir düello.”',
                      textAlign: TextAlign.center,
                      style: AppTokens.serifItalic(size: 16),
                    ),
                    const SizedBox(height: AppTokens.xxl),
                    CinemaCard(
                      backgroundColor: AppTokens.surfaceElevated,
                      borderColor: AppTokens.borderStrong,
                      padding: const EdgeInsets.all(AppTokens.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'KULLANICI ADI BELİRLE',
                            style: AppTokens.mono(
                              size: 11,
                              color: AppTokens.textMuted,
                            ),
                          ),
                          const SizedBox(height: AppTokens.xs),
                          const Text(
                            'E-posta veya şifre gerekmez. Rakiplerin seni bu isimle görecek.',
                            style: TextStyle(
                              color: AppTokens.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: AppTokens.lg),
                          TextField(
                            controller: _controller,
                            maxLength: 20,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _saving ? null : _submit(),
                            decoration: InputDecoration(
                              labelText: 'Kullanıcı adı',
                              hintText: 'Örn. Sinefil',
                              errorText: _errorText,
                              prefixIcon: const ExcludeSemantics(
                                child: Icon(Icons.person_rounded),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppTokens.md),
                          FilledButton(
                            onPressed: _saving ? null : _submit,
                            child: _saving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Salona gir'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
