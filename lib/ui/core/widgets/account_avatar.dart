import 'package:material_ui/material_ui.dart';

import '../../../domain/models/account.dart';
import '../../../domain/models/bank_preset.dart';
import '../icon_catalog.dart';

/// Displays a distinctive brand emblem badge for Philippine banks & e-wallets,
/// or a clean Material icon badge for custom wallets (Cash, Credit Card, etc.).
class AccountAvatar extends StatelessWidget {
  const AccountAvatar({super.key, required this.account, this.size = 40});

  final Account account;
  final double size;

  @override
  Widget build(BuildContext context) {
    final preset = PhBankCatalog.byKey(account.brandKey);
    if (preset != null) {
      return BankPresetBadge(preset: preset, size: size);
    }

    final color = Color(account.colorValue);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        IconCatalog.byCode(
          account.iconCode,
          fallback: Icons.account_balance_wallet_outlined,
        ),
        color: color,
        size: size * 0.54,
      ),
    );
  }
}

/// Crisp brand-styled logo badge rendered offline at any DPI for a [BankPreset].
class BankPresetBadge extends StatelessWidget {
  const BankPresetBadge({super.key, required this.preset, this.size = 40});

  final BankPreset preset;
  final double size;

  @override
  Widget build(BuildContext context) {
    final primary = Color(preset.primaryColor);
    final accent = Color(preset.accentColor);
    final textColor = Color(preset.textColor);
    final radius = size * 0.28;

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            primary,
            Color.lerp(primary, Colors.black, 0.16) ?? primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          _buildBrandAccent(preset.key, accent, size),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: size * 0.08),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                preset.shortMark,
                maxLines: 1,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w900,
                  fontSize: _fontSizeFor(preset.shortMark, size),
                  letterSpacing: preset.shortMark.length >= 4 ? -0.5 : 0.2,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _fontSizeFor(String mark, double size) {
    if (mark.length == 1) return size * 0.52;
    if (mark.length == 2) return size * 0.40;
    if (mark.length == 3) return size * 0.31;
    return size * 0.25;
  }

  Widget _buildBrandAccent(String key, Color accent, double size) {
    switch (key) {
      case 'bpi':
        // Signature BPI crimson + gold arch/ribbon bottom strip
        return Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: size * 0.16,
          child: ColoredBox(color: accent),
        );
      case 'bdo':
        // Signature BDO blue + bold gold underline bar
        return Positioned(
          left: size * 0.14,
          right: size * 0.14,
          bottom: size * 0.14,
          height: size * 0.11,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        );
      case 'unionbank':
        // UnionBank orange + geometric diagonal corner accent
        return Positioned(
          right: -size * 0.18,
          top: -size * 0.18,
          child: Transform.rotate(
            angle: 0.78,
            child: Container(
              width: size * 0.46,
              height: size * 0.46,
              color: accent.withValues(alpha: 0.28),
            ),
          ),
        );
      case 'maribank':
        // MariBank warm coral + golden wave/sun arc at top-right
        return Stack(
          children: <Widget>[
            Positioned(
              right: -size * 0.12,
              top: -size * 0.12,
              child: Container(
                width: size * 0.46,
                height: size * 0.46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.35),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: size * 0.14,
              child: ColoredBox(color: accent.withValues(alpha: 0.75)),
            ),
          ],
        );
      case 'gcash':
        // GCash signature circular ring accent
        return Container(
          width: size * 0.78,
          height: size * 0.78,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: accent.withValues(alpha: 0.55),
              width: size * 0.06,
            ),
          ),
        );
      case 'gotyme':
        // GoTyme cyan ring dot at top right
        return Positioned(
          right: size * 0.14,
          top: size * 0.14,
          child: Container(
            width: size * 0.18,
            height: size * 0.18,
            decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
          ),
        );
      default:
        // Subtle diagonal accent stripe for all other PH banks
        return Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: size * 0.13,
          child: ColoredBox(color: accent.withValues(alpha: 0.8)),
        );
    }
  }
}
