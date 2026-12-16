(** Requests, answered one at a time by one model, in the order they come: the
    model loaded for the first, and unloaded once none has come for a while. *)

type 'model engine = {
  load : unit -> ('model, string) result;
  respond :
    'model ->
    Engine.message list ->
    on_text:(string -> unit) ->
    (unit, string) result;
  stop : 'model -> unit;
  unload : 'model -> unit;
}
(** The model: loading it, its answer to a conversation, stopping that answer at
    once, from another fiber, and unloading it. Each failure is a sentence. *)

type t

val start :
  sw:Eio.Switch.t ->
  mono_clock:_ Eio.Time.Mono.t ->
  ?idle:Mtime.Span.t ->
  'model engine ->
  t
(** Answers requests until [sw] ends, unloading the model once [idle] (five
    minutes unless given) passes with none. *)

val ask :
  t ->
  key:string ->
  Engine.message list ->
  on_text:(string -> unit) ->
  on_end:((unit, string) result -> unit) ->
  unit
(** Queues the request named [key], which is to be the only one of that name:
    [on_text] is called with each part of its answer, and [on_end] once, when it
    is whole, stopped, or failed. *)

val stop : t -> key:string -> unit
(** Stops the request named [key]: its answer if it is being written, the
    request if it waits; it then ends as a whole one does. Nothing, if none is
    of that name. *)
