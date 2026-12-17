extends RefCounted
## Local-only profile store. Keep the shipped 202 plain ConfigFile readable.
## Never promote *.new files: a write is committed only by same-folder rename.
## A SHA-256 detects incomplete transfers, not malicious edits.
const PRIMARY="user://lantern.cfg"
const BACKUP="user://lantern.cfg.bak"
const PREFIX=";lamp-v1="
const MAX_BYTES=16384
const TYPES={"touch":{"left":TYPE_BOOL,"guide":TYPE_BOOL,"precise":TYPE_BOOL,"assist":TYPE_BOOL,"travel":TYPE_INT},"sound":{"vibration":TYPE_BOOL,"on":TYPE_BOOL,"music":TYPE_BOOL},"trail":{"resume":TYPE_INT}}
static func valid(config):
 for section in TYPES:
  for key in TYPES[section]:
   if not config.has_section_key(section,key) or typeof(config.get_value(section,key))!=TYPES[section][key]:return false
 var signed_profile=config.has_section_key("touch","pearl")
 var n=12 if signed_profile else 8
 # Explicit counts protect new saves against truncated rows. Untagged legacy
 # records contain 8 or 12 entries only. Reject phantom, partial new chapters.
 if config.has_section_key("trail","size"):
  if not signed_profile or config.get_value("trail","size",null)!=32:return false
  n=32
 elif config.has_section_key("result","12") or config.has_section_key("awards","12"):
  return false
 for keyset in ["result","awards"]:
  if not config.has_section(keyset) or config.get_section_keys(keyset).size()!=n:return false
 for i in n:
  for name in ["result","awards"]:
   if not config.has_section_key(name,str(i)):return false
   var v=config.get_value(name,str(i),null)
   if typeof(v)!=TYPE_INT or v<0:return false
 if signed_profile:
  if typeof(config.get_value("touch","pearl",null))!=TYPE_INT:return false
  if typeof(config.get_value("touch","quiet_motion",null))!=TYPE_BOOL:return false
 return preload("res://Shop.gd").valid(config)
static func load_checked(path):
 if not FileAccess.file_exists(path):return null
 var f=FileAccess.open(path,FileAccess.READ)
 if f==null or f.get_length()<48 or f.get_length()>MAX_BYTES:return null
 var raw=f.get_as_text()
 f.close()
 var protected_file=raw.begins_with(PREFIX)
 if protected_file:
  var stop=raw.find("\n")
  if stop!=PREFIX.length()+64:return null
  var expect=raw.substr(PREFIX.length(),64)
  raw=raw.substr(stop+1)
  if raw.sha256_text()!=expect:return null
 # Our 202 writer had a uniform [result] prefix. Unknown formats do not get
 # silently promoted to a valid backup. Data comes only from this app's files.
 if not raw.begins_with("[result]"):return null
 var config=ConfigFile.new()
 if config.parse(raw)!=OK or not valid(config):return null
 return config
static func write_blob(path,bytes):
 var pending=path+".new"
 var f=FileAccess.open(pending,FileAccess.WRITE)
 if f==null:return false
 f.store_buffer(bytes)
 f.flush()
 var ok=f.get_error()==OK
 f.close()
 if not ok or FileAccess.get_file_as_bytes(pending)!=bytes:return false
 if DirAccess.rename_absolute(pending,path)!=OK:return false
 return FileAccess.get_file_as_bytes(path)==bytes
static func save(config):
 if not valid(config):return FAILED
 var body=config.encode_to_text()
 var bytes=(PREFIX+body.sha256_text()+"\n"+body).to_utf8_buffer()
 if bytes.size()>MAX_BYTES or not write_blob(PRIMARY,bytes):return FAILED
 # The mirror always matches a completed primary, not an uncommitted unlock.
 if not write_blob(BACKUP,bytes):return ERR_FILE_CANT_WRITE
 return OK
