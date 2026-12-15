type t
type token = int

let available = true

external init : unit -> unit = "boffin_init"

external load :
  string ->
  context_tokens:int ->
  threads:int ->
  temperature:float ->
  seed:int ->
  t option = "boffin_load"

external unload : t -> unit = "boffin_unload"

external format :
  t -> roles:string array -> contents:string array -> string option
  = "boffin_format"

external tokenize : t -> string -> token array = "boffin_tokenize"
external context_size : t -> int = "boffin_context_size"
external used : t -> int = "boffin_used"
external clear : t -> unit = "boffin_clear"
external stop : t -> unit = "boffin_stop" [@@noalloc]
external decode : t -> token array -> int = "boffin_decode"
external sample : t -> token = "boffin_sample"
external is_end : t -> token -> bool = "boffin_is_end"
external piece : t -> token -> string = "boffin_piece"
