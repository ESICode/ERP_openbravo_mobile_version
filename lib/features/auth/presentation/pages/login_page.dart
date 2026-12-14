import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/config/env.dart';
import '../../../../core/error/errors.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/logging/log_viewer.dart';
import '../../../../core/widgets/app_visibility_icon.dart';
import '../../../../core/widgets/confirm_exit.dart';
import '../state/auth_controller.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _username;
  final _password = TextEditingController();
  String? _errorMessage;
  String? _noticeMessage;
  bool _obscure = true;

  // Kept for the design only: it is not persisted and does not change how the
  // session is stored.
  bool _rememberMe = false;

  @override
  void initState() {
    super.initState();
    _username = TextEditingController(
      text: ref.read(hasSeedCredentialsProvider) ? Env.username : '',
    );

    // Login never starts with a keyboard: no field autofocuses, and a keyboard
    // left over from another screen is dismissed after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
    });
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // A retry must not be blocked by the previous failure message. The message
    // stays while the user edits the fields and only clears on the next tap.
    if (_errorMessage != null || _noticeMessage != null) {
      setState(() {
        _errorMessage = null;
        _noticeMessage = null;
      });
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final success = await ref
        .read(authControllerProvider.notifier)
        .login(username: _username.text.trim(), password: _password.text);

    if (success || !mounted) return;

    final error = ref.read(authControllerProvider).error;
    // The backend's own failure text wins; it is mapped into the failure when
    // the login endpoint sends an envelope message.
    final message = failureMessage(error ?? const UnknownFailure());

    // No dialog and no SnackBar: the rejection is shown in the inline banner
    // under the fields so the user keeps their typed credentials in view.
    setState(() {
      _errorMessage = message;
      _noticeMessage = null;
    });
  }

  void _openForgotPassword() {
    // There is no reset endpoint yet. Do not simulate an OTP flow and do not
    // pop anything up: show a small inline note under the row instead.
    setState(() => _noticeMessage = AppStrings.featureComingSoon);
  }

  /// Back on the login screen is the app's outermost level, so it asks before
  /// closing instead of dropping the user onto the splash screen.
  Future<void> _handleBack() async {
    if (await confirmExit(context)) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    const palette = _LoginPalette.light;
    final isLoading = ref.watch(authControllerProvider).isLoading;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          unawaited(_handleBack());
        },
        child: Scaffold(
          backgroundColor: palette.backgroundTop,
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusScope.of(context).unfocus(),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [palette.backgroundTop, palette.backgroundBottom],
                ),
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 350),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _LanguageChip(palette: palette),
                            const SizedBox(height: 20),
                            GestureDetector(
                              // Long-press the logo to read the log file. On a
                              // release build `adb shell run-as` cannot reach
                              // the sandbox, so this is the only way in.
                              onLongPress: () =>
                                  unawaited(showLogViewer(context)),
                              child: const _FullHero(),
                            ),
                            const SizedBox(height: 40),
                            const _FieldLabel(
                              text: AppStrings.usernameLabel,
                              palette: palette,
                            ),
                            _LoginField(
                              controller: _username,
                              hint: AppStrings.usernameHint,
                              icon: Icons.person_outline,
                              palette: palette,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.username],
                              enabled: !isLoading,
                              hasError: _errorMessage != null,
                              validator: (value) =>
                                  (value == null || value.trim().isEmpty)
                                  ? AppStrings.usernameRequired
                                  : null,
                            ),
                            const SizedBox(height: 18),
                            const _FieldLabel(
                              text: AppStrings.passwordLabel,
                              palette: palette,
                            ),
                            _LoginField(
                              controller: _password,
                              hint: AppStrings.passwordHint,
                              icon: Icons.lock_outline,
                              palette: palette,
                              obscureText: _obscure,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              enabled: !isLoading,
                              hasError: _errorMessage != null,
                              onSubmitted: (_) => _submit(),
                              validator: (value) =>
                                  (value == null || value.isEmpty)
                                  ? AppStrings.passwordRequired
                                  : null,
                              suffixIcon: IconButton(
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                                icon: AppVisibilityIcon(
                                  obscured: _obscure,
                                  color: palette.icon,
                                ),
                                highlightColor: Colors.transparent,
                                splashColor: Colors.transparent,
                                hoverColor: Colors.transparent,
                                focusColor: Colors.transparent,
                                tooltip: _obscure
                                    ? AppStrings.showPassword
                                    : AppStrings.hidePassword,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _RememberRow(
                              value: _rememberMe,
                              palette: palette,
                              enabled: !isLoading,
                              onChanged: (value) =>
                                  setState(() => _rememberMe = value),
                              onForgotPassword: _openForgotPassword,
                            ),
                            if (_noticeMessage != null) ...[
                              const SizedBox(height: 8),
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _noticeMessage!,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: palette.muted,
                                  ),
                                ),
                              ),
                            ],
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 12),
                              Semantics(
                                liveRegion: true,
                                child: _ErrorBanner(message: _errorMessage!),
                              ),
                            ],
                            const SizedBox(height: 24),
                            _LoginButton(
                              label: AppStrings.signIn,
                              isLoading: isLoading,
                              onPressed: _submit,
                            ),
                          ],
                        ),
                      ),
                    ),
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

