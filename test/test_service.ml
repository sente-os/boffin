module Answer = Service.Answer
module Protocol = Boffin_client.Protocol
module Worker = Service.Worker

let conversation : Protocol.message list =
  [
    { role = System; text = "Be brief." };
    { role = User; text = "Hello" };
    { role = Assistant; text = "Hi." };
    { role = User; text = "Which day is it?" };
  ]

let request =
  Alcotest.testable
    (fun ppf (r : Protocol.request) ->
      match r with
      | Ask { id; messages } ->
          Format.fprintf ppf "Ask %s (%d)" id (List.length messages)
      | Stop id -> Format.fprintf ppf "Stop %s" id
      | Readiness id -> Format.fprintf ppf "Readiness %s" id)
    (fun a b ->
      match (a, b) with
      | Ask a, Ask b ->
          String.equal a.id b.id
          && List.equal
               (fun (x : Protocol.message) (y : Protocol.message) ->
                 x.role = y.role && String.equal x.text y.text)
               a.messages b.messages
      | Stop a, Stop b | Readiness a, Readiness b -> String.equal a b
      | (Ask _ | Stop _ | Readiness _), _ -> false)

let answer =
  Alcotest.testable
    (fun ppf (a : Protocol.answer) ->
      match a with
      | Text { id; text } -> Format.fprintf ppf "Text %s %S" id text
      | Done id -> Format.fprintf ppf "Done %s" id
      | Failed { id; why } -> Format.fprintf ppf "Failed %s %S" id why
      | Ready { id; ready } -> Format.fprintf ppf "Ready %s %b" id ready)
    (fun a b ->
      match (a, b) with
      | Text a, Text b -> String.equal a.id b.id && String.equal a.text b.text
      | Done a, Done b -> String.equal a b
      | Failed a, Failed b -> String.equal a.id b.id && String.equal a.why b.why
      | Ready a, Ready b -> String.equal a.id b.id && Bool.equal a.ready b.ready
      | (Text _ | Done _ | Failed _ | Ready _), _ -> false)

let requests_travel () =
  List.iter
    (fun r ->
      let what, fields = Protocol.of_request r in
      Alcotest.(check (option request))
        "read back" (Some r)
        (Protocol.to_request ~what fields))
    [ Ask { id = "1"; messages = conversation }; Stop "1"; Readiness "2" ]

let answers_travel () =
  List.iter
    (fun a ->
      let what, fields = Protocol.of_answer a in
      Alcotest.(check (option answer))
        "read back" (Some a)
        (Protocol.to_answer ~what fields))
    [
      Text { id = "1"; text = "Tuesday" };
      Done "1";
      Failed { id = "1"; why = "No model is installed." };
      Ready { id = "2"; ready = true };
      Ready { id = "2"; ready = false };
    ]

let a_conversation_travels () =
  let what, fields = Protocol.of_conversation conversation in
  Alcotest.(check (option request))
    "read back"
    (Some (Ask { id = ""; messages = conversation }))
    (Option.map
       (fun messages -> Protocol.Ask { id = ""; messages })
       (Protocol.to_conversation ~what fields));
  Alcotest.(check (option request))
    "not a request" None
    (Protocol.to_request ~what fields)

let what_is_no_request () =
  let check name what fields =
    Alcotest.(check (option request))
      name None
      (Protocol.to_request ~what fields)
  in
  check "another code" "BKzz" [ ("id", String "1") ];
  check "no id" "BKst" [];
  check "nothing asked" "BKas" [ ("id", String "1") ];
  check "an answer" "BKdn" [ ("id", String "1") ]

let added parts =
  let t = Answer.create () in
  List.map (Answer.add t) parts

let an_answer_is_sent_as_written () =
  Alcotest.(check (list string))
    "each part" [ "Tues"; "day" ]
    (added [ "Tues"; "day" ])

let thinking_is_not_sent () =
  Alcotest.(check (list string))
    "the answer alone"
    [ ""; ""; ""; "It is"; " Tuesday." ]
    (added
       [ "<th"; "ink>\nMaybe"; " Tuesday?</think>\n\n"; "It is"; " Tuesday." ])

(* A model that answers with the conversation's last words, a word at a
   time, and says what is done to it. *)
let engine log ?(fails = false) () : unit Worker.engine =
  {
    load =
      (fun () ->
        log := "load" :: !log;
        if fails then Error "No model is installed." else Ok ());
    respond =
      (fun () messages ~on_text ->
        let last = List.nth_opt (List.rev messages) 0 in
        let words =
          match last with
          | Some { text; _ } -> String.split_on_char ' ' text
          | None -> []
        in
        List.iter
          (fun word ->
            Eio.Fiber.yield ();
            on_text word)
          words;
        Ok ());
    stop = (fun () -> log := "stop" :: !log);
    unload = (fun () -> log := "unload" :: !log);
  }

