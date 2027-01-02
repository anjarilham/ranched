class_name Waking
extends RefCounted
## Waking a creature from a file. The kind of file leans towards a species; a
## fingerprint of its contents decides everything else. So a file gives the same
## creature on every computer, and never a stronger one than the Lab sells.
## Files are only read. Nothing of them is kept but the fingerprint.

const PRICE := 50
## How often a creature is of the species its kind of file leans towards, in percent.
const LEAN := 60
## Larger files are read only in part: the start, the middle and the end.
const SLICE := 8 * 1024 * 1024

## What each kind of file leans towards, and how it seems to the people in the Lab.
const KINDS := {
	"music": {"species": "Juggler Octopus", "sense": "It hums a tune.", "ends": ["mp3", "wav", "ogg", "flac", "m4a", "aac", "wma", "mid", "midi", "opus", "aiff"]},
	"picture": {"species": "Embercrest", "sense": "It shimmers in many colours.", "ends": ["png", "jpg", "jpeg", "gif", "bmp", "webp", "svg", "tif", "tiff", "heic", "psd", "kra", "ico", "tga"]},
	"document": {"species": "Cottage Crab", "sense": "It smells of ink.", "ends": ["txt", "md", "pdf", "doc", "docx", "odt", "rtf", "csv", "xls", "xlsx", "ods", "ppt", "pptx", "epub", "html", "htm", "json", "xml", "log", "ini"]},
	"program": {"species": "Cragback", "sense": "It ticks like a clock.", "ends": ["exe", "msi", "dll", "bat", "cmd", "sh", "ps1", "py", "js", "ts", "gd", "cs", "c", "cpp", "h", "java", "jar", "apk", "lnk"]},
	"video": {"species": "Streamwyrm", "sense": "Something moves inside.", "ends": ["mp4", "mkv", "avi", "mov", "webm", "wmv", "m4v", "flv", "mpg", "mpeg", "ogv"]},
	"other": {"species": "Grumble Cloud", "sense": "Nobody can tell what is in it.", "ends": []},
}
## None of these is a name the Lab gives to those it sells.
const NAMES: Array[String] = [
	"Acorn", "Amber", "Anise", "Bellows", "Biscuit", "Bodkin", "Bramwell", "Button", "Caraway", "Clover",
	"Cricket", "Crumb", "Dapple", "Dumpling", "Ember", "Fennel", "Fern", "Fidget", "Fig", "Gizmo",
	"Gourd", "Hazel", "Hickory", "Ivy", "Jasper", "Juniper", "Kettle", "Lantern", "Lentil", "Magpie",
	"Mallow", "Marrow", "Mosaic", "Mustard", "Nettle", "Nutmeg", "Oats", "Olive", "Onion", "Parsley",
	"Patch", "Pepper", "Pickle", "Plum", "Quill", "Radish", "Rhubarb", "Rumble", "Sage", "Sorrel",
	"Sprocket", "Teasel", "Thimble", "Toffee", "Truffle", "Turnip", "Umber", "Walnut", "Whistle", "Yarrow",
]
const NATURES: Array[String] = [
	"Full of Questions", "Dreams of Numbers", "Remembers Everything", "Afraid of Magnets", "Counts Its Steps", "Very Organised",
	"Loves a Good Story", "Talks in Its Sleep", "Collects Shiny Things", "Cannot Whistle", "Bows to Strangers", "Always Hungry",
	"Older Than It Looks", "Laughs at Thunder", "Keeps a Secret", "Wary of Wednesdays", "Brave After Lunch", "Sings Off Key",
	"Distrusts Ducks", "Good at Waiting", "Easily Impressed", "Thinks It Is Tall", "Polite to Doors", "Never Lost, Only Late",
]
## What may be a little higher at the cost of another. Wits stay as they are: they
## decide whether a creature can be told its moves. Nothing falls below LOWEST.
const SWAPS := [["might", "agility"], ["vigor", "guard", "will"]]
const SWAP := 2
const LOWEST := 4


