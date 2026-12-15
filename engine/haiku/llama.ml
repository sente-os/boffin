type t
type token = int

let available = true

external init : unit -> unit = "brain_init"

external load :
  string ->
  context_tokens:int ->
  threads:int ->
  temperature:float ->
  seed:int ->
  t option = "brain_load"

external unload : t -> unit = "brain_unload"

external format :
  t -> roles:string array -> contents:string array -> string option
  = "brain_format"

external tokenize : t -> string -> token array = "brain_tokenize"
external context_size : t -> int = "brain_context_size"
external used : t -> int = "brain_used"
external clear : t -> unit = "brain_clear"
external stop : t -> unit = "brain_stop" [@@noalloc]
external decode : t -> token array -> int = "brain_decode"
external sample : t -> token = "brain_sample"
external is_end : t -> token -> bool = "brain_is_end"
external piece : t -> token -> string = "brain_piece"
