(** TeX's maths as a line of Unicode text, as far as one can set it. *)

val to_text : string -> string
(** [to_text tex] is the maths [tex] says, its symbols as Unicode's, a script
    raised or lowered where Unicode has its every character, else after [^] or
    [_]; [\frac{a}{b}] is a/b, bracketed where either is longer than a
    character, and [\sqrt{x}] is √x likewise. A command it does not know is its
    name. *)
