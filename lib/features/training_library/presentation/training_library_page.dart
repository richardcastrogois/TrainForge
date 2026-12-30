import 'package:flutter/material.dart';
import 'package:trainforge/shared/widgets/scoped_route.dart';

import '../data/training_library.dart';
import 'training_session_page.dart';

String trainingLabel(BuildContext context, String key) {
  final language = Localizations.localeOf(context).languageCode;
  return (_labels[language] ?? _labels['en']!)[key] ?? _labels['en']![key]!;
}

const _labels = <String, Map<String, String>>{
  'en': {
    'did': 'I did this workout',
    'didSome': 'I did it: {n} of {t}',
    'mark': 'Mark as done: {e}',
    'marked': 'done',
    'about': 'Where this workout comes from',
    'how': 'How it went?',
    'when': 'When',
    'now': 'Now',
    'earlier': 'Earlier today',
    'otherDay': 'Another day',
    'howLong': 'How long',
    'noMinutes': 'not sure',
    'less': '5 minutes less',
    'more': '5 minutes more',
    'effort': 'Effort (optional)',
    'light': 'Light',
    'good': 'Good',
    'hard': 'Hard',
    'save': 'Save',
    'saved': 'Workout saved. It is in Progress.',
    'saveFailed': 'Could not save on this phone. Try again.',
    'onlyPhone':
        'It stays only on this phone. Changing phones, it does not come along.',
    'undo': 'Undo',
    'signIn': 'Sign in to keep your workouts.',
    'title': 'Ready workouts',
    'subtitle': 'Sessions from professional sources, by place and level',
    'place': 'Where will you train?',
    'level': 'Level',
    'empty': 'No session for this choice yet.',
    'loadFailed': 'The workout library could not be opened.',
    'minutes': 'min',
    'equipment': 'Equipment',
    'benefit': 'Benefit declared by the source',
    'exercises': 'Exercises',
    'dose': 'How much',
    'advice': 'Source recommendation',
    'audience': 'Who it is for',
    'source': 'Source',
    'openSource': 'Open source',
    'noLoad': 'No extra weight',
    'safety':
        'Stop if you feel pain, shortness of breath, dizziness or palpitations. If you have a health condition, talk to your doctor before starting. TrainForge does not prescribe exercise; the content is from the cited sources.',
    'content': 'Session content in Portuguese, as recorded from the source.',
  },
  'pt': {
    'did': 'Fiz este treino',
    'didSome': 'Fiz: {n} de {t}',
    'mark': 'Marcar como feito: {e}',
    'marked': 'feito',
    'about': 'De onde vem este treino',
    'how': 'Como foi o treino?',
    'when': 'Quando',
    'now': 'Agora',
    'earlier': 'Hoje, mais cedo',
    'otherDay': 'Outro dia',
    'howLong': 'Quanto tempo',
    'noMinutes': 'não sei',
    'less': '5 minutos a menos',
    'more': '5 minutos a mais',
    'effort': 'Esforço (opcional)',
    'light': 'Leve',
    'good': 'Bom',
    'hard': 'Pesado',
    'save': 'Guardar',
    'saved': 'Treino guardado. Ele está na Evolução.',
    'saveFailed': 'Não foi possível guardar neste celular. Tente de novo.',
    'onlyPhone':
        'Fica só neste celular. Se trocar de aparelho, ele não vai junto.',
    'undo': 'Desfazer',
    'signIn': 'Entre na sua conta para guardar os treinos.',
    'title': 'Treinos prontos',
    'subtitle': 'Sessões de fontes profissionais, por lugar e nível',
    'place': 'Onde você vai treinar?',
    'level': 'Nível',
    'empty': 'Ainda não há sessão para esta escolha.',
    'loadFailed': 'Não foi possível abrir a biblioteca de treinos.',
    'minutes': 'min',
    'equipment': 'Material',
    'benefit': 'Benefício declarado pela fonte',
    'exercises': 'Exercícios',
    'dose': 'Quanto fazer',
    'advice': 'Recomendação da fonte',
    'audience': 'Para quem',
    'source': 'Fonte',
    'openSource': 'Abrir a fonte',
    'noLoad': 'Sem peso extra',
    'safety':
        'Pare se sentir dor, falta de ar, tontura ou palpitação. Se você tem alguma condição de saúde, converse com seu médico antes de começar. O TrainForge não prescreve exercícios; o conteúdo é das fontes citadas.',
    'content': 'Conteúdo da sessão conforme registrado da fonte.',
  },
  'es': {
    'did': 'Hice este entrenamiento',
    'didSome': 'Hice: {n} de {t}',
    'mark': 'Marcar como hecho: {e}',
    'marked': 'hecho',
    'about': 'De dónde viene este entrenamiento',
    'how': '¿Cómo te fue?',
    'when': 'Cuándo',
    'now': 'Ahora',
    'earlier': 'Hoy, más temprano',
    'otherDay': 'Otro día',
    'howLong': 'Cuánto tiempo',
    'noMinutes': 'no sé',
    'less': '5 minutos menos',
    'more': '5 minutos más',
    'effort': 'Esfuerzo (opcional)',
    'light': 'Suave',
    'good': 'Bien',
    'hard': 'Pesado',
    'save': 'Guardar',
    'saved': 'Entrenamiento guardado. Está en Evolución.',
    'saveFailed': 'No se pudo guardar en este teléfono. Inténtalo de nuevo.',
    'onlyPhone':
        'Queda solo en este teléfono. Si cambias de aparato, no va contigo.',
    'undo': 'Deshacer',
    'signIn': 'Entra en tu cuenta para guardar los entrenamientos.',
    'title': 'Entrenamientos listos',
    'subtitle': 'Sesiones de fuentes profesionales, por lugar y nivel',
    'place': '¿Dónde vas a entrenar?',
    'level': 'Nivel',
    'empty': 'Todavía no hay sesión para esta elección.',
    'loadFailed': 'No se pudo abrir la biblioteca de entrenamientos.',
    'minutes': 'min',
    'equipment': 'Material',
    'benefit': 'Beneficio declarado por la fuente',
    'exercises': 'Ejercicios',
    'dose': 'Cuánto hacer',
    'advice': 'Recomendación de la fuente',
    'audience': 'Para quién',
    'source': 'Fuente',
    'openSource': 'Abrir la fuente',
    'noLoad': 'Sin peso extra',
    'safety':
        'Detente si sientes dolor, falta de aire, mareo o palpitaciones. Si tienes alguna condición de salud, habla con tu médico antes de empezar. TrainForge no prescribe ejercicios; el contenido es de las fuentes citadas.',
    'content':
        'Contenido de la sesión en portugués, tal como se registró de la fuente.',
  },
};

