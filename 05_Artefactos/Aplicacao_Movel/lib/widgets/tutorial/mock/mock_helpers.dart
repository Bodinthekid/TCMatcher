import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../shared_widgets.dart';

/// Pequenos construtores de posicionamento absoluto usados pelos ecrãs de
/// demonstração do tutorial. As coordenadas seguem o Figma, num palco de
/// 393x852 (ver `TutorialStage`).
const String mockImagesPath = 'assets/images/tutorial';

Widget mockText(
  double left,
  double top,
  String text,
  double size,
  Color color, {
  FontWeight weight = FontWeight.w400,
  double? spacing,
  double? width,
  double? right,
  double? height,
  TextAlign? align,
  bool fit = false,
}) {
  final t = Text(
    text,
    textAlign: align,
    style: TextStyle(
      color: color,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: spacing,
      height: height,
    ),
  );
  if (right != null) {
    return Positioned(right: right, top: top, child: t);
  }
  return Positioned(
    left: left,
    top: top,
    width: width,
    child: (width == null || fit) ? _NoWrap(t) : t,
  );
}

/// Mantém o texto numa só linha, reduzindo-o se não couber.
class _NoWrap extends StatelessWidget {
  final Widget child;

  const _NoWrap(this.child);

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: child,
  );
}

Widget mockBox(
  double left,
  double top,
  double w,
  double h, {
  Color? color,
  Color? border,
  double borderWidth = 1,
  double radius = 0,
  Widget? child,
  BoxShape shape = BoxShape.rectangle,
}) {
  return Positioned(
    left: left,
    top: top,
    width: w,
    height: h,
    child: Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: shape,
        borderRadius: shape == BoxShape.circle
            ? null
            : BorderRadius.circular(radius),
        border: border == null
            ? null
            : Border.all(color: border, width: borderWidth),
      ),
      child: child,
    ),
  );
}

Widget mockIcon(
  double left,
  double top,
  IconData icon,
  double size,
  Color color,
) {
  return Positioned(
    left: left,
    top: top,
    child: Icon(icon, size: size, color: color),
  );
}

Widget mockImage(
  double left,
  double top,
  double w,
  double h,
  String name, {
  BorderRadius? radius,
  bool circle = false,
}) {
  final image = Image.asset(
    '$mockImagesPath/$name',
    width: w,
    height: h,
    fit: BoxFit.cover,
  );
  return Positioned(
    left: left,
    top: top,
    width: w,
    height: h,
    child: circle
        ? ClipOval(child: image)
        : ClipRRect(borderRadius: radius ?? BorderRadius.zero, child: image),
  );
}

/// Painel escuro com o logótipo do jogo, usado quando não há imagem do evento.
Widget mockLogoPanel(
  double left,
  double top,
  double w,
  double h,
  String asset,
) {
  return Positioned(
    left: left,
    top: top,
    width: w,
    height: h,
    child: ClipRRect(
      borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)),
      child: ColoredBox(
        color: AppColors.background,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Image.asset(asset, fit: BoxFit.contain),
        ),
      ),
    ),
  );
}

Widget mockDivider(double left, double top, double w) =>
    mockBox(left, top, w, 1, color: AppColors.cardBorder);

/// Botão do cabeçalho (o mesmo [HeaderIconButton] da app, à direita do título).
Widget mockHeaderButton(double top, IconData icon) => Positioned(
  right: 20,
  top: top,
  child: HeaderIconButton(icon: icon, onTap: () {}),
);

Widget mockSearchBar(double top, String hint) => Stack(
  children: [
    mockBox(
      20,
      top,
      353,
      52,
      color: AppColors.surface,
      border: AppColors.cardBorder,
      radius: 16,
    ),
    mockIcon(38, top + 15, Icons.search, 22, AppColors.textSecondary),
    mockText(72, top + 16, hint, 16, AppColors.textSecondary),
    mockIcon(335, top + 15, Icons.tune, 22, AppColors.accentCyan),
  ],
);

/// Filtros de jogo (os [CircularGameIcon] da app) seguidos do botão "Todos".
Widget mockGameFilters(double top) {
  const games = <(IconData, Color)>[
    (Icons.catching_pokemon, AppColors.pokemonGold),
    (Icons.change_history_rounded, AppColors.yugiohPurple),
    (Icons.local_fire_department_outlined, AppColors.magicOrange),
    (Icons.anchor_rounded, AppColors.onePieceBlue),
  ];
  return Stack(
    children: [
      for (var i = 0; i < games.length; i++)
        Positioned(
          left: 20 + i * 48.0,
          top: top + 4,
          child: CircularGameIcon(
            icon: games[i].$1,
            color: games[i].$2,
            isSelected: true,
            onTap: () {},
          ),
        ),
      mockBox(244, top, 62, 46, color: AppColors.primaryPurple, radius: 23),
      mockText(
        244,
        top + 13,
        'Todos',
        17,
        AppColors.textPrimary,
        weight: FontWeight.w500,
        width: 62,
        align: TextAlign.center,
      ),
    ],
  );
}

/// Avatar circular com o ponto de estado no canto (como no [UserAvatar]).
Widget mockAvatar(
  double left,
  double top,
  double size,
  String asset,
  Color status,
) {
  return Stack(
    children: [
      mockImage(left, top, size, size, asset, circle: true),
      mockBox(
        left + size - 15,
        top + size - 15,
        14,
        14,
        shape: BoxShape.circle,
        color: AppColors.surface,
      ),
      mockBox(
        left + size - 13,
        top + size - 13,
        10,
        10,
        shape: BoxShape.circle,
        color: status,
      ),
    ],
  );
}
