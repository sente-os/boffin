(** A model's reply, as far as it is written, and the thinking a reasoning model
    writes first, between [<think>] and [</think>]. *)

type t =
  | Answer of string  (** No thinking: the reply is the answer. *)
  | Thinking of string  (** Thinking, not finished yet. *)
  | Thought of { thinking : string; answer : string }
      (** Thinking finished, and the answer so far. *)

val of_text : string -> t
(** The reply in [text], so far: a [<think>] that starts it, or a part of one,
    begins thinking. Each part is trimmed of the blank lines around it. *)
