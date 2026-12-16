(** A model's answer, its Markdown read into the blocks a window lays out. *)

module Tex = Tex

type style = { bold : bool; italic : bool; code : bool }

type run = { style : style; text : string }
(** Words written one way. *)

type block =
  | Paragraph of run list
  | Heading of int * run list  (** Its level, from 1 to 6. *)
  | Item of { depth : int; mark : string; runs : run list }
      (** A list's paragraph, [depth] lists in, from 0. The first of its item
          has its [mark], "•" or its number, the rest none. *)
  | Code of string
  | Rule

val blocks : string -> block list
(** The answer's blocks, in order. Markdown half written, as an answer is while
    it streams in, is read as far as it goes. *)

val text : run list -> string
(** The runs' words, one after another. *)
