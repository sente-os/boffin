(** A language model, loaded from a GGUF file and run on the processor by
    llama.cpp. A model answers one call at a time. *)

(** Why a model could not do what was asked. *)
type failure =
  | Unsupported  (** llama.cpp is not built for this system. *)
  | Unreadable
      (** The file is no model llama.cpp can load, or there is too little memory
          for it. *)
  | Unloaded  (** The model was unloaded. *)
  | No_chat_format  (** The model names no chat format llama.cpp knows. *)
  | Context_full
      (** The conversation and its answer outgrow the model's context. *)
  | Decoding of int  (** llama.cpp failed, with its status. *)

type error = [ `Model of failure ]

val error_to_string : error -> string
(** The error, in a sentence. *)

module Utf8 : module type of Utf8
module Reply : module type of Reply

type t

val load :
  ?context_tokens:int ->
  ?threads:int ->
  ?temperature:float ->
  ?seed:int ->
  string ->
  (t, [> error ]) result
(** [load path] loads the model in the file [path], with room for
    [context_tokens] (4096 unless given) of conversation and answer, run on
    [threads] (one a processor unless given), answering at [temperature] (0.7
    unless given) from [seed] (a new one each time unless given). The file is
    mapped, not read: its pages are read as they are needed. The fiber waits
    while another thread loads it. *)

val unload : t -> unit
(** Frees the model's memory at once; a call after it is [Unloaded]. *)

(** Who said a message. *)
type role = System | User | Assistant

type message = { role : role; text : string }

val respond :
  t -> message list -> on_text:(string -> unit) -> (unit, [> error ]) result
(** [respond t messages ~on_text] writes the model's answer to [messages], in
    the model's own chat format, calling [on_text] with each part of it as it is
    written, each whole characters, until the model ends it or {!stop} is
    called. Cancelling the fiber stops it once the model's step under way ends,
    and the model stays loaded. *)

val stop : t -> unit
(** Stops the answer being written at once, from any fiber or thread, even in
    the middle of reading a long conversation: {!respond} returns [Ok ()] with
    what was written. *)