## {"ok", "error"}, or {"ok", "name", "kind", "print"}. Only reads the file.
static func read(path: String) -> Dictionary:
	var title := path.get_file()
	if DirAccess.dir_exists_absolute(path):
		return {"ok": false, "error": "That is a folder. Bring a single file."}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "%s could not be read. Is it open somewhere else?" % title}
	var size := file.get_length()
	if size == 0:
		return {"ok": false, "error": "%s is empty. There is nobody in there." % title}
	var starts: Array[int] = [0]
	if size > SLICE * 3:
		starts = [0, (size - SLICE) / 2, size - SLICE]
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	sum.update(("%d:" % size).to_ascii_buffer())
	for start in starts:
		file.seek(start)
		var wanted := SLICE if starts.size() > 1 else size
		var part := file.get_buffer(wanted)
		if part.size() != wanted:
			return {"ok": false, "error": "%s could not be read to its end." % title}
		sum.update(part)
	return {"ok": true, "name": title, "kind": kind_of(title), "print": sum.finish().hex_encode().left(32)}


static func kind_of(title: String) -> String:
	var end := title.get_extension().to_lower()
	for kind in KINDS:
		if end in KINDS[kind]["ends"]:
			return kind
	return "other"


## A number below `count` for one question about this file. Every question has its
## own, so that a new one does not change the answers to the others.
static func pick(fingerprint: String, question: String, count: int) -> int:
	return (fingerprint + question).sha256_text().left(8).hex_to_int() % count


## Who sleeps in this file: {"species", "mixed_with", "name", "nature", "swaps", "stature"},
## where a swap is [the stat that is higher, the one that is lower].
static func sleeper(kind: String, fingerprint: String) -> Dictionary:
	var species: String = KINDS[kind]["species"]
	if pick(fingerprint, "lean", 100) >= LEAN:
		var others := Lab.STOCK.keys().filter(func(s: String) -> bool: return s != species)
		species = others[pick(fingerprint, "species", others.size())]
	var mixed := ""
	var body: String = SpeciesCatalog.SPECIES[species]["body"]
	var parts := SpeciesCatalog.PARTS.keys()
	if parts.has(body):
		var giver: String = parts[pick(fingerprint, "mix", parts.size())]
		mixed = "" if giver == body else giver
	var base: Dictionary = SpeciesCatalog.SPECIES[species]["base_stats"]
	var swaps := []
	for group in SWAPS:
		var givers: Array = group.filter(func(s: String) -> bool: return int(base[s]) - SWAP >= LOWEST)
		if givers.is_empty():
			continue
		var less: String = givers[pick(fingerprint, "less " + group[0], givers.size())]
		var rest: Array = group.filter(func(s: String) -> bool: return s != less)
		swaps.append([rest[pick(fingerprint, "more " + group[0], rest.size())], less])
	return {
		"species": species, "mixed_with": mixed, "swaps": swaps, "stature": Lab.stature_for(fingerprint),
		"name": NAMES[pick(fingerprint, "name", NAMES.size())],
		"nature": NATURES[pick(fingerprint, "nature", NATURES.size())],
	}


static func wake(who: Dictionary, names_here: Array) -> MonsterData:
	var m := MonsterData.create({"species": who["species"], "personality": who["nature"], "bond": 28, "mixed_with": who["mixed_with"], "stature": who["stature"]})
	# Only when its name is taken on this ranch does it get the next one.
	var at := NAMES.find(who["name"])
	while names_here.has(NAMES[at]):
		at = (at + 1) % NAMES.size()
	m.display_name = NAMES[at]
	for swap in who["swaps"]:
		m.add_stat(swap[0], SWAP)
		m.add_stat(swap[1], -SWAP)
	return m


static func describe(who: Dictionary) -> String:
	var words: Array[String] = []
	for swap in who["swaps"]:
		words.append("A little more %s, a little less %s." % [(swap[0] as String).capitalize(), (swap[1] as String).capitalize()])
	return " ".join(words)