/// Place → level → sessions; everything offline from the bundled research asset.
class TrainingLibraryPage extends StatelessWidget {
  final Future<String> Function()? read;

  /// Preselected from the first answers; the person can still change both.
  final String? initialPlace, initialCell;
  const TrainingLibraryPage({
    super.key,
    this.read,
    this.initialPlace,
    this.initialCell,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(trainingLabel(context, 'title'))),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Text(trainingLabel(context, 'subtitle')),
        const SizedBox(height: 16),
        TrainingLibraryView(
          read: read,
          initialPlace: initialPlace,
          initialCell: initialCell,
        ),
      ],
    ),
  );
}

/// The place and level chips and the session list, without a page around it,
/// so the Treinos tab can show it directly.
class TrainingLibraryView extends StatefulWidget {
  final Future<String> Function()? read;
  final String? initialPlace, initialCell;
  const TrainingLibraryView({
    super.key,
    this.read,
    this.initialPlace,
    this.initialCell,
  });
  @override
  State<TrainingLibraryView> createState() => _TrainingLibraryViewState();
}

class _TrainingLibraryViewState extends State<TrainingLibraryView> {
  late final Future<TrainingLibrary> library = TrainingLibrary.load(
    widget.read,
  );
  late String? place = widget.initialPlace, cell = widget.initialCell;

  @override
  void didUpdateWidget(TrainingLibraryView old) {
    super.didUpdateWidget(old);
    // A new choice from the first answers moves the selection.
    if (old.initialPlace != widget.initialPlace ||
        old.initialCell != widget.initialCell) {
      place = widget.initialPlace;
      cell = widget.initialCell;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<TrainingLibrary>(
    future: library,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Text(trainingLabel(context, 'loadFailed'));
      }
      final lib = snapshot.data;
      // The bundled file opens in a moment; no spinner that never settles.
      if (lib == null) return const SizedBox(height: 120);
      final selected = lib.places.firstWhere(
        (p) => p.id == place,
        orElse: () => lib.places.first,
      );
      final level = selected.cells.firstWhere(
        (c) => c.id == cell,
        orElse: () => selected.cells.first,
      );
      final sessions = lib.forCell(level.id);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            trainingLabel(context, 'place'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in lib.places)
                ChoiceChip(
                  label: Text(p.name),
                  selected: p.id == selected.id,
                  onSelected: (_) => setState(() {
                    place = p.id;
                    cell = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            trainingLabel(context, 'level'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in selected.cells)
                ChoiceChip(
                  label: Text(_levelName(c)),
                  selected: c.id == level.id,
                  onSelected: (_) => setState(() => cell = c.id),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (sessions.isEmpty) Text(trainingLabel(context, 'empty')),
          for (final s in sessions)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                minVerticalPadding: 12,
                title: Text(
                  s.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  [
                    if (s.minutes != null)
                      '${s.minutes} ${trainingLabel(context, 'minutes')}',
                    if (s.equipment != null && s.equipment!.isNotEmpty)
                      s.equipment!,
                  ].join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => pushWithProfile<void>(
                  context,
                  TrainingSessionPage(session: s),
                ),
              ),
            ),
        ],
      );
    },
  );

  /// "Casa — iniciante" → "iniciante" (the place is already chosen above).
  String _levelName(TrainingCell c) {
    final parts = c.name.split(' — ');
    final level = parts.length > 1 ? parts.sublist(1).join(' — ') : c.name;
    return level.isEmpty ? c.name : level[0].toUpperCase() + level.substring(1);
  }
}
