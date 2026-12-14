(** Text that arrives in pieces cut anywhere, a character's bytes too. *)

val split : string -> string * string
(** [split s] is [(whole, rest)], [whole ^ rest = s]: [rest] is the start of a
    character [s] ends inside of, kept until the next piece comes, and [whole]
    all before it. Bytes that are no UTF-8 are passed on in [whole] unless they
    end [s]. *)
