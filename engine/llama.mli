(** libllama: a model, its context and its sampler, made and freed together. One
    call at a time on a model, and none after {!unload}. *)

type t
type token = int

val available : bool
(** Whether libllama is built for this system. *)

val init : unit -> unit
(** Once, before {!load}. *)

val load :
  string ->
  context_tokens:int ->
  threads:int ->
  temperature:float ->
  seed:int ->
  t option

val unload : t -> unit
val format : t -> roles:string array -> contents:string array -> string option
val tokenize : t -> string -> token array
val context_size : t -> int
val used : t -> int
val clear : t -> unit

val stop : t -> unit
(** Ends the decode under way at once, from any thread, and every decode after
    it until {!clear}. *)

val decode : t -> token array -> int
val sample : t -> token
val is_end : t -> token -> bool
val piece : t -> token -> string
