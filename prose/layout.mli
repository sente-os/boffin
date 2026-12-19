(** An answer set for a width: where each word and box of it is. Sente's
    Markdown sets a document's page so. *)

type t

type target = { word : int option; link : string option }
(** What is under the pointer: a word, by its place in the answer, and the
    address it leads to. *)

type measure =
  bold:bool -> face:Guitype.Drawing.face -> size:float -> string -> float

val set : measure:measure -> width:float -> em:float -> Page.block list -> t
val height : t -> float

val draw :
  t ->
  seen:Guitype.Drawing.rect ->
  selected:(int * int) option ->
  target Guitype.Drawing.t list
(** What shows of it where it is [seen], the words from one place to another
    selected. *)

val text : t -> int * int -> string
(** The words from one place to another, as they are copied. *)