class _LoginPalette {
  const _LoginPalette({
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.fieldFill,
    required this.fieldBorder,
    required this.hint,
    required this.label,
    required this.muted,
    required this.icon,
    required this.accent,
    required this.chipBackground,
    required this.chipBorder,
    required this.checkboxBorder,
  });

  static const _LoginPalette light = _LoginPalette(
    backgroundTop: Color(0xFFFFFFFF),
    backgroundBottom: Color(0xFFFFFFFF),
    fieldFill: Color(0xFFF3F6FB),
    fieldBorder: Color(0xFFE8EEF8),
    hint: Color(0xFF8C97A8),
    label: Color(0xFF0F172A),
    muted: Color(0xFF64748B),
    icon: Color(0xFF94A3B8),
    accent: Color(0xFF2F63FF),
    chipBackground: Color(0xFFFFFFFF),
    chipBorder: Color(0xFFE5EAF5),
    checkboxBorder: Color(0xFFCBD5E1),
  );

  final Color backgroundTop;
  final Color backgroundBottom;
  final Color fieldFill;
  final Color fieldBorder;
  final Color hint;
  final Color label;
  final Color muted;
  final Color icon;
  final Color accent;
  final Color chipBackground;
  final Color chipBorder;
  final Color checkboxBorder;
}

class _LanguageChip extends StatelessWidget {
  const _LanguageChip({required this.palette});

