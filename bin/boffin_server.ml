(* The Boffin Kit's service: a program without a window that others send
   their questions to, as Haiku's servers are, answered one at a time by the
   one model, which is loaded for the first and unloaded once idle. A program
   that sends to it starts it. *)

module App = Guitype.App
module Haiku = Guitype_haiku
module Program = Guitype.Program
module Protocol = Boffin_client.Protocol
module Reactive = Guitype.Reactive
module Worker = Service.Worker

(* The model the service answers with, and whether it thinks first: the
   smallest of the catalogue's on this computer, or the first other in the
   folder. Programs never choose one. *)
let chosen ~folder =
  let installed = Models.installed folder in
  match
    List.find_opt
      (fun (m : Models.t) -> List.exists (String.equal m.file) installed)
      Models.catalogue
  with
  | Some m -> Some (m.file, m.thinks)
  | None -> (
      match installed with file :: _ -> Some (file, false) | [] -> None)

(* A program asks for an answer, not for the model's thinking, which would
   only keep it waiting. *)
let without_thinking : Engine.message list -> Engine.message list = function
  | { role = System; text } :: rest ->
      { role = System; text = text ^ "\n\n/no_think" } :: rest
  | messages -> { role = System; text = "/no_think" } :: messages

let to_engine : Protocol.message -> Engine.message = function
  | { role = System; text } -> { role = System; text }
  | { role = User; text } -> { role = User; text }
  | { role = Assistant; text } -> { role = Assistant; text }

let engine ~folder : (Engine.t * bool) Worker.engine =
  {
    load =
      (fun () ->
        match chosen ~folder with
        | None -> Error "No model is installed: choose one in Boffin."
        | Some (file, thinks) ->
            Result.map
              (fun model -> (model, thinks))
              (Result.map_error Engine.error_to_string
                 (Engine.load (Filename.concat folder file))));
    respond =
      (fun (model, thinks) messages ~on_text ->
        let answer = Service.Answer.create () in
        Result.map_error Engine.error_to_string
          (Engine.respond model
             (if thinks then without_thinking messages else messages)
             ~on_text:(fun text ->
               match Service.Answer.add answer text with
               | "" -> ()
               | added -> on_text added)));
    stop = (fun (model, _) -> Engine.stop model);
    unload = (fun (model, _) -> Engine.unload model);
  }

(* Answers each request with its text, then its end; a program gone while
   its answer is written stops it. A request is named by the program's
   signature and its own id for it. *)
let serve ~folder worker sender ~name fields =
  let key id = Option.value ~default:"" (Program.id sender) ^ "\n" ^ id in
  let send answer =
    let what, fields = Protocol.of_answer answer in
    Program.reply sender ~name:what fields
  in
  match Protocol.to_request ~what:name fields with
  | None -> ()
  | Some (Stop id) -> Worker.stop worker ~key:(key id)
  | Some (Readiness id) -> (
      (* Asked as a program decides whether to offer what the model does,
         at once, not after the answers queued. *)
      match send (Ready { id; ready = Option.is_some (chosen ~folder) }) with
      | Ok () | Error (`Undelivered _) -> ())
  | Some (Ask { id; messages }) ->
      Worker.ask worker ~key:(key id)
        (List.map to_engine messages)
        ~on_text:(fun text ->
          match send (Text { id; text }) with
          | Ok () -> ()
          | Error (`Undelivered _) -> Worker.stop worker ~key:(key id))
        ~on_end:(fun result ->
          match
            send
              (match result with
              | Ok () -> Done id
              | Error why -> Failed { id; why })
          with
          (* A program gone before its answer ended has nothing to tell. *)
          | Ok () | Error (`Undelivered _) -> ())

(* The system leaves a program running when its package goes, and this one
   would answer on for a Boffin that is not there. A live query hears of each
   change of packages, and no longer finds the program once it is gone; one
   run from where it was built is never found, and stays. *)
let quit_once_uninstalled () =
  let programs =
    Haiku.Query.live
      ~volumes:[ "/boot/system"; "/boot/home/config" ]
      (Const (Some (Printf.sprintf "BEOS:APP_SIG==%S" Protocol.signature)))
  in
  let found = ref false in
  Reactive.create_effect (fun () ->
      match Reactive.get programs with
      | _ :: _ -> found := true
      | [] -> if !found then App.quit ())

let () =
  let home = Option.value (Sys.getenv_opt "HOME") ~default:"/boot/home" in
  let folder = Filename.concat home "config/non-packaged/data/Boffin/models" in
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let worker =
    Worker.start ~sw ~mono_clock:(Eio.Stdenv.mono_clock env) (engine ~folder)
  in
  App.main ~id:Protocol.signature
    ~about:
      {
        name = "Boffin server";
        version = Version.number;
        description =
          "Answers Sente's programs with a language model that runs on this \
           computer, offline.";
        maker = "Sente";
        since = 2026;
      } (fun () ->
      App.on_quit App.quit;
      quit_once_uninstalled ();
      Program.on_message (serve ~folder worker))
