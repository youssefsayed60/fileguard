import '../rules/extension_rule.dart';
import '../rules/file_size_rule.dart';
import '../rules/mime_type_rule.dart';
import '../rules/signature_rule.dart';
import '../rules/validation_rule.dart';

/// Registry of named [ValidationRule] instances that can be looked up or
/// composed into policies.
final class RuleRegistry {
  final Map<String, ValidationRule> _rules = <String, ValidationRule>{};

  /// Creates an empty [RuleRegistry], optionally pre-populated with [rules].
  RuleRegistry([Iterable<ValidationRule> rules = const []]) {
    for (final rule in rules) {
      register(rule);
    }
  }

  /// Creates a [RuleRegistry] pre-populated with FileGuard's built-in rules.
  factory RuleRegistry.withDefaults() {
    return RuleRegistry([
      FileSizeRule(),
      const ExtensionRule(),
      const MimeTypeRule(),
      const SignatureRule(),
    ]);
  }

  /// Registers [rule] under [ValidationRule.id].
  ///
  /// Throws [StateError] if a rule with the same ID is already registered
  /// unless [replace] is `true`.
  void register(ValidationRule rule, {bool replace = false}) {
    if (!replace && _rules.containsKey(rule.id)) {
      throw StateError(
        'A rule with id "${rule.id}" is already registered.',
      );
    }
    _rules[rule.id] = rule;
  }

  /// Removes the rule registered with [id], returning it if present.
  ValidationRule? unregister(String id) => _rules.remove(id);

  /// Returns the rule registered under [id], or `null` if not found.
  ValidationRule? operator [](String id) => _rules[id];

  /// Whether a rule with [id] is registered.
  bool contains(String id) => _rules.containsKey(id);

  /// Unmodifiable view of all registered rules in insertion order.
  List<ValidationRule> get rules => List.unmodifiable(_rules.values);

  /// Resolves an ordered list of rules for [ruleIds].
  ///
  /// Throws [ArgumentError] if any requested ID is not registered.
  List<ValidationRule> resolveAll(Iterable<String> ruleIds) {
    final resolved = <ValidationRule>[];
    for (final id in ruleIds) {
      final rule = _rules[id];
      if (rule == null) {
        throw ArgumentError.value(
          id,
          'ruleIds',
          'No rule registered with id "$id".',
        );
      }
      resolved.add(rule);
    }
    return List.unmodifiable(resolved);
  }
}
