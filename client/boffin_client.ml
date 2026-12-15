module Program = Guitype.Program

type role = Protocol.role = System | User | Assistant
type message = Protocol.message = { role : role; text : string }
type error = [ `Boffin of string ]

let error_to_string (`Boffin why) = "the Boffin Kit did not answer: " ^ why

(* An answer being written: where its text goes, and how it ends. *)
type asked = {
  on_text : string -> unit;
  finish : (unit, string) result Eio.Promise.u;
}

type t = { asked : (string, asked) Hashtbl.t; mutable last : int }

let hear t ~what fields =
  match Protocol.to_answer ~what fields with
  | Some (Text { id; text }) ->
      Option.iter (fun a -> a.on_text text) (Hashtbl.find_opt t.asked id)
  | Some (Done id) ->
      Option.iter
        (fun a -> ignore (Eio.Promise.try_resolve a.finish (Ok ()) : bool))
        (Hashtbl.find_opt t.asked id)
  | Some (Failed { id; why }) ->
      Option.iter
        (fun a -> ignore (Eio.Promise.try_resolve a.finish (Error why) : bool))
        (Hashtbl.find_opt t.asked id)
  | Some (Ready _) | None -> ()

let connect () =
  let t = { asked = Hashtbl.create 4; last = 0 } in
  Program.on_message ~from:Protocol.signature (fun _sender ~name fields ->
      hear t ~what:name fields);
  t

let send request =
  let what, fields = Protocol.of_request request in
  Program.send Protocol.signature ~name:what fields

let ask t messages ~on_text =
  t.last <- t.last + 1;
  let id = Int.to_string t.last in
  let finished, finish = Eio.Promise.create () in
  let answer = Buffer.create 256 in
  let on_text text =
    Buffer.add_string answer text;
    on_text text
  in
  Hashtbl.replace t.asked id { on_text; finish };
  Fun.protect
    ~finally:(fun () -> Hashtbl.remove t.asked id)
    (fun () ->
      match send (Ask { id; messages }) with
      | Error (`Undelivered why) -> Error (`Boffin why)
      | Ok () -> (
          match
            try Eio.Promise.await finished
            with Eio.Cancel.Cancelled _ as cancelled ->
              Eio.Cancel.protect (fun () ->
                  match send (Stop id) with
                  | Ok () | Error (`Undelivered _) -> ());
              raise cancelled
          with
          | Ok () -> Ok (Buffer.contents answer)
          | Error why -> Error (`Boffin why)))

module Session = struct
  type client = t

  type t = {
    client : client;
    instructions : string option;
    mutable conversation : message list;
  }

  let create client ?instructions () =
    { client; instructions; conversation = [] }

  let conversation t = t.conversation

  let respond t prompt ~on_text =
    let asked = t.conversation @ [ { role = User; text = prompt } ] in
    let told =
      match t.instructions with
      | Some text -> { role = System; text } :: asked
      | None -> asked
    in
    Result.map
      (fun answer ->
        t.conversation <- asked @ [ { role = Assistant; text = answer } ];
        answer)
      (ask t.client told ~on_text)
end

module Protocol = Protocol
