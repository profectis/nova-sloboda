extends Translation
## Shows a translation without the mark "[MT]" of machine drafts, which only matters to reviewers.

const MARK := "[MT] "

var _source: Translation


## Puts itself in the place of the translation into this language, if there is one.
static func replace(language: String) -> void:
	for source in TranslationServer.find_translations(language, true):
		if source.get_script() == null:
			var clean: Translation = load("res://game/draft_translation.gd").new()
			clean._source = source
			clean.locale = source.locale
			clean.plural_rules_override = source.plural_rules_override
			TranslationServer.remove_translation(source)
			TranslationServer.add_translation(clean)


func _get_message(message: StringName, context: StringName) -> StringName:
	return str(_source.get_message(message, context)).trim_prefix(MARK)


func _get_plural_message(message: StringName, plural: StringName, count: int, context: StringName) -> StringName:
	return str(_source.get_plural_message(message, plural, count, context)).trim_prefix(MARK)
