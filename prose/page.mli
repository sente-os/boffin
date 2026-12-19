(** A model's answer, its Markdown read as what it says, to be laid out. *)

type style = {
  bold : bool;
  italic : bool;
  code : bool;
  struck : bool;
  link : string option;
}

type inline =
  | Words of style * string
  | Break  (** A new line within its paragraph. *)

type mark =
  | Bullet
  | Number of int
  | Task of bool  (** Whether it is ticked. *)

type align = Left | Center | Right

type block =
  | Heading of int * inline list  (** From 1 to 6. *)
  | Paragraph of inline list
  | Code of string
  | Quote of block list
  | List of item list
  | Table of {
      aligns : align list;
      heads : inline list list;
      rows : inline list list list;
    }
  | Rule

and item = { mark : mark; blocks : block list }

val of_string : string -> block list
(** The answer's blocks, in order, its maths as {!Tex} writes it. Markdown half
    written, as an answer is while it streams in, is read as far as it goes. *)
