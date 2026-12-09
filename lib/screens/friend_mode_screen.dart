import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/room_settings.dart';
import '../theme/app_tokens.dart';
import '../utils/game_rules.dart';
import '../widgets/cinema_widgets.dart';
import 'category_screen.dart';
import 'waiting_screen.dart';

class FriendModeScreen extends StatefulWidget {
  const FriendModeScreen({super.key, required this.uid});

  final String uid;

  @override
  State<FriendModeScreen> createState() => _FriendModeScreenState();
}

class _FriendModeScreenState extends State<FriendModeScreen> {
  final _codeController = TextEditingController();
  String? _codeError;
  RoomSettings _settings = const RoomSettings();

  void _createRoom() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryScreen(
          mode: PlayMode.friendCreate,
          uid: widget.uid,
          roomSettings: _settings,
        ),
      ),
    );
  }

  void _joinRoom() {
    final code = GameRules.validateRoomCode(_codeController.text);
    if (code == null) {
      setState(() => _codeError = '6 haneli geçerli oda kodunu gir.');
      return;
    }
    setState(() => _codeError = null);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WaitingScreen(
          uid: widget.uid,
          joinCode: code,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Arkadaşınla oyna')),
      body: CinemaSpotlightBackdrop(
        glowColor: AppTokens.gold,
        intensity: 0.14,
        child: SafeArea(
          top: false,
          child: CinemaResponsiveBody(
            builder: (context, padding) => ListView(
              padding: padding,
              children: [
                const CinemaSectionHeader(
                  eyebrow: 'ÖZEL MAÇ',
                  title: 'Özel oda ile yarış',
                ),
                const SizedBox(height: AppTokens.xs),
                Text(
                  'Yeni bir oda kur ya da arkadaşının bilet kodunu okut.',
                  style: AppTokens.serifItalic(size: 14),
                ),
                const SizedBox(height: AppTokens.xl),
                CinemaTicketCard(
                  accentColor: AppTokens.gold,
                  topChild: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: CinemaStatusPill(
                              label: 'DAVET BİLETİ',
                              icon: Icons.confirmation_number_rounded,
                              color: AppTokens.gold,
                              backgroundColor:
                                  AppTokens.gold.withValues(alpha: .14),
                              useMono: true,
                            ),
                          ),
                          const SizedBox(width: AppTokens.sm),
                          Text(
                            '6 HANE',
                            style: AppTokens.mono(
                              size: 10,
                              color: AppTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.lg),
                      const Text(
                        'Odaya Katıl',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppTokens.xs),
                      const Text(
                        'Arkadaşından aldığın 6 haneli oda kodunu gir.',
                        style: TextStyle(
                          color: AppTokens.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: AppTokens.lg),
                      TextField(
                        controller: _codeController,
                        textCapitalization: TextCapitalization.characters,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: AppTokens.mono(
                          size: 22,
                          weight: FontWeight.w800,
                          color: AppTokens.textPrimary,
                          letterSpacing: 6,
                        ),
                        onSubmitted: (_) => _joinRoom(),
                        decoration: InputDecoration(
                          labelText: 'Oda kodu',
                          hintText: 'K7M9P2',
                          errorText: _codeError,
                        ),
                      ),
                    ],
                  ),
                  bottomChild: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _joinRoom,
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.login_rounded),
                      ),
                      label: const Text('Odaya katıl'),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.xl),
                CinemaCard(
                  backgroundColor: AppTokens.surfaceElevated,
                  borderColor: AppTokens.accent.withValues(alpha: .35),
                  padding: const EdgeInsets.all(AppTokens.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          ExcludeSemantics(
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppTokens.accent.withValues(alpha: .14),
                                borderRadius:
                                    BorderRadius.circular(AppTokens.radiusSm),
                                border: Border.all(
                                  color: AppTokens.accent.withValues(alpha: .32),
                                ),
                              ),
                              child: const Icon(
                                Icons.add_box_rounded,
                                color: AppTokens.accent,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTokens.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ÖZEL ODA AYARLARI',
                                  style: AppTokens.mono(
                                    size: 10,
                                    color: AppTokens.accent,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Oda Oluştur',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.lg),
                      Text(
                        'SORU SAYISI',
                        style: AppTokens.mono(
                          size: 10,
                          color: AppTokens.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppTokens.xs),
                      Wrap(
                        spacing: AppTokens.sm,
                        runSpacing: AppTokens.xs,
                        children: RoomSettings.allowedCounts
                            .map(
                              (count) => _SettingChip(
                                label: '$count soru',
                                selected: _settings.questionCount == count,
                                onTap: () => setState(
                                  () => _settings = _settings.copyWith(
                                    questionCount: count,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: AppTokens.md),
                      Text(
                        'SORU SÜRESİ',
                        style: AppTokens.mono(
                          size: 10,
                          color: AppTokens.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppTokens.xs),
                      Wrap(
                        spacing: AppTokens.sm,
                        runSpacing: AppTokens.xs,
                        children: RoomSettings.allowedDurations
                            .map(
                              (sec) => _SettingChip(
                                label: '$sec sn',
                                selected:
                                    _settings.questionDurationSeconds == sec,
                                onTap: () => setState(
                                  () => _settings = _settings.copyWith(
                                    questionDurationSeconds: sec,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: AppTokens.md),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _settings.speedBonus,
                        activeThumbColor: AppTokens.accent,
                        title: const Text(
                          'Hız bonusu ve seri çarpanı',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: const Text(
                          'Hızlı doğru cevaplara ekstra puan ekler',
                          style: TextStyle(
                            color: AppTokens.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        onChanged: (val) => setState(
                          () => _settings = _settings.copyWith(speedBonus: val),
                        ),
                      ),
                      const SizedBox(height: AppTokens.md),
                      FilledButton.icon(
                        onPressed: _createRoom,
                        icon: const ExcludeSemantics(
                          child: Icon(Icons.meeting_room_rounded),
                        ),
                        label: const Text('Kategori seç ve oda kur'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingChip extends StatelessWidget {
  const _SettingChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppTokens.accent.withValues(alpha: .22),
      backgroundColor: AppTokens.surface,
      side: BorderSide(
        color: selected ? AppTokens.accent : AppTokens.borderStrong,
      ),
      labelStyle: TextStyle(
        color: selected ? AppTokens.textPrimary : AppTokens.textSecondary,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
    );
  }
}
