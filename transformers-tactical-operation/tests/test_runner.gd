extends RefCounted

## Headless test entry point (run via script).
## Usage: godot --headless --script res://tests/test_runner.gd --path <project>
## Escribe res://tests/_last_run.result con "PASS" o "FAIL N" e imprime el
## resumen. Godot sale con código 0 al terminar el script; el resultado real
## está en el fichero de salida y en la salida estándar.

const RESULT_PATH := "res://tests/_last_run.result"


func _init() -> void:
	# Cargar los scripts de prueba para registrar sus class_name globalmente.
	load("res://tests/framework/test_case.gd")
	load("res://tests/test_catalog.gd")
	load("res://tests/test_validators.gd")

	var catalog_test := ClassDB.instantiate("TestCatalog")
	var validators_test := ClassDB.instantiate("TestValidators")

	var failed_catalog: int = 0
	var failed_validators: int = 0
	var results_catalog: Variant = {}
	var results_validators: Variant = {}

	if catalog_test != null:
		failed_catalog = int(catalog_test.call("run"))
		results_catalog = catalog_test.call("get_results")
	if validators_test != null:
		failed_validators = int(validators_test.call("run"))
		results_validators = validators_test.call("get_results")

	var total_passed: int = int(results_catalog["passed"]) + int(results_validators["passed"])
	var total_failed: int = int(results_catalog["failed"]) + int(results_validators["failed"])

	_write_result(total_passed, total_failed)
	_print_summary(total_passed, total_failed, results_catalog, results_validators)


func _write_result(passed: int, failed: int) -> void:
	var line: String = "PASS" if failed == 0 else "FAIL %d" % failed
	var file := FileAccess.open(RESULT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_line(line)
		file.store_line("passed=%d" % passed)
		file.store_line("failed=%d" % failed)
		file.close()


func _print_summary(total_passed: int, total_failed: int, results_catalog: Variant, results_validators: Variant) -> void:
	print("")
	print("==============================================")
	print(" TEST RUNNER SUMMARY")
	print("==============================================")
	print("Passed: %d" % total_passed)
	print("Failed: %d" % total_failed)
	print("Cases:  2 (TestCatalog, TestValidators)")
	print("----------------------------------------------")
	print("  TestCatalog:    passed=%d failed=%d" % [int(results_catalog["passed"]), int(results_catalog["failed"])])
	print("  TestValidators: passed=%d failed=%d" % [int(results_validators["passed"]), int(results_validators["failed"])])
	print("==============================================")
	if total_failed == 0:
		print("RESULT: ALL TESTS PASSED")
	else:
		print("RESULT: %d TEST(S) FAILED" % total_failed)
	print("==============================================")
