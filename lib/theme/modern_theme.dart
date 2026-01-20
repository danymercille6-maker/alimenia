// modern_theme.dart - Thème Chic, Discret et Masculin
// Adapté pour le style "Gentleman's Club" (Ardoise & Or)

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Alias pour la compatibilité, utilise AppTheme
/// @deprecated Utilisez AppColors de theme/app_colors.dart
class ModernColors {
  // Utilise AppTheme pour cohérence totale avec le thème

  // Or Antique / Bronze (utilise AppTheme)
  static const Color chicGold = AppTheme.chicAccent;
  static const Color chicGoldDark = AppTheme.chicAccentDark;

  // Gris Ardoise (Slate) (utilise AppTheme)
  static const Color chicSlate = AppTheme.chicSurface;
  static const Color chicDarkBg = AppTheme.chicBackground;

  // Gradients "Gentleman" (utilise AppTheme)
  static LinearGradient get primaryGradient => const LinearGradient(
        colors: [AppTheme.chicAccent, AppTheme.chicAccentDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [AppTheme.chicSurface, AppTheme.chicBackground],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Redirections standard (utilise AppTheme)
  static const primary = AppTheme.chicAccent;
  static const background = AppTheme.chicBackground;
  static const surface = AppTheme.chicSurface;
  static const textPrimary = AppTheme.textLight;
  static const textSecondary = AppTheme.textGrey;
  static const outline = AppTheme.textGrey; // Utilise textGrey avec opacité si nécessaire

  // Pour la compatibilité (utilise AppTheme)
  static const error = AppTheme.error;
  static const success = AppTheme.success;
  static const info = AppTheme.info;
  static const warning = AppTheme.warning;
  static const surfaceVariant = AppTheme.chicSurfaceLight;

  // Gradients pour compatibilité
  static const backgroundGradient = LinearGradient(
        colors: [
          chicDarkBg,
          chicSlate,
          chicDarkBg,
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );
}

/// Widget "Verre Fumé" (Smoked Glass) - Plus sombre et mystérieux
class GlassmorphismCard extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final BorderRadius? borderRadius;
  final EdgeInsets? padding;
  final Color? borderColor;

  const GlassmorphismCard({
    super.key,
    required this.child,
    this.blur = 8.0, // Flou un peu plus léger pour la netteté
    this.opacity = 0.6, // Plus opaque car fond sombre
    this.borderRadius,
    this.padding,
    this.borderColor,
    double? borderWidth, // Ignoré, on force fin
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding ?? const EdgeInsets.all(20),
          decoration: BoxDecoration(
            // Effet fumé : Noir/Gris transparent au lieu de blanc
            color: (ModernColors.chicSlate).withOpacity(opacity),
            borderRadius: borderRadius ?? BorderRadius.circular(16),
            border: Border.all(
              // Bordure très fine, dorée ou grise
              color: borderColor ?? ModernColors.chicGold.withOpacity(0.15),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 15,
                spreadRadius: -2,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Effet de brillance "Luxe" (Reflet doré subtil)
class ShimmerEffect extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const ShimmerEffect({
    super.key,
    required this.child,
    this.duration = const Duration(seconds: 3), // Plus lent = plus classe
  });

  @override
  State<ShimmerEffect> createState() => _ShimmerEffectState();
}

class _ShimmerEffectState extends State<ShimmerEffect>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: [
                Colors.white.withOpacity(0),
                // Reflet légèrement doré au lieu de blanc pur
                const Color(0xFFF8F0D0).withOpacity(0.1),
                Colors.white.withOpacity(0),
              ],
              stops: [
                0.0,
                _controller.value,
                1.0,
              ],
              begin: Alignment(-1.0 + _controller.value * 2, -0.5),
              end: Alignment(1.0 + _controller.value * 2, 0.5),
            ).createShader(bounds);
          },
          blendMode: BlendMode.srcATop,
          child: widget.child,
        );
      },
    );
  }
}

/// Carte Moderne Chic - Gris Ardoise avec bordure active Dorée
class ModernCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? gradientColor;
  final bool enableHover;
  final EdgeInsets? padding;
  final BorderRadius? borderRadius;

  const ModernCard({
    super.key,
    required this.child,
    this.onTap,
    this.gradientColor,
    this.enableHover = true,
    this.padding,
    this.borderRadius,
  });

  @override
  State<ModernCard> createState() => _ModernCardState();
}

