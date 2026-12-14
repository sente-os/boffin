(** The answer in a model's reply, as it is written: what a program is sent,
    without the thinking a reasoning model writes first. *)

type t

val create : unit -> t

val add : t -> string -> string
(** [add t text] takes the reply's next part, and gives what it adds to the
    answer, [""] while the model is thinking. *)
