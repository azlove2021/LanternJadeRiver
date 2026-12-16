extends RefCounted
## Scene checks write settings and checkpoints. Refuse existing player profiles
## even if the caller accidentally sets the test variable in a regular shell.
static func ready():
 if OS.get_environment("JADERIVER_TEST_PROFILE")!="isolated":return false
 var directory=OS.get_environment("XDG_DATA_HOME")
 if directory.is_empty() or not directory.is_absolute_path():return false
 var current=ProjectSettings.globalize_path("user://").simplify_path()
 if not current.begins_with(directory.simplify_path()+"/"):return false
 for path in ["user://lantern.cfg","user://lantern.cfg.bak","user://lantern-run.bin"]:
  if FileAccess.file_exists(path):return false
 return true
