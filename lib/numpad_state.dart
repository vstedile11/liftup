import 'package:flutter/foundation.dart';

/// Sinaliza que o teclado numérico do treino está aberto. A tab bar escuta
/// isso e sai de cena para o teclado ocupar o rodapé (estilo Hevy).
final numPadOpen = ValueNotifier<bool>(false);
