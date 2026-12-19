(** Boffin's window: a chat with a model that runs on this computer, the chats
    kept, and its settings, where models are downloaded and tuned. *)

type 'model engine = {
  load : Models.tuning -> string -> ('model, Engine.error) result;
      (** Loads the model in the file, to answer as the tuning says. *)
  respond :
    'model ->
    Engine.message list ->
    on_text:(string -> unit) ->
    (unit, Engine.error) result;
  stop : 'model -> unit;
  unload : 'model -> unit;
}
(** What runs a model, as {!Engine} does: one is loaded at a time. *)

type chats = {
  read_all : unit -> Chats.t list;
  write : Chats.t -> (unit, Chats.error) result;
  remove : Chats.t -> (unit, Chats.error) result;
}
(** Where chats are kept between runs, as {!Chats} keeps them in a folder. *)

type outside = {
  install :
    folder:string ->
    on_progress:(int -> unit) ->
    Models.t ->
    (unit, Models.error) result;
      (** Downloads a model into the folder, as {!Models.install} does. *)
  open_url : string -> (unit, Guitype.Program.error) result;
      (** Opens a link in the program that does. *)
  copy : string -> unit;  (** Puts the text on the clipboard. *)
}
(** What else the window reaches outside the program. *)

val make :
  mono_clock:_ Eio.Time.Mono.t ->
  engine:'model engine ->
  chats:chats ->
  outside:outside ->
  folder:string ->
  icon:string ->
  now:(unit -> Ptime.t) ->
  tz_offset_s:int ->
  unit ->
  unit
(** Opens the window. The models on this computer are the files in [folder].
    [icon] is the file whose icon stands for Boffin. [mono_clock] times an
    answer, and [now] dates a chat, grouped by the days [tz_offset_s] seconds
    east of UTC. The program ends with the window: a download under way is given
    up, and an answer is kept as far as it went.

    @raise Invalid_argument outside {!Guitype.App.run}. *)
