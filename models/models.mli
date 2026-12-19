(** The models Boffin offers, and the ones on this computer. *)

type t = {
  name : string;  (** As a person reads it: "Qwen3 1.7B". *)
  about : string;  (** What it is good for, in a sentence. *)
  file : string;  (** Its file's name in the models folder. *)
  url : string;  (** Where it is downloaded from. *)
  bytes : int;
  sha256 : string;  (** Its file's SHA-256, in hexadecimal. *)
  thinks : bool;
      (** Whether it thinks before answering, unless told [/no_think]. *)
}

val catalogue : t list
(** The models offered, smallest of each family first. *)

val of_file : string -> t option
(** The catalogue's model in that file. *)

type tuning = { temperature : float; context : int; thinking : bool }
(** How a model answers: how freely it picks its words, 0 to 1.5; how many
    tokens of the chat it reads; and, if it can, whether it thinks first. *)

val default_tuning : tuning
(** 0.7, 4,096 tokens, thinking. *)

val contexts : int list
(** The contexts a person can choose from, smallest first. *)

val tunings_of_string : string -> (string * tuning) list
(** Each model file's tuning, as {!tunings_to_string} wrote them; a line it
    cannot read is passed over. *)

val tunings_to_string : (string * tuning) list -> string

val tuning : (string * tuning) list -> string -> tuning
(** The model file's tuning, or {!default_tuning}. *)

val name_of_file : string -> string
(** The name of the model in that file: the catalogue's, or what comes before a
    GGUF file's quantisation, "Q4_K_M" or "F16", its dashes spaces. *)

val size : int -> string
(** A size as a person reads it: "1.1 GB", "400 MB". *)

val installed : string -> string list
(** The GGUF files in the models folder, by name. *)

type error = [ `Model of string ]

val error_to_string : error -> string

type download =
  ?timeout:Mtime.Span.t ->
  ?on_progress:(int -> unit) ->
  url:string ->
  string ->
  (Guitype_web.outcome, Guitype_web.error) result
(** Fetches the address into the file, as {!Guitype_web.download} does. *)

val install :
  download:download ->
  folder:string ->
  on_progress:(int -> unit) ->
  t ->
  (unit, [> error ]) result
(** Downloads the model into the folder, and keeps it only if its SHA-256 is the
    catalogue's. [on_progress] is given the bytes fetched so far. *)

val remove : folder:string -> string -> (unit, [> error ]) result
(** Takes the model's file out of the folder. *)
