(** The signs of the buttons that download a model and remove it. *)

type t = hovered:bool -> Guitype.Drawing.size -> unit Guitype.Drawing.t list
(** A sign, as {!Guitype.Icon_button.make} draws it. *)

val download : t
(** An arrow down to a line, in the link colour. *)

val remove : t
(** A bin, faint until the pointer is over it. *)
