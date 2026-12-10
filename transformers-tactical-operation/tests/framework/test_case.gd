class_name TestCase
extends RefCounted

## Base class for headless tests.
## Subclasses define methods whose names start with "test_".
## Each method should use the assert_* helpers below to record results.

var passed_count: int = 0
var failed_count: int = 0
var failures: Array[Dictionary] = []

func _init() -> void:
	reset()


func reset() -> void:
	passed_count = 0
	failed_count = 0
	failures = []


# ----------------------------------------------------------------
# Runner
# ----------------------------------------------------------------

func run() -> int:
	reset()
	var methods = get_method_list()
	for method in methods:
		var name: String = method
		if name.begins_with("test_"):
			var callable := Callable(this, name)
			callable.call()
	return failed_count


# ----------------------------------------------------------------
# Assertions
# ----------------------------------------------------------------

func assert_eq(actual, expected, message: String = "") -> bool:
	if actual == expected:
		passed_count += 1
		return true
	_failure("eq", "expected=%s actual=%s" % [str(expected), str(actual)], message)
	return false


func assert_not_eq(actual, unexpected, message: String = "") -> bool:
	if actual != unexpected:
		passed_count += 1
		return true
	_failure("not_eq", "value=%s should not be %s" % [str(actual), str(unexpected)], message)
	return false


func assert_true(condition: bool, message: String = "") -> bool:
	if condition:
		passed_count += 1
		return true
	_failure("true", "condition was false", message)
	return false


func assert_false(condition: bool, message: String = "") -> bool:
	if not condition:
		passed_count += 1
		return true
	_failure("false", "condition was true", message)
	return false


func assert_not_null(value, message: String = "") -> bool:
	if value != null:
		passed_count += 1
		return true
	_failure("not_null", "value was null", message)
	return false


func assert_null(value, message: String = "") -> bool:
	if value == null:
		passed_count += 1
		return true
	_failure("null", "value was not null", message)
	return false


func assert_gt(actual, expected, message: String = "") -> bool:
	if actual > expected:
		passed_count += 1
		return true
	_failure("gt", "actual=%s expected>%s" % [str(actual), str(expected)], message)
	return false


func assert_gte(actual, expected, message: String = "") -> bool:
	if actual >= expected:
		passed_count += 1
		return true
	_failure("gte", "actual=%s expected>=%s" % [str(actual), str(expected)], message)
	return false


func assert_lt(actual, expected, message: String = "") -> bool:
	if actual < expected:
		passed_count += 1
		return true
	_failure("lt", "actual=%s expected<%s" % [str(actual), str(expected)], message)
	return false


func assert_lte(actual, expected, message: String = "") -> bool:
	if actual <= expected:
		passed_count += 1
		return true
	_failure("lte", "actual=%s expected<=%s" % [str(actual), str(expected)], message)
	return false


func assert_in(item, container, message: String = "") -> bool:
	var found := false
	if container is Array:
		found = container.has(item)
	elif container is Dictionary:
		found = container.has(item)
	if found:
		passed_count += 1
		return true
	_failure("in", "item=%s not in container" % str(item), message)
	return false


func assert_not_in(item, container, message: String = "") -> bool:
	var found := false
	if container is Array:
		found = container.has(item)
	elif container is Dictionary:
		found = container.has(item)
	if not found:
		passed_count += 1
		return true
	_failure("not_in", "item=%s should not be in container" % str(item), message)
	return false


func assert_range(value: int, min_value: int, max_value: int, message: String = "") -> bool:
	if value >= min_value and value <= max_value:
		passed_count += 1
		return true
	_failure("range", "value=%s not in [%d,%d]" % [value, min_value, max_value], message)
	return false


# ----------------------------------------------------------------
# Results accessor
# ----------------------------------------------------------------

func get_results() -> Dictionary:
	return {
		"passed": passed_count,
		"failed": failed_count,
		"failures": failures.duplicate(),
	}


# ----------------------------------------------------------------
# Internal
# ----------------------------------------------------------------

func _failure(op: String, detail: String, message: String) -> void:
	failed_count += 1
	var entry: Dictionary = {
		"op": op,
		"detail": detail,
	}
	if not message.is_empty():
		entry["message"] = message
	failures.append(entry)
	print("  FAIL %s: %s%s" % [op, detail, " - " + message if not message.is_empty() else ""])
