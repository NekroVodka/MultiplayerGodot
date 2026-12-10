class_name TestRunner
extends RefCounted

## Discovers and runs test_* methods on one or more TestCase instances.
## Returns the total number of failed assertions and prints a summary.

var total_passed: int = 0
var total_failed: int = 0
var case_results: Array[Dictionary] = []


func run_case(case_obj: TestCase) -> Dictionary:
	var failed := case_obj.run()
	var result: Dictionary = {
		"class": case_obj.get_class(),
		"passed": case_obj.passed_count,
		"failed": case_obj.failed_count,
		"failures": case_obj.failures.duplicate(),
	}
	total_passed += case_obj.passed_count
	total_failed += case_obj.failed_count
	case_results.append(result)
	return result


func run_all(cases: Array[TestCase]) -> int:
	total_passed = 0
	total_failed = 0
	case_results = []
	for case_obj in cases:
		run_case(case_obj)
	_print_summary()
	return total_failed


func _print_summary() -> void:
	print("")
	print("==============================================")
	print(" TEST RUNNER SUMMARY")
	print("==============================================")
	print("Passed: %d" % total_passed)
	print("Failed: %d" % total_failed)
	print("Cases:  %d" % case_results.size())
	for result in case_results:
		var status := "PASS" if result["failed"] == 0 else "FAIL"
		print("  [%s] %s (passed=%d failed=%d)" % [status, result["class"], result["passed"], result["failed"]])
		for failure in result["failures"]:
			var msg := failure.get("message", "")
			print("      - %s: %s%s" % [failure["op"], failure["detail"], " (" + msg + ")" if not msg.is_empty() else ""])
	print("==============================================")
	if total_failed == 0:
		print("RESULT: ALL TESTS PASSED")
	else:
		print("RESULT: %d TEST(S) FAILED" % total_failed)
	print("==============================================")
