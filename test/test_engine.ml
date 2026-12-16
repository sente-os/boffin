let model_file = Sys.getenv_opt "BOFFIN_TEST_MODEL"

let with_model f () =
  match model_file with
  | None -> Alcotest.skip ()
  | Some path -> (
      Eio_main.run @@ fun _env ->
      match Engine.load ~seed:1 path with
      | Error error -> Alcotest.fail (Engine.error_to_string error)
      | Ok model ->
          Fun.protect
            ~finally:(fun () -> Engine.unload model)
            (fun () -> f model))

let ask model question =
  let parts = ref [] in
  let answer =
    Engine.respond model
      [ { role = User; text = question } ]
      ~on_text:(fun text -> parts := text :: !parts)
  in
  (answer, List.rev !parts)

let answers model =
  match ask model "Say hello in one word." with
  | Ok (), [] -> Alcotest.fail "no text"
  | Ok (), parts ->
      List.iter
        (fun part ->
          Alcotest.(check bool)
            "whole characters" true
            (String.is_valid_utf_8 part))
        parts
  | Error error, _ -> Alcotest.fail (Engine.error_to_string error)

(* Stop ends an answer at once even while the model reads a conversation
   long enough to take it many seconds. *)
let stopped_while_reading () =
  match model_file with
  | None -> Alcotest.skip ()
  | Some path -> (
      Eio_main.run @@ fun env ->
      let clock = Eio.Stdenv.mono_clock env in
      match Engine.load ~seed:1 path with
      | Error error -> Alcotest.fail (Engine.error_to_string error)
      | Ok model ->
          Fun.protect
            ~finally:(fun () -> Engine.unload model)
            (fun () ->
              let long =
                String.concat " "
                  (List.init 150 (fun i ->
                       Printf.sprintf
                         "The quick brown fox jumps over the lazy dog %d." i))
              in
              let stopped_at = ref None in
              Eio.Fiber.both
                (fun () ->
                  Eio.Time.Mono.sleep_span clock Mtime.Span.(2 * s);
                  stopped_at := Some (Eio.Time.Mono.now clock);
                  Engine.stop model)
                (fun () ->
                  match
                    Engine.respond model
                      [ { role = User; text = long } ]
                      ~on_text:ignore
                  with
                  | Ok () -> ()
                  | Error error -> Alcotest.fail (Engine.error_to_string error));
              match !stopped_at with
              | None -> Alcotest.fail "answered before it was stopped"
              | Some at ->
                  let took = Mtime.span at (Eio.Time.Mono.now clock) in
                  Alcotest.(check bool)
                    (Format.asprintf "ended %a after Stop" Mtime.Span.pp took)
                    true
                    Mtime.Span.(compare took (1 * s) < 0)))

let unloaded model =
  Engine.unload model;
  match ask model "Hello?" with
  | Error (`Model Engine.Unloaded), [] -> ()
  | Error error, _ -> Alcotest.fail (Engine.error_to_string error)
  | Ok (), _ -> Alcotest.fail "answered after unload"

let unreadable () =
  Eio_main.run @@ fun _env ->
  match Engine.load "/nonexistent.gguf" with
  | Error (`Model (Engine.Unreadable | Engine.Unsupported)) -> ()
  | Error error -> Alcotest.fail (Engine.error_to_string error)
  | Ok model ->
      Engine.unload model;
      Alcotest.fail "loaded a missing file"

let () =
  Alcotest.run "engine"
    [
      ( "model",
        [
          Alcotest.test_case "a missing file" `Quick unreadable;
          Alcotest.test_case "answers" `Slow (with_model answers);
          Alcotest.test_case "unloaded" `Slow (with_model unloaded);
          Alcotest.test_case "stopped while reading" `Slow stopped_while_reading;
        ] );
    ]