let asked text : Engine.message list = [ { role = User; text } ]

let ask worker log key text =
  Worker.ask worker ~key (asked text)
    ~on_text:(fun word -> log := (key ^ ":" ^ word) :: !log)
    ~on_end:(function
      | Ok () -> log := (key ^ " done") :: !log
      | Error why -> log := (key ^ " failed: " ^ why) :: !log)

let mock f =
  Eio_mock.Backend.run_full @@ fun env ->
  Eio.Switch.run @@ fun sw -> f ~sw ~mono_clock:env#mono_clock

let requests_take_turns () =
  mock @@ fun ~sw ~mono_clock ->
  let log = ref [] in
  let worker = Worker.start ~sw ~mono_clock (engine log ()) in
  ask worker log "a" "one two";
  ask worker log "b" "three four";
  Eio.Time.Mono.sleep_span mono_clock Mtime.Span.(1 * s);
  Alcotest.(check (list string))
    "one model, one answer after the other"
    [ "load"; "a:one"; "a:two"; "a done"; "b:three"; "b:four"; "b done" ]
    (List.rev !log)

let an_idle_model_is_unloaded () =
  mock @@ fun ~sw ~mono_clock ->
  let log = ref [] in
  let worker = Worker.start ~sw ~mono_clock (engine log ()) in
  ask worker log "a" "one";
  Eio.Time.Mono.sleep_span mono_clock Mtime.Span.(4 * min);
  Alcotest.(check (list string))
    "kept a while"
    [ "load"; "a:one"; "a done" ]
    (List.rev !log);
  Eio.Time.Mono.sleep_span mono_clock Mtime.Span.(2 * min);
  Alcotest.(check (list string))
    "unloaded after five minutes"
    [ "load"; "a:one"; "a done"; "unload" ]
    (List.rev !log);
  ask worker log "b" "two";
  Eio.Time.Mono.sleep_span mono_clock Mtime.Span.(1 * s);
  Alcotest.(check (list string))
    "loaded again when asked"
    [ "load"; "a:one"; "a done"; "unload"; "load"; "b:two"; "b done" ]
    (List.rev !log)

let a_request_is_stopped () =
  mock @@ fun ~sw ~mono_clock ->
  let log = ref [] in
  let worker = Worker.start ~sw ~mono_clock (engine log ()) in
  Worker.ask worker ~key:"a" (asked "one two three")
    ~on_text:(fun word ->
      log := ("a:" ^ word) :: !log;
      Worker.stop worker ~key:"a")
    ~on_end:(fun _ -> log := "a done" :: !log);
  ask worker log "b" "four";
  ask worker log "c" "five";
  Worker.stop worker ~key:"b";
  Worker.stop worker ~key:"none";
  Eio.Time.Mono.sleep_span mono_clock Mtime.Span.(1 * s);
  Alcotest.(check (list string))
    "the answer cut short, the model stopped, the waiting one never begun"
    [ "load"; "a:one"; "stop"; "a done"; "b done"; "c:five"; "c done" ]
    (List.rev !log)

let a_failed_load_fails_the_request () =
  mock @@ fun ~sw ~mono_clock ->
  let log = ref [] in
  let worker = Worker.start ~sw ~mono_clock (engine log ~fails:true ()) in
  ask worker log "a" "one";
  ask worker log "b" "two";
  Eio.Time.Mono.sleep_span mono_clock Mtime.Span.(1 * s);
  Alcotest.(check (list string))
    "each tries again"
    [
      "load";
      "a failed: No model is installed.";
      "load";
      "b failed: No model is installed.";
    ]
    (List.rev !log)

let () =
  Alcotest.run "service"
    [
      ( "protocol",
        [
          Alcotest.test_case "requests travel" `Quick requests_travel;
          Alcotest.test_case "answers travel" `Quick answers_travel;
          Alcotest.test_case "what is no request" `Quick what_is_no_request;
          Alcotest.test_case "a conversation travels" `Quick
            a_conversation_travels;
        ] );
      ( "answer",
        [
          Alcotest.test_case "an answer is sent as written" `Quick
            an_answer_is_sent_as_written;
          Alcotest.test_case "thinking is not sent" `Quick thinking_is_not_sent;
        ] );
      ( "worker",
        [
          Alcotest.test_case "requests take turns" `Quick requests_take_turns;
          Alcotest.test_case "an idle model is unloaded" `Quick
            an_idle_model_is_unloaded;
          Alcotest.test_case "a request is stopped" `Quick a_request_is_stopped;
          Alcotest.test_case "a failed load fails the request" `Quick
            a_failed_load_fails_the_request;
        ] );
    ]
