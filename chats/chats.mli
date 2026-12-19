(** Conversations with a model, kept between runs, one file each. *)

type speaker = Person | Model
type turn = { speaker : speaker; text : string }

type t = {
  id : string;  (** Its file's name, unique, from when it began. *)
  title : string;
  started : Ptime.t;
  model : string;  (** The model's file, as the models folder names it. *)
  turns : turn list;
}

val create : started:Ptime.t -> model:string -> question:string -> t
(** A chat begun at [started] with [question], titled by it. *)

val title : string -> string
(** A question's first line, cut to about forty characters at a word, with "…"
    where it is cut. *)

(** When a chat began, as a list of chats is grouped. *)
type age = Today | Yesterday | Last_week | Last_month | Older

val age : now:Ptime.t -> tz_offset_s:int -> Ptime.t -> age
(** How long before [now] the instant was, by the days of the time zone
    [tz_offset_s] seconds east of UTC. *)

val age_heading : age -> string

val grouped : now:Ptime.t -> tz_offset_s:int -> t list -> (age * t list) list
(** The chats, newest first, under their ages, the youngest first; an age
    without chats is left out. *)

(** {1 Kept} *)

type error = [ `Storage of string ]

val error_to_string : error -> string

val to_message : t -> Guitype_haiku.Message.t
(** The chat as its file holds it, without its [id], which is the file's name.
*)

val of_message : string -> Guitype_haiku.Message.t -> t option
(** The chat of that [id] a message holds; [None] if it holds no chat. *)

val read_all : string -> t list
(** The chats kept in the folder; a file that is no chat is passed over. *)

val write : string -> t -> (unit, [> error ]) result
(** Keeps the chat in the folder, in place of what it held of it. *)

val remove : string -> t -> (unit, [> error ]) result
(** Takes the chat's file out of the folder, if it was ever kept there. *)
