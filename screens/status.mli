(** The words a status row says how far an answer is. *)

val words : string -> string
(** How many words [text] has, as "1 word" or "410 words". *)

val span : Mtime.Span.t -> string
(** A span in whole seconds, as "41 s", or "1 min 5 s" past a minute. *)
