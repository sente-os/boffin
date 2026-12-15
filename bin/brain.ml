(* The command brain: asks the Brain Kit's service through its client, as
   any program does, and prints the answer as it is written. *)

module App = Guitype.App

let usage = "brain QUESTION: the Brain Kit's answer to the question, as written"

let ask question =
  let failure = ref None in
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
          let session =
            Brain_client.Session.create (Brain_client.connect ()) ()
          in
          App.fork (fun () ->
              (match
                 Brain_client.Session.respond session question
                   ~on_text:(fun text ->
                     print_string text;
                     flush stdout)
               with
              | Ok (_ : string) -> print_newline ()
              | Error e -> failure := Some (Brain_client.error_to_string e));
              App.quit ())));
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
