(* The command brain: asks the Brain Kit's service, as any program does, and
   prints the answer as it is written. *)

module App = Guitype.App
module Program = Guitype.Program
module Protocol = Service.Protocol

let usage = "brain QUESTION: the Brain Kit's answer to the question, as written"

(* The command's own name for its one request. *)
let id = "question"

let ask question =
  let failure = ref None in
  let fail why =
    failure := Some why;
    App.quit ()
  in
  Eio_main.run (fun _env ->
      App.main ~id:"application/x-vnd.sente-brain-command"
        ~about:
          {
            name = "brain";
            version = "0.1.0";
            description = usage;
            maker = "Sente";
            since = 2026;
          } (fun () ->
          Program.on_message (fun sender ~what fields ->
              if String.equal (Program.signature sender) Protocol.signature then
                match Protocol.to_answer ~what fields with
                | Some (Text { text; _ }) ->
                    print_string text;
                    flush stdout
                | Some (Done _) ->
                    print_newline ();
                    App.quit ()
                | Some (Failed { why; _ }) -> fail why
                | None -> ());
          App.fork (fun () ->
              let what, fields =
                Protocol.of_request
                  (Ask { id; messages = [ { role = User; text = question } ] })
              in
              match Program.send Protocol.signature ~what fields with
              | Ok () -> ()
              | Error e -> fail (Program.delivery_to_string e))));
  !failure

let () =
  match Sys.argv with
  | [| _; question |] -> (
      match ask question with
      | None -> ()
      | Some why ->
          prerr_endline why;
          exit 1)
  | _ ->
      prerr_endline usage;
      exit 2
