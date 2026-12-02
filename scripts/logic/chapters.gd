class_name Chapters
extends RefCounted
## The registry of chapter ids (M07 review #7). A save may only name a chapter listed here, so
## the deadline and the completion flag always refer to the same chapter.

const PATHS: Dictionary = {
	"chapter_1": "res://data/chapters/chapter_1.tres",
}
const FIRST: String = "chapter_1"


static func exists(id: String) -> bool:
	return PATHS.has(id)


static func def(id: String) -> ChapterDef:
	return load(PATHS[id]) as ChapterDef if PATHS.has(id) else null
