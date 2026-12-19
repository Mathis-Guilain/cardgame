class_name TestCase
extends RefCounted
## Classe de base de nos tests maison.
##
## Un fichier de test hérite de TestCase et déclare des fonctions dont le nom
## commence par `test_`. Le lanceur (tests/run_tests.gd) les appelle une par une.

## Erreurs relevées pendant le test en cours.
var failures: Array[String] = []


## Échoue si `condition` est fausse.
func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


## Échoue si `actual` est différent de `expected`.
func check_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		failures.append("%s (attendu : %s, obtenu : %s)" % [message, str(expected), str(actual)])
