module App = Guitype.App
module Headless = Guitype.Headless
module Session = Boffin_client.Session

(* Where Boffin is installed, the message starts its service, which answers. *)
let installed = Sys.file_exists "/boot/system/bin/boffin_server"

let no_service_is_an_error () =
  if installed then Alcotest.skip ();
  Eio_main.run @@ fun _env ->
  let answered = ref None in
  Headless.run
    (fun () ->
      let session =
        Session.create (Boffin_client.connect ()) ~instructions:"Be brief." ()
      in
      App.fork (fun () ->
          answered :=
            Some
              ( Result.map_error Boffin_client.error_to_string
                  (Session.respond session "Hello" ~on_text:ignore),
                Session.conversation session )))
    (fun (_ : Headless.t) -> ());
  match !answered with
  | Some (Error why, []) ->
      Alcotest.(check bool)
        "says why" true
        (String.starts_with ~prefix:"the Boffin Kit did not answer" why)
  | Some (Ok answer, _) -> Alcotest.failf "answered %S with no service" answer
  | Some (Error _, _ :: _) -> Alcotest.fail "the conversation changed"
  | None -> Alcotest.fail "never answered"

let () =
  Alcotest.run "client"
    [
      ( "session",
        [
          Alcotest.test_case "no service is an error" `Quick
            no_service_is_an_error;
        ] );
    ]
