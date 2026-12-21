(* The command boffin: asks the Boffin Kit's service through its client, as
   any program does, and prints the answer as it is written. *)

module App = Guitype.App

let usage =
  "boffin QUESTION: the Boffin Kit's answer to the question, as written"

let ask question =
  let failure = ref None in
  Eio_main.run (fun _env ->
      App.main ~id:"application/x-vnd.sente-boffin-command"
        ~about:
          {
            name = "boffin";
            version = Version.number;
            description = usage;
            maker = "Sente";
            since = 2026;
          } (fun () ->
          let session =
            Boffin_client.Session.create (Boffin_client.connect ()) ()
          in
          App.fork (fun () ->
              (match
                 Boffin_client.Session.respond session question
                   ~on_text:(fun text ->
                     print_string text;
                     flush stdout)
               with
              | Ok (_ : string) -> print_newline ()
              | Error e -> failure := Some (Boffin_client.error_to_string e));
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