  final _LoginPalette palette;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: palette.chipBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: palette.chipBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.language, size: 16, color: palette.muted),
            const SizedBox(width: 6),
            Text(
              AppStrings.languageCode,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.label,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Login hero circle ------------------------------------------------------
//
// The whole motif is painted by [_HeroCirclesPainter]: the blue orb, the two
// rings and the two accent dots. Change a value below and hot reload.
//
// The hero is a fixed 414 x 330 box, so every value below is in those
// coordinates and shares [_heroCenter] with the ESI ERP logo.

/// Centre of the orb, both rings and the logo.
const Offset _heroCenter = Offset(207, 165);

/// Radius of the blue orb behind the logo.
const double _orbRadius = 90.5;

/// Blue orb gradient, sampled from the original artwork: centre to edge.
const List<Color> _orbGradientColors = [
  Color(0xFFCCD8FE),
  Color(0xFFDAE3FF),
  Color(0xFFE5ECFF),
  Color(0xFFF0F4FF),
  Color(0xFFF6F9FF),
];
const List<double> _orbGradientStops = [0, 0.26, 0.52, 0.78, 1];

/// Blue ring around the orb. It may sit inside, on, or outside [_orbRadius].
const double _innerRingRadius = 116.5;
const Color _innerRingColor = Color(0xFFD9E4FA);

/// Wide ring floating in the white space around the orb.
const double _outerRingRadius = 155.5;
const Color _outerRingColor = Color(0xFFE4E9FC);

/// Stroke thickness shared by both rings.
const double _ringWidth = 1;

/// Decorative dots. They keep their position when a ring radius changes.
const Offset _mintDotCenter = Offset(70, 90);
const double _mintDotRadius = 3.6;
const Color _mintDotColor = Color(0xFF89DFD9);

const Offset _purpleDotCenter = Offset(336, 185);
const double _purpleDotRadius = 3.2;
const Color _purpleDotColor = Color(0xFFABA3F9);

/// Full design hero: the painted circle plus the supplied image slices.
class _FullHero extends StatelessWidget {
  const _FullHero();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 414),
        child: AspectRatio(
          aspectRatio: 414 / 330,
          child: FittedBox(
            fit: BoxFit.fill,
            child: SizedBox(
              width: 414,
              height: 330,
              child: Stack(
                children: [
                  // Orb, rings and dots are painted first, so the circle
                  // always stays behind the ESI ERP logo.
                  Positioned.fill(
                    child: CustomPaint(painter: _HeroCirclesPainter()),
                  ),
                  Positioned(
                    top: 44,
                    left: 250,
                    child: _ElevatedImage(
                      asset: 'assets/branding/secure_access_badge.png',
                      width: 56,
                      height: 56,
                      radius: 16,
                    ),
                  ),
                  Positioned(
                    top: 137.5,
                    left: 114.5,
                    child: Image.asset(
                      'assets/branding/esi_erp_logo.png',
                      width: 185,
                      height: 55,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                  Positioned(
                    top: 263,
                    left: 70,
                    child: _ElevatedImage(
                      asset: 'assets/branding/connected_account_badge.png',
                      width: 216,
                      height: 39,
                      radius: 19.5,
                      semanticLabel: AppStrings.tagline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints the hero orb, rings and accent dots.
///
/// The hero is laid out at 414 x 330 and then scaled by the enclosing
/// [FittedBox]; scaling the canvas keeps the strokes crisp at any size.
class _HeroCirclesPainter extends CustomPainter {
  /// Not `const` on purpose: a fresh instance on every build makes
  /// [shouldRepaint] run, so a hot reload repaints with the new constants
  /// instead of reusing the cached picture.
  _HeroCirclesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 414, size.height / 330);

    final orbRect = Rect.fromCircle(center: _heroCenter, radius: _orbRadius);
    canvas.drawCircle(
      _heroCenter,
      _orbRadius,
      Paint()
        ..shader = const RadialGradient(
          colors: _orbGradientColors,
          stops: _orbGradientStops,
        ).createShader(orbRect),
    );

    void drawRing(double radius, Color color) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _ringWidth
        ..isAntiAlias = true;
      canvas.drawCircle(_heroCenter, radius, paint);
    }

    drawRing(_innerRingRadius, _innerRingColor);
    drawRing(_outerRingRadius, _outerRingColor);

    void drawDot(Offset center, double radius, Color color) {
      canvas.drawCircle(center, radius, Paint()..color = color);
    }

    drawDot(_mintDotCenter, _mintDotRadius, _mintDotColor);
    drawDot(_purpleDotCenter, _purpleDotRadius, _purpleDotColor);

    canvas.restore();
  }

  // The constants above are the only inputs, so always repaint on rebuild:
  // a hot reload then shows a changed radius or colour right away.
  @override
  bool shouldRepaint(covariant _HeroCirclesPainter oldDelegate) => true;
}

/// Asset card with a soft shadow, used for the badge and the tagline pill.
class _ElevatedImage extends StatelessWidget {
  const _ElevatedImage({
    required this.asset,
    required this.width,
    required this.height,
    required this.radius,
    this.semanticLabel,
  });

  final String asset;
  final double width;
  final double height;
  final double radius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Image.asset(
        asset,
        width: width,
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        semanticLabel: semanticLabel,
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.text, required this.palette});

  final String text;
  final _LoginPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: palette.label,
        ),
      ),
    );
  }
}

class _LoginField extends StatelessWidget {
  const _LoginField({
    required this.controller,
    required this.hint,
    required this.icon,
    required this.palette,
    this.obscureText = false,
    this.suffixIcon,
    this.validator,
    this.textInputAction,
    this.autofillHints,
    this.enabled = true,
    this.hasError = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final _LoginPalette palette;
  final bool obscureText;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      enabled: enabled,
      autofocus: false,
      validator: validator,
      onFieldSubmitted: onSubmitted,
      cursorColor: palette.accent,
      style: TextStyle(fontSize: 15, color: palette.label),
      decoration: InputDecoration(
        filled: true,
        fillColor: palette.fieldFill,
        hintText: hint,
        hintStyle: TextStyle(fontSize: 15, color: palette.hint),
        prefixIcon: Icon(icon, size: 20, color: palette.icon),
        prefixIconConstraints: const BoxConstraints(minWidth: 48),
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        // A zero-size widget flips the error border on without adding a second
        // copy of the message, which the page renders in its own banner.
        error: hasError ? const SizedBox.shrink() : null,
        border: _border(palette.fieldBorder),
        enabledBorder: _border(palette.fieldBorder),
        disabledBorder: _border(palette.fieldBorder),
        focusedBorder: _border(palette.accent, width: 1.5),
        errorBorder: _border(errorColor),
        focusedErrorBorder: _border(errorColor, width: 1.5),
      ),
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

class _RememberRow extends StatelessWidget {
  const _RememberRow({
    required this.value,
    required this.palette,
    required this.enabled,
    required this.onChanged,
    required this.onForgotPassword,
  });

  final bool value;
  final _LoginPalette palette;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  final VoidCallback onForgotPassword;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: enabled ? () => onChanged(!value) : null,
          borderRadius: BorderRadius.circular(8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: value,
                  onChanged: enabled
                      ? (checked) => onChanged(checked ?? false)
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  side: BorderSide(color: palette.checkboxBorder, width: 1.5),
                  activeColor: palette.accent,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppStrings.rememberMe,
                style: TextStyle(fontSize: 13, color: palette.muted),
              ),
            ],
          ),
        ),
        const Spacer(),
        TextButton(
          onPressed: enabled ? onForgotPassword : null,
          style: TextButton.styleFrom(
            foregroundColor: palette.accent,
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            AppStrings.forgotPassword,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 18, color: colors.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  const _LoginButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2C55F0), Color(0xFF3C7DFF)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x332F63FF),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          child: Center(
            child: isLoading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
