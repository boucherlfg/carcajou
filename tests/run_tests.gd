extends SceneTree
# Runs every test_* method of every tests/test_*.gd (except test_case.gd).


func _initialize() -> void:
	var total := 0
	var failed := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			printerr("FAIL %s: cannot be loaded" % file)
			total += 1
			failed += 1
			continue
		for method in script.get_script_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			var test: TestCase = script.new()
			test.call(test_name)
			total += 1
			if test.assertions == 0:
				test.failures.append("made no assertion")
			if test.failures.is_empty():
				print("PASS %s %s" % [file, test_name])
			else:
				failed += 1
				for failure in test.failures:
					printerr("FAIL %s %s: %s" % [file, test_name, failure])
	print("%d tests, %d failed" % [total, failed])
	quit(1 if failed > 0 or total == 0 else 0)
