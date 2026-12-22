class_name DialogueLine
extends Resource
## Une réplique : qui parle, et ce qu'il dit.

## Nom affiché (ex. « Hermine »). Vide = narration.
@export var speaker: String = ""

@export_multiline var text: String = ""

## Ce qui se passe sur la table pendant cette réplique (la fin du jeu). Vide = rien.
@export var cue: StringName = &""
