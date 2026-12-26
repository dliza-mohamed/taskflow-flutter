import 'package:material_ui/material_ui.dart';

/// Écran d'accueil affiché uniquement au premier lancement de TaskFlow.
///
/// Ne demande ni mot de passe ni authentification complète : uniquement
/// le prénom / nom d'utilisateur enregistré localement dans SharedPreferences.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.onComplete,
  });

  /// Callback asynchrone appelé lorsque l'utilisateur valide son nom.
  final Future<void> Function(String userName) onComplete;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();

  late final AnimationController _animController;
  late final Animation<double> _heroFade;
  late final Animation<double> _heroScale;
  late final Animation<double> _formFade;
  late final Animation<Offset> _formSlide;

  bool _isSubmitting = false;

  static const Color _lightBg = Color(0xFFF3F9F6);
  static const Color _darkGreenTop = Color(0xFF0E4436);
  static const Color _darkGreenBottom = Color(0xFF092D24);
  static const Color _accentMint = Color(0xFF34D399);

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _heroFade = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _heroScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
      ),
    );
    _formFade = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.32, 1.0, curve: Curves.easeOut),
    );
    _formSlide = Tween<Offset>(
      begin: const Offset(0, 0.22),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.32, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);
    try {
      await widget.onComplete(_nameController.text.trim());
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final bool compact = size.height < 680 || keyboardInset > 0;

    return Scaffold(
      backgroundColor: _darkGreenBottom,
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: <Widget>[
                    // Zone claire supérieure illustrée avec courbe fluide
                    ClipPath(
                      clipper: _OrganicWaveClipper(),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.fromLTRB(
                          28,
                          MediaQuery.paddingOf(context).top +
                              (compact ? 24 : 42),
                          28,
                          compact ? 58 : 78,
                        ),
                        color: _lightBg,
                        child: FadeTransition(
                          opacity: _heroFade,
                          child: ScaleTransition(
                            scale: _heroScale,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                _TaskFlowIllustration(compact: compact),
                                SizedBox(height: compact ? 16 : 22),
                                const Text(
                                  'TaskFlow',
                                  style: TextStyle(
                                    color: _darkGreenTop,
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Organisez vos journées simplement',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _darkGreenTop.withValues(alpha: 0.72),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Panneau inférieur vert foncé avec formulaire minimal
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              _darkGreenTop,
                              _darkGreenBottom,
                            ],
                          ),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          28,
                          compact ? 14 : 26,
                          28,
                          MediaQuery.paddingOf(context).bottom + 32,
                        ),
                        child: FadeTransition(
                          opacity: _formFade,
                          child: SlideTransition(
                            position: _formSlide,
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  TextFormField(
                                    controller: _nameController,
                                    textCapitalization: TextCapitalization.words,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _submit(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    cursorColor: _accentMint,
                                    decoration: InputDecoration(
                                      labelText: "Nom d'utilisateur",
                                      labelStyle: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.8),
                                      ),
                                      hintText: 'Ex. Mohamed',
                                      hintStyle: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.42),
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.person_outline_rounded,
                                        color: _accentMint,
                                      ),
                                      filled: true,
                                      fillColor:
                                          Colors.white.withValues(alpha: 0.10),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(18),
                                        borderSide: BorderSide(
                                          color: Colors.white.withValues(alpha: 0.22),
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(18),
                                        borderSide: const BorderSide(
                                          color: _accentMint,
                                          width: 1.8,
                                        ),
                                      ),
                                      errorBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(18),
                                        borderSide: const BorderSide(
                                          color: Color(0xFFFF8A80),
                                        ),
                                      ),
                                      focusedErrorBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(18),
                                        borderSide: const BorderSide(
                                          color: Color(0xFFFF8A80),
                                          width: 1.8,
                                        ),
                                      ),
                                      errorStyle: const TextStyle(
                                        color: Color(0xFFFFB4AB),
                                      ),
                                    ),
                                    validator: (String? value) {
                                      final String trimmed = value?.trim() ?? '';
                                      if (trimmed.isEmpty) {
                                        return "Veuillez saisir votre nom d'utilisateur.";
                                      }
                                      if (trimmed.length < 2) {
                                        return 'Minimum 2 caractères.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 18),
                                  FilledButton(
                                    onPressed: _isSubmitting ? null : _submit,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _accentMint,
                                      foregroundColor: _darkGreenBottom,
                                      minimumSize: const Size.fromHeight(54),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                    ),
                                    child: _isSubmitting
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              color: _darkGreenBottom,
                                            ),
                                          )
                                        : const Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: <Widget>[
                                              Text(
                                                'Commencer',
                                                style: TextStyle(
                                                  fontSize: 16.5,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.1,
                                                ),
                                              ),
                                              SizedBox(width: 8),
                                              Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 20,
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
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Séparateur en courbe fluide organique entre la zone claire et le panneau vert foncé.
class _OrganicWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final Path path = Path();
    path.lineTo(0, size.height - 46);
    path.cubicTo(
      size.width * 0.28,
      size.height + 12,
      size.width * 0.72,
      size.height - 86,
      size.width,
      size.height - 26,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Illustration vectorielle épurée de l'application TaskFlow.
class _TaskFlowIllustration extends StatelessWidget {
  const _TaskFlowIllustration({required this.compact});

  final bool compact;

  static const Color _darkGreen = Color(0xFF0E4436);
  static const Color _mint = Color(0xFF34D399);
  static const Color _softMint = Color(0xFFD7F2E7);

  @override
  Widget build(BuildContext context) {
    final double boxSize = compact ? 136 : 178;

    return SizedBox(
      width: boxSize,
      height: boxSize,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          // Halo circulaire doux
          Container(
            width: boxSize,
            height: boxSize,
            decoration: const BoxDecoration(
              color: _softMint,
              shape: BoxShape.circle,
            ),
          ),
          // Petit cercle décoratif
          Positioned(
            top: compact ? 8 : 14,
            right: compact ? 12 : 16,
            child: Container(
              width: compact ? 18 : 22,
              height: compact ? 18 : 22,
              decoration: BoxDecoration(
                color: _mint.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
            ),
          ),
          // Carte centrale stylisée représentant une liste de tâches
          Container(
            width: compact ? 88 : 114,
            height: compact ? 96 : 124,
            padding: EdgeInsets.all(compact ? 12 : 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: _darkGreen.withValues(alpha: 0.12),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: <Widget>[
                _MiniChecklistRow(
                  checked: true,
                  barWidth: compact ? 36 : 48,
                  accent: _mint,
                ),
                _MiniChecklistRow(
                  checked: true,
                  barWidth: compact ? 42 : 56,
                  accent: _mint,
                ),
                _MiniChecklistRow(
                  checked: false,
                  barWidth: compact ? 32 : 44,
                  accent: _darkGreen,
                ),
              ],
            ),
          ),
          // Badge de notification / rappel flottant
          Positioned(
            bottom: compact ? 10 : 18,
            right: compact ? 6 : 10,
            child: Container(
              width: compact ? 36 : 44,
              height: compact ? 36 : 44,
              decoration: BoxDecoration(
                color: _darkGreen,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: _darkGreen.withValues(alpha: 0.22),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                Icons.notifications_active_rounded,
                color: _mint,
                size: compact ? 18 : 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniChecklistRow extends StatelessWidget {
  const _MiniChecklistRow({
    required this.checked,
    required this.barWidth,
    required this.accent,
  });

  final bool checked;
  final double barWidth;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: checked ? accent : Colors.transparent,
            border: Border.all(
              color: checked ? accent : accent.withValues(alpha: 0.35),
              width: 1.8,
            ),
          ),
          child: checked
              ? const Icon(Icons.check_rounded, size: 10, color: Colors.white)
              : null,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 7,
            width: barWidth,
            decoration: BoxDecoration(
              color: checked
                  ? const Color(0xFFD5E5DF)
                  : const Color(0xFF0E4436).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ],
    );
  }
}
