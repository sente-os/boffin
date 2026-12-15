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

type request = {
  key : string;
  messages : Engine.message list;
  on_text : string -> unit;
  on_end : (unit, string) result -> unit;
}

type t = {
  requests : request Eio.Stream.t;
  waiting : (string, unit) Hashtbl.t;
  stopped : (string, unit) Hashtbl.t;
  mutable answering : (string * (unit -> unit)) option;
}

let five_minutes = Mtime.Span.(5 * min)

let answer t engine model request =
  let stopped, stop = Eio.Promise.create () in
  t.answering <-
    Some
      ( request.key,
        fun () ->
          engine.stop model;
          ignore (Eio.Promise.try_resolve stop () : bool) );
  let result =
    Eio.Fiber.first
      (fun () -> engine.respond model request.messages ~on_text:request.on_text)
      (fun () -> Ok (Eio.Promise.await stopped))
  in
  t.answering <- None;
  request.on_end result

let rec wait t engine ~idle loaded =
  match loaded with
  | None -> serve t engine ~idle None (Eio.Stream.take t.requests)
  | Some model -> (
      match
        Eio.Time.Timeout.run idle (fun () -> Ok (Eio.Stream.take t.requests))
      with
      | Ok request -> serve t engine ~idle loaded request
      | Error `Timeout ->
          engine.unload model;
          wait t engine ~idle None)

and serve t engine ~idle loaded request =
  Hashtbl.remove t.waiting request.key;
  if Hashtbl.mem t.stopped request.key then (
    Hashtbl.remove t.stopped request.key;
    request.on_end (Ok ());
    wait t engine ~idle loaded)
  else
    match loaded with
    | Some model ->
        answer t engine model request;
        wait t engine ~idle loaded
    | None -> (
        match engine.load () with
        | Error why ->
            request.on_end (Error why);
            wait t engine ~idle None
        | Ok model ->
            answer t engine model request;
            wait t engine ~idle (Some model))

let start ~sw ~mono_clock ?(idle = five_minutes) engine =
  let t =
    {
      requests = Eio.Stream.create max_int;
      waiting = Hashtbl.create 8;
      stopped = Hashtbl.create 8;
      answering = None;
    }
  in
  let idle = Eio.Time.Timeout.v mono_clock idle in
  Eio.Fiber.fork_daemon ~sw (fun () -> wait t engine ~idle None);
  t

let ask t ~key messages ~on_text ~on_end =
  Hashtbl.replace t.waiting key ();
  Eio.Stream.add t.requests { key; messages; on_text; on_end }

let stop t ~key =
  match t.answering with
  | Some (answering, stop) when String.equal answering key -> stop ()
  | Some _ | None ->
      if Hashtbl.mem t.waiting key then Hashtbl.replace t.stopped key ()