class _ModernCardState extends State<ModernCard>
    with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150), // Réactif mais ferme
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) {
        if (widget.enableHover && widget.onTap != null) {
          setState(() => _isHovered = true);
          _controller.forward();
        }
      },
      onExit: (_) {
        if (widget.enableHover) {
          setState(() => _isHovered = false);
          _controller.reverse();
        }
      },
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => _controller.forward(),
        onTapUp: (_) => _controller.reverse(),
        onTapCancel: () => _controller.reverse(),
        child: AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: Container(
                padding: widget.padding ?? const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  // Fond Gris Ardoise mat
                  color: ModernColors.chicSlate,
                  borderRadius:
                      widget.borderRadius ?? BorderRadius.circular(16),
                  border: Border.all(
                    // Bordure s'illumine en Or au survol
                    color: _isHovered
                        ? ModernColors.chicGold.withOpacity(0.6)
                        : Colors.white.withOpacity(0.05),
                    width: _isHovered ? 1.5 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(_isHovered ? 0.3 : 0.2),
                      blurRadius: _isHovered ? 15 : 8,
                      offset: Offset(0, _isHovered ? 6 : 4),
                    ),
                  ],
                ),
                child: widget.child,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Bouton Gradient "Lingot d'Or" - Élégant et contrasté
class GradientButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final Gradient? gradient;
  final IconData? icon;
  final double? width;
  final double? height;
  final Color? foregroundColor; // Couleur du texte et de l'icône

  const GradientButton({
    super.key,
    required this.text,
    this.onPressed,
    this.gradient,
    this.icon,
    this.width,
    this.height,
    this.foregroundColor, // Par défaut null, utilise la couleur actuelle (noir)
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Si aucun gradient fourni, on utilise le gradient Or par défaut
    final effectiveGradient = widget.gradient ?? ModernColors.primaryGradient;

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onPressed?.call();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              width: widget.width,
              height: widget.height ?? 54, // Hauteur standard un peu plus fine
              decoration: BoxDecoration(
                gradient: effectiveGradient,
                borderRadius:
                    BorderRadius.circular(14), // Coins légèrement moins ronds
                boxShadow: [
                  BoxShadow(
                    color: ModernColors.chicGold.withOpacity(0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.onPressed,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(
                            widget.icon,
                            // Utilise foregroundColor si fourni, sinon noir par défaut
                            color: widget.foregroundColor ?? const Color(0xFF1A1A1A),
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                        ],
                        Text(
                          widget.text
                              .toUpperCase(), // Majuscule pour style masculin
                          style: TextStyle(
                            // Utilise foregroundColor si fourni, sinon noir par défaut
                            color: widget.foregroundColor ?? const Color(0xFF1A1A1A),
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Indicateur de progression minimaliste
class ModernCircularProgress extends StatelessWidget {
  final double progress; // 0.0 à 1.0
  final double size;
  final Color? color;
  final String? label;
  final double? fontSize;

  const ModernCircularProgress({
    super.key,
    required this.progress,
    this.size = 100,
    this.color,
    this.label,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? ModernColors.chicGold;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Cercle de fond (Gris foncé fin)
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: 1.0,
              strokeWidth: 4, // Plus fin et élégant
              valueColor: AlwaysStoppedAnimation<Color>(
                Colors.white.withOpacity(0.05),
              ),
            ),
          ),
          // Cercle de progression (Or)
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 4, // Plus fin
              strokeCap: StrokeCap.round,
              valueColor: AlwaysStoppedAnimation<Color>(effectiveColor),
            ),
          ),
          // Label au centre
          if (label != null)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label!,
                  style: TextStyle(
                    fontSize: fontSize ?? size * 0.18,
                    fontWeight: FontWeight.w600,
                    color: ModernColors.textPrimary,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${(progress * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: (fontSize ?? size * 0.2) * 0.7,
                    color: ModernColors.textSecondary,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Extension pour les animations (Fade / Slide)
extension AnimationExtensions on Widget {
  Widget fadeIn({
    Duration duration = const Duration(milliseconds: 600), // Plus lent
    Curve curve = Curves.easeOutQuad,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: curve,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: child,
        );
      },
      child: this,
    );
  }

  Widget slideIn({
    Duration duration = const Duration(milliseconds: 600), // Plus lent
    Curve curve = Curves.easeOutCubic,
    Offset offset = const Offset(0, 30),
  }) {
    return TweenAnimationBuilder<Offset>(
      tween: Tween(begin: offset, end: Offset.zero),
      duration: duration,
      curve: curve,
      builder: (context, value, child) {
        return Transform.translate(
          offset: value,
          child: child,
        );
      },
      child: this,
    );
  }
}
