(* Boffin with a model that says what it is told to and downloads that never
   leave the computer, used as a person would. *)

module Headless = Guitype.Headless
module Main_window = Boffin_screens.Main_window
module Protocol = Boffin_client.Protocol

(* What the model is to do next, as it writes an answer. *)
type step = Writes of string | Ends of (unit, Engine.error) result

(* What is to happen next to a download. *)
type arrival = Bytes of int | Comes of string | Fails of string

type world = {
  root : string;
  clock : Eio_mock.Clock.Mono.t;
  kept : (string, Chats.t) Hashtbl.t;  (** The chats on the disk. *)
  disk_fails : string option ref;  (** Why chats can be neither kept nor not. *)
  load : (unit -> (unit, Engine.error) result) ref;
  loaded : (string * Models.tuning) list ref;  (** Newest first. *)
  unloaded : string list ref;
  steps : step Eio.Stream.t;
  asked : Engine.message list ref;  (** The last conversation asked. *)
  stops : int ref;
  arrivals : arrival Eio.Stream.t;
  ended : unit Eio.Stream.t;  (** Each download over, kept or not. *)
  opened : string list ref;
  open_fails : string option ref;
  copied : string list ref;
}

type boffin = { screen : Headless.t; world : world }

let at text =
  match Ptime.of_rfc3339 text with
  | Ok (t, _, _) -> t
  | Error _ -> Alcotest.failf "%s is no time" text

let now = at "2026-12-19T12:00:00Z"

(* A second later each time it is read: a chat is named by when it began. *)
let clock () =
  let read = ref 0 in
  fun () ->
    incr read;
    Option.value ~default:now (Ptime.add_span now (Ptime.Span.of_int_s !read))

let qwen = "Qwen3-0.6B-Q4_K_M.gguf"
let gemma = "gemma-3-1b-it-Q4_K_M.gguf"

let rec remove path =
  if Sys.is_directory path then (
    Array.iter
      (fun name -> remove (Filename.concat path name))
      (Sys.readdir path);
    Sys.rmdir path)
  else Sys.remove path

let write path text =
  Out_channel.with_open_bin path (fun file ->
      Out_channel.output_string file text)

(* Apart, as the system has them. *)
let models world = Filename.concat world.root "data"
let settings world = Filename.concat world.root "settings"

let in_world ?(installed = [ qwen ]) ?(chats = []) f =
  Eio_main.run @@ fun env ->
  let root = Filename.temp_dir "boffin" "screens" in
  Fun.protect ~finally:(fun () -> remove root) @@ fun () ->
  let world =
    {
      root;
      clock = Eio_mock.Clock.Mono.make ();
      kept =
        Hashtbl.of_seq
          (List.to_seq (List.map (fun (c : Chats.t) -> (c.id, c)) chats));
      disk_fails = ref None;
      load = ref (fun () -> Ok ());
      loaded = ref [];
      unloaded = ref [];
      steps = Eio.Stream.create 16;
      asked = ref [];
      stops = ref 0;
      arrivals = Eio.Stream.create 16;
      ended = Eio.Stream.create 16;
      opened = ref [];
      open_fails = ref None;
      copied = ref [];
    }
  in
  Sys.mkdir (models world) 0o755;
  Sys.mkdir (settings world) 0o755;
  List.iter
    (fun file -> write (Filename.concat (models world) file) "model")
    installed;
  (* A test waiting for what never comes fails rather than hangs. *)
  let patience = Eio.Time.Timeout.v env#mono_clock Mtime.Span.(5 * s) in
  Eio.Time.Timeout.run_exn patience (fun () -> f world)

let engine world : string Main_window.engine =
  {
    load =
      (fun tuning path ->
        let file = Filename.basename path in
        world.loaded := (file, tuning) :: !(world.loaded);
        Result.map (fun () -> file) (!(world.load) ()));
    respond =
      (fun _model messages ~on_text ->
        world.asked := messages;
        let rec go () =
          match Eio.Stream.take world.steps with
          | Writes text ->
              on_text text;
              go ()
          | Ends result -> result
        in
        go ());
    stop = (fun _model -> incr world.stops);
    unload = (fun model -> world.unloaded := model :: !(world.unloaded));
  }

let in_memory world : Main_window.chats =
  let unless_it_fails f =
    match !(world.disk_fails) with
    | Some why -> Error (`Storage why)
    | None -> Ok (f ())
  in
  {
    read_all = (fun () -> List.of_seq (Hashtbl.to_seq_values world.kept));
    write =
      (fun chat ->
        unless_it_fails (fun () -> Hashtbl.replace world.kept chat.id chat));
    remove =
      (fun chat ->
        unless_it_fails (fun () -> Hashtbl.remove world.kept chat.id));
  }

let rec download world ?timeout ?(on_progress = ignore) ~url path =
  match Eio.Stream.take world.arrivals with
  | Bytes n ->
      on_progress n;
      download world ?timeout ~on_progress ~url path
  | Comes text ->
      write path text;
      Ok Guitype_web.Fetched
  | Fails why -> Error (`Download why)

let outside world : Main_window.outside =
  {
    (* Each model is five bytes long, "model": only its size as said is the
       catalogue's. *)
    install =
      (fun ~folder ~on_progress m ->
        let result =
          Models.install ~download:(download world) ~folder ~on_progress
            {
              m with
              bytes = 5;
              sha256 =
                "9372c470eeadd5ecd9c3c74c2b3cb633f8e2f2fad799250a0f70d652b6b825e4";
            }
        in
        Eio.Stream.add world.ended ();
        result);
    open_url =
      (fun url ->
        world.opened := url :: !(world.opened);
        match !(world.open_fails) with
        | Some why -> Error (`Launch why)
        | None -> Ok ());
    copy = (fun text -> world.copied := text :: !(world.copied));
  }

(* As a run before this one kept them. *)
let instruct text =
  let _, set = Guitype.Setting.text "Instructions" ~default:"" in
  match set text with
  | Ok () -> ()
  | Error e -> Alcotest.fail (Guitype.Setting.error_to_string e)

exception Over

(* The window's fibers are on a switch that ends when the program does: a
   download still waited for ends with the test. *)
let open_ ?chats ?instructions world f =
  let chats = Option.value chats ~default:(in_memory world) in
  match
    Eio.Switch.run (fun sw ->
        Headless.run
          (fun () ->
            Option.iter instruct instructions;
            Main_window.make ~mono_clock:world.clock ~engine:(engine world)
              ~chats ~outside:(outside world) ~folder:(models world)
              ~icon:"/boot/Boffin" ~now:(clock ()) ~tz_offset_s:0 ())
          (fun screen -> f { screen; world });
        Eio.Switch.fail sw Over)
  with
  | () -> ()
  | exception Over -> ()

let test ?installed ?chats ?instructions name f =
  Alcotest.test_case name `Quick (fun () ->
      in_world ?installed ?chats (fun world -> open_ ?instructions world f))

let contains text part =
  let long = String.length part in
  let rec at i =
    i + long <= String.length text
    && (String.equal (String.sub text i long) part || at (i + 1))
  in
  at 0

let shows t text =
  let all = Headless.screen t.screen in
  if not (contains all text) then Alcotest.failf "%S is not in:\n%s" text all

let hides t text =
  let all = Headless.screen t.screen in
  if contains all text then Alcotest.failf "%S is in:\n%s" text all

let press t = Headless.press t.screen
let texts = Alcotest.(check (list string))

(* The model says it, or a download gets on, and the window follows. *)
let model t step =
  Eio.Stream.add t.world.steps step;
  Headless.settle t.screen

let web t arrival =
  Eio.Stream.add t.world.arrivals arrival;
  (* A file's SHA-256 is worked out on another thread, in its own time. *)
  (match arrival with
  | Comes _ | Fails _ -> Eio.Stream.take t.world.ended
  | Bytes _ -> ());
  Headless.settle t.screen

let pass t seconds =
  let now = Eio.Time.Mono.now t.world.clock in
  match Mtime.add_span now Mtime.Span.(seconds * s) with
  | Some later ->
      Eio_mock.Clock.Mono.set_time t.world.clock later;
      Headless.settle t.screen
  | None -> Alcotest.fail "no such time"

let ask t question =
  Headless.write t.screen question;
  Headless.submit t.screen

(* Asks, and is answered at once. *)
let answered t question answer =
  ask t question;
  model t (Writes answer);
  model t (Ends (Ok ()))

let turn (turn : Chats.turn) =
  (match turn.speaker with Person -> "person: " | Model -> "model: ")
  ^ turn.text

(* The turns of each chat kept. *)
let kept t what expected =
  Alcotest.(check (list (pair string (list string))))
    what expected
    (Hashtbl.fold
       (fun _id (c : Chats.t) all -> (c.title, List.map turn c.turns) :: all)
       t.world.kept []
    |> List.sort (fun (a, _) (b, _) -> String.compare a b))

(* What the model was asked last, but for what it is told first. *)
let asked t what expected =
  texts what expected
    (List.filter_map
       (fun (m : Engine.message) ->
         match m.role with
         | System -> None
         | User -> Some ("user: " ^ m.text)
         | Assistant -> Some ("assistant: " ^ m.text))
       !(t.world.asked))

let told_first t =
  match !(t.world.asked) with
  | { role = System; text } :: _ -> text
  | ({ role = User | Assistant; _ } :: _ | []) as all ->
      Alcotest.failf "told nothing before %d messages" (List.length all)

let installed t what expected =
  texts what expected (Models.installed (models t.world))

let chat ?(model = qwen) ~started turns =
  let question =
    match turns with (t : Chats.turn) :: _ -> t.text | [] -> ""
  in
  { (Chats.create ~started:(at started) ~model ~question) with turns }

let person text = { Chats.speaker = Person; text }
let from_model text = { Chats.speaker = Model; text }

let haiku_chat =
  chat ~model:gemma ~started:"2026-12-19T09:00:00Z"
    [ person "What is Haiku?"; from_model "An operating system." ]

let tea_chat =
  chat ~started:"2026-12-18T09:00:00Z"
    [ person "How long does tea take?"; from_model "Four minutes." ]

(* Asking. *)

let begins =
  test "a question is answered as it is written, and kept" (fun t ->
      shows t "Ask anything";
      let held = Eio.Promise.create () in
      (t.world.load := fun () -> Ok (Eio.Promise.await (fst held)));
      ask t "  What is Haiku?  ";
      shows t {|paragraph "What is Haiku?"|};
      shows t "Loading Qwen3 0.6B.";
      shows t "text area [";
      Eio.Promise.resolve (snd held) ();
      Headless.settle t.screen;
      shows t "Reading the question, 0 s.";
      pass t 3;
      shows t "Reading the question, 3 s.";
      model t (Writes "An operating");
      shows t "An operating";
      hides t "Reading the question";
      model t (Writes " system.");
      shows t "An operating system.";
      model t (Ends (Ok ()));
      asked t "asked" [ "user: What is Haiku?" ];
      kept t "kept"
        [
          ( "What is Haiku?",
            [ "person: What is Haiku?"; "model: An operating system." ] );
        ];
      shows t "[Today]";
      shows t "> What is Haiku?")

let goes_on =
  test "the next question carries the conversation on" (fun t ->
      answered t "One?" "<think>Hm, one.</think>First.";
      answered t "Two?" "Second.";
      asked t "asked without the thinking"
        [ "user: One?"; "assistant: First."; "user: Two?" ];
      Alcotest.(check int) "loaded once" 1 (List.length !(t.world.loaded));
      kept t "one chat, thinking and all"
        [
          ( "One?",
            [
              "person: One?";
              "model: <think>Hm, one.</think>First.";
              "person: Two?";
              "model: Second.";
            ] );
        ])

let thinks =
  test "its thinking is counted, and shown when asked for" (fun t ->
      ask t "Why?";
      model t (Writes "<think>Let me");
      pass t 65;
      shows t "Thinking for 1 min 5 s, 2 words";
      hides t {|paragraph "Let me"|};
      model t (Writes " see</think>Because.");
      shows t "Thought for 1 min 5 s, 3 words";
      model t (Ends (Ok ()));
      hides t {|paragraph "Let me see"|};
      press t "Thought for 1 min 5 s, 3 words";
      shows t {|paragraph "Let me see"|};
      press t "Thought for 1 min 5 s, 3 words";
      hides t {|paragraph "Let me see"|})

let waits_its_turn =
  test "nothing else is begun while an answer is written" ~chats:[ haiku_chat ]
    (fun t ->
      Headless.submit t.screen;
      ask t "   ";
      Alcotest.(check int) "nothing asked" 0 (List.length !(t.world.loaded));
      ask t "One?";
      model t (Writes "Fir");
      ask t "Two?";
      shows t {|text area "Two?"|};
      shows t {|item "New chat" disabled|};
      shows t {|item "Delete chat…" disabled|};
      Headless.select t.screen "What is Haiku?";
      hides t "An operating system.";
      model t (Writes "st.");
      model t (Ends (Ok ()));
      asked t "only the first" [ "user: One?" ];
      shows t {|text area "Two?"|};
      Headless.submit t.screen;
      asked t "then the second"
        [ "user: One?"; "assistant: First."; "user: Two?" ])

let stops =
  test "an answer stopped is kept as far as it went" (fun t ->
      ask t "Count";
      model t (Writes "One, two");
      Headless.shortcut t.screen "Escape";
      Alcotest.(check int) "the model is stopped" 1 !(t.world.stops);
      kept t "kept" [ ("Count", [ "person: Count"; "model: One, two" ]) ];
      ask t "Go on";
      asked t "what was written goes back"
        [ "user: Count"; "assistant: One, two"; "user: Go on" ];
      model t (Writes "<think>Three");
      Headless.shortcut t.screen "Escape";
      shows t "Stopped while thinking, 1 word")

let fails_midway =
  test "an answer that fails says why, and what came of it stays" (fun t ->
      ask t "Count";
      model t (Writes "One, two");
      model t (Ends (Error (`Model Context_full)));
      shows t {|label "The conversation is longer than the model can hold."|};
      shows t "One, two";
      kept t "kept" [ ("Count", [ "person: Count"; "model: One, two" ]) ];
      answered t "Again" "One.";
      hides t "longer than the model can hold")

let no_loading =
  test "a model that does not load says so, and is tried again" (fun t ->
      (t.world.load := fun () -> Error (`Model Unreadable));
      ask t "Hello?";
      shows t {|label "The model could not be loaded."|};
      kept t "the question is kept" [ ("Hello?", [ "person: Hello?" ]) ];
      (t.world.load := fun () -> Ok ());
      answered t "Hello again?" "Hello.";
      hides t "could not be loaded";
      shows t "Hello.")

(* The chats kept. *)

let opens_chats =
  test "a chat kept is opened, with its model, and carried on"
    ~installed:[ qwen; gemma ] ~chats:[ haiku_chat; tea_chat ] (fun t ->
      shows t "[Today]\n";
      shows t "[Yesterday]\n";
      shows t "Ask anything";
      Headless.select t.screen "What is Haiku?";
      shows t "An operating system.";
      shows t {|canvas "Gemma 3 1B"|};
      Headless.select t.screen "How long does tea take?";
      hides t "An operating system.";
      shows t "Four minutes.";
      answered t "And coffee?" "Three.";
      asked t "asked"
        [
          "user: How long does tea take?";
          "assistant: Four minutes.";
          "user: And coffee?";
        ];
      texts "its model" [ qwen ] (List.map fst !(t.world.loaded));
      kept t "kept in its place"
        [
          ( "How long does tea take?",
            [
              "person: How long does tea take?";
              "model: Four minutes.";
              "person: And coffee?";
              "model: Three.";
            ] );
          ( "What is Haiku?",
            [ "person: What is Haiku?"; "model: An operating system." ] );
        ])

let model_gone =
  test "a chat whose model is gone is carried on by another"
    ~chats:[ haiku_chat ] (fun t ->
      Headless.select t.screen "What is Haiku?";
      shows t {|canvas "Qwen3 0.6B"|};
      answered t "Who made it?" "Many.";
      texts "loaded" [ qwen ] (List.map fst !(t.world.loaded));
      asked t "asked"
        [
          "user: What is Haiku?";
          "assistant: An operating system.";
          "user: Who made it?";
        ])

let begins_anew =
  test "a new chat leaves the last one as it was" ~chats:[ tea_chat ] (fun t ->
      shows t {|item "New chat" disabled|};
      Headless.select t.screen "How long does tea take?";
      press t "New chat";
      shows t "Ask anything";
      hides t "Four minutes.";
      answered t "Hello?" "Hello.";
      asked t "asked alone" [ "user: Hello?" ];
      kept t "two chats"
        [
          ("Hello?", [ "person: Hello?"; "model: Hello." ]);
          ( "How long does tea take?",
            [ "person: How long does tea take?"; "model: Four minutes." ] );
        ])

let tea_kept =
  ( "How long does tea take?",
    [ "person: How long does tea take?"; "model: Four minutes." ] )

let deletes =
  test "a chat goes only once its deletion is confirmed"
    ~chats:[ haiku_chat; tea_chat ] (fun t ->
      Headless.select t.screen "What is Haiku?";
      press t "Delete chat…";
      shows t {|alert "Delete “What is Haiku?”?" of "Boffin"|};
      press t "Cancel";
      shows t "An operating system.";
      Alcotest.(check int) "both kept" 2 (Hashtbl.length t.world.kept);
      Headless.menu_on t.screen "What is Haiku?";
      press t "Delete…";
      press t "Delete";
      hides t "What is Haiku?";
      shows t "Ask anything";
      kept t "the other is kept" [ tea_kept ])

let not_deleted =
  test "a chat that cannot be deleted says why, and stays" ~chats:[ tea_chat ]
    (fun t ->
      Headless.select t.screen "How long does tea take?";
      t.world.disk_fails := Some "Read-only file system";
      press t "Delete chat…";
      press t "Delete";
      shows t {|label "Read-only file system"|};
      shows t "Four minutes.";
      shows t "> How long does tea take?")

let deleted_as_written =
  test "a chat deleted as it is answered does not come back"
    ~chats:[ haiku_chat; tea_chat ] (fun t ->
      Headless.select t.screen "What is Haiku?";
      ask t "Who made it?";
      model t (Writes "Many");
      Headless.menu_on t.screen "What is Haiku?";
      press t "Delete…";
      press t "Delete";
      Alcotest.(check int) "the model is stopped" 1 !(t.world.stops);
      shows t "Ask anything";
      hides t "What is Haiku?";
      kept t "only the other is kept" [ tea_kept ];
      answered t "Hello?" "Hello.";
      asked t "asked alone" [ "user: Hello?" ])

let from_elsewhere =
  test "a conversation begun elsewhere is kept and carried on" (fun t ->
      let what, fields =
        Protocol.of_conversation
          [
            { role = System; text = "Be brief." };
            { role = User; text = "Is it late?" };
            { role = Assistant; text = "It is noon." };
          ]
      in
      let sent () =
        Headless.receive t.screen ~from:"application/x-vnd.sente-spotty"
          ~name:what fields
      in
      t.world.disk_fails := Some "No space left on device";
      sent ();
      shows t "It is noon.";
      shows t {|label "The chat was not kept: No space left on device"|};
      t.world.disk_fails := None;
      sent ();
      hides t "was not kept";
      kept t "kept"
        [ ("Is it late?", [ "person: Is it late?"; "model: It is noon." ]) ];
      answered t "And now?" "Still noon.";
      asked t "asked"
        [ "user: Is it late?"; "assistant: It is noon."; "user: And now?" ])

(* As a message's own file, which only Haiku writes. *)
let from_disk =
  Alcotest.test_case "chats are there when Boffin is opened again" `Quick
    (fun () ->
      in_world @@ fun world ->
      let folder =
        Filename.concat (Filename.concat (settings world) "Boffin") "Chats"
      in
      let chats : Main_window.chats =
        {
          read_all = (fun () -> Chats.read_all folder);
          write = Chats.write folder;
          remove = Chats.remove folder;
        }
      in
      match Chats.write folder tea_chat with
      | Error (`Storage "only on Haiku") -> Alcotest.skip ()
      | Error (`Storage why) -> Alcotest.fail why
      | Ok () ->
          open_ ~chats world (fun t -> answered t "What is Haiku?" "A system.");
          open_ ~chats world (fun t ->
              shows t "[Yesterday]";
              Headless.select t.screen "What is Haiku?";
              shows t "A system.";
              press t "Delete chat…";
              press t "Delete");
          open_ ~chats world (fun t ->
              hides t "What is Haiku?";
              shows t "How long does tea take?"))

(* An answer's text. *)

let answer_alone text =
  {
    (chat ~started:"2026-12-19T09:00:00Z" [ from_model text ]) with
    title = "Where?";
  }

(* Presses and lets go where the answer's first word is. *)
let press_first_word t =
  Headless.point_at t.screen Pressed ~x:2. ~y:8.;
  Headless.point_at t.screen Released ~x:2. ~y:8.

let follows_links =
  test "a link in an answer opens, or why it does not is said"
    ~chats:[ answer_alone "[Haiku](https://www.haiku-os.org) is an OS" ]
    (fun t ->
      Headless.select t.screen "Where?";
      press_first_word t;
      texts "opened" [ "https://www.haiku-os.org" ] !(t.world.opened);
      hides t "alert";
      t.world.open_fails := Some "no browser";
      press_first_word t;
      shows t "no browser";
      press t "OK";
      hides t "alert")

let opens_no_file =
  test "a link in an answer opens nothing but the web"
    ~chats:[ answer_alone "[here](file:///boot/system)" ]
    (fun t ->
      Headless.select t.screen "Where?";
      press_first_word t;
      texts "opened" [] !(t.world.opened))

let copies =
  test "words selected in an answer are copied"
    ~chats:[ answer_alone "[Haiku](https://www.haiku-os.org) is an OS" ]
    (fun t ->
      Headless.select t.screen "Where?";
      Headless.point_at t.screen Pressed ~x:2. ~y:8.;
      (* Ten pixels to an em, as the screen of a test has it. *)
      let x = Guitype.Drawing.text_width ~size:10. "Haiku is an" -. 2. in
      Headless.point_at t.screen Dragged ~x ~y:8.;
      Headless.point_at t.screen Released ~x ~y:8.;
      texts "its link is not followed" [] !(t.world.opened);
      press t "Copy";
      texts "copied" [ "Haiku is an" ] !(t.world.copied))

(* Models. *)

(* What its card says of the model, by which to press the card: its name is
   the chat's too. *)
let about file =
  match Models.of_file file with
  | Some m -> m.about
  | None -> Alcotest.failf "%s is not offered" file

let needs_a_model =
  test "with no model, a question waits for one" ~installed:[] (fun t ->
      shows t {|heading "Install a model"|};
      ask t "What is Haiku?";
      shows t "Install a model first: choose one in the model picker, below.";
      shows t {|text area "What is Haiku?"|};
      kept t "nothing kept" [];
      press t "Install a model";
      press t "Qwen3 0.6B, 400 MB";
      web t (Bytes 200_000_000);
      shows t "Installing Qwen3 0.6B, 200 MB of 400 MB";
      Headless.submit t.screen;
      Alcotest.(check int) "none loaded" 0 (List.length !(t.world.loaded));
      web t (Comes "model");
      installed t "installed" [ qwen ];
      shows t {|canvas "Qwen3 0.6B"|};
      Headless.submit t.screen;
      model t (Writes "A system.");
      shows t "A system.")

let cut_short =
  test "a download cut short says why, and can be begun again" ~installed:[]
    (fun t ->
      press t "Settings…";
      shows t {|window "Boffin settings"|};
      press t "Download Qwen3 0.6B";
      web t (Bytes 100_000_000);
      shows t {|label "100 MB of 400 MB"|};
      web t (Fails "No space left on device");
      shows t "Qwen3 0.6B was not downloaded: ";
      shows t "No space left on device";
      hides t "100 MB of 400 MB";
      installed t "nothing installed" [];
      shows t {|heading "Install a model"|};
      press t "Download Qwen3 0.6B";
      web t (Comes "modem");
      shows t "the file fetched is not the model; it was not kept";
      installed t "still nothing" [];
      texts "nothing left behind" []
        (Array.to_list (Sys.readdir (models t.world)));
      press t "Download Qwen3 0.6B";
      web t (Comes "model");
      installed t "installed" [ qwen ];
      shows t "On this computer";
      shows t "In use")

let switches =
  test "another model answers once it is chosen" ~installed:[ qwen; gemma ]
    (fun t ->
      answered t "One?" "First.";
      press t "Qwen3 0.6B";
      press t "Gemma 3 1B";
      answered t "Two?" "Second.";
      texts "loaded, the newest first" [ gemma; qwen ]
        (List.map fst !(t.world.loaded));
      texts "the first unloaded" [ qwen ] !(t.world.unloaded);
      Headless.select t.screen "Qwen3 0.6B";
      ask t "Three?";
      model t (Writes "Th");
      press t "Settings…";
      press t (about gemma);
      press t "Use in chats";
      model t (Writes "ird.");
      model t (Ends (Ok ()));
      shows t "Third.";
      texts "and back" [ qwen; gemma; qwen ] (List.map fst !(t.world.loaded));
      press t "Use in chats";
      shows t {|button "Use in chats" disabled|};
      ask t "Four?";
      texts "chosen in its settings"
        [ gemma; qwen; gemma; qwen ]
        (List.map fst !(t.world.loaded)))

let removes =
  test "a model removed is gone from the disk, and the next is used"
    ~installed:[ qwen; gemma ] (fun t ->
      answered t "One?" "First.";
      press t "Settings…";
      press t "Remove Qwen3 0.6B";
      shows t
        "Remove “Qwen3 0.6B” from this computer? It can be downloaded again.";
      shows t {|of "Boffin settings"|};
      press t "Cancel";
      installed t "still there" [ qwen; gemma ];
      press t (about qwen);
      press t "Remove…";
      press t "Remove";
      installed t "gone" [ gemma ];
      shows t "Boffin runs a model on this computer, offline.";
      shows t "First.";
      answered t "Two?" "Second.";
      texts "the other answers" [ gemma; qwen ] (List.map fst !(t.world.loaded));
      press t "Remove Gemma 3 1B";
      press t "Remove";
      installed t "none" [];
      ask t "Three?";
      shows t "Install a model first")

let removed_as_it_writes =
  test "a model removed as it writes ends its answer" ~installed:[ qwen; gemma ]
    (fun t ->
      ask t "Count";
      model t (Writes "One,");
      press t "Settings…";
      press t "Remove Qwen3 0.6B";
      press t "Remove";
      installed t "gone" [ gemma ];
      texts "not taken from under it" [] !(t.world.unloaded);
      model t (Writes " two");
      model t (Ends (Ok ()));
      kept t "whole" [ ("Count", [ "person: Count"; "model: One, two" ]) ];
      ask t "Go on";
      texts "the other goes on" [ gemma; qwen ] (List.map fst !(t.world.loaded)))

let not_removed =
  test "a model that cannot be removed says why" ~installed:[ qwen ] (fun t ->
      press t "Settings…";
      press t "Remove Qwen3 0.6B";
      (* A folder by that name cannot be removed as a file is. *)
      let path = Filename.concat (models t.world) qwen in
      Sys.remove path;
      Sys.mkdir path 0o755;
      press t "Remove";
      shows t (path ^ ": ");
      installed t "still there" [ qwen ])

(* Settings. *)

let instructs =
  test "the model is told the person's instructions, and the day"
    ~instructions:"Answer in verse." (fun t ->
      let told what instructions =
        Alcotest.(check string)
          what
          (instructions ^ "\n\nToday is " ^ Guitype.Locale.date now ^ ".")
          (told_first t)
      in
      answered t "One?" "First.";
      told "the person's" "Answer in verse.";
      press t "Settings…";
      Headless.select t.screen "Instructions";
      shows t {|text area "Answer in verse."|};
      shows t {|button "Revert" disabled|};
      press t "Defaults";
      hides t "Answer in verse.";
      answered t "Two?" "Second.";
      Alcotest.(check bool)
        "Boffin's own" true
        (String.starts_with ~prefix:"You are Boffin" (told_first t));
      press t "Revert";
      answered t "Three?" "Third.";
      told "the person's again" "Answer in verse.")

let tunes =
  test "a model tuned is loaded again as it is tuned" (fun t ->
      answered t "One?" "First.";
      press t "Settings…";
      press t (about qwen);
      Headless.slide t.screen 1.;
      shows t {|label "1.50"|};
      Headless.select t.screen "8,192 tokens";
      press t "Think before answering: better answers, given later";
      answered t "Two?" "Second.";
      Alcotest.(check bool)
        "as tuned" true
        (match !(t.world.loaded) with
        | (_, { temperature; context; thinking }) :: _ ->
            Float.equal temperature 1.5 && context = 8192 && not thinking
        | [] -> false);
      texts "once unloaded" [ qwen ] !(t.world.unloaded);
      Alcotest.(check bool)
        "told not to think" true
        (String.ends_with ~suffix:"/no_think" (told_first t));
      press t "Revert";
      answered t "Three?" "Third.";
      Alcotest.(check bool)
        "as it was" true
        (match !(t.world.loaded) with
        | (_, tuning) :: _ -> tuning = Models.default_tuning
        | [] -> false);
      Alcotest.(check bool)
        "free to think" false
        (String.ends_with ~suffix:"/no_think" (told_first t)))

let lost_in_silence =
  test "an answered chat the disk had no room for says so" (fun t ->
      t.world.disk_fails := Some "No space left on device";
      answered t "What is Haiku?" "A system.";
      kept t "not kept" [];
      shows t "was not kept")

let stale_heading =
  test "the page stops asking for a model once one is there" ~installed:[]
    (fun t ->
      press t "Install a model";
      press t "Qwen3 0.6B, 400 MB";
      web t (Comes "model");
      installed t "installed" [ qwen ];
      shows t "Ask anything")

let stale_note =
  test "a failure is not said once the model is there" ~installed:[] (fun t ->
      press t "Settings\u{2026}";
      press t "Download Qwen3 0.6B";
      web t (Fails "reset");
      press t "Download Qwen3 0.6B";
      web t (Comes "model");
      installed t "installed" [ qwen ];
      hides t "was not downloaded")

let tuned_as_it_loads =
  test "a model tuned as it loads is loaded again" (fun t ->
      let held, go = Eio.Promise.create () in
      (t.world.load := fun () -> Ok (Eio.Promise.await held));
      ask t "One?";
      press t "Settings\u{2026}";
      Headless.select t.screen "Models";
      press t "The smallest and quickest; thinks first.";
      Headless.slide t.screen 0.;
      shows t {|label "0.00"|};
      Eio.Promise.resolve go ();
      Headless.settle t.screen;
      model t (Writes "First.");
      model t (Ends (Ok ()));
      answered t "Two?" "Second.";
      match !(t.world.loaded) with
      | (_, { temperature; _ }) :: _ ->
          Alcotest.(check (float 0.)) "answers at" 0. temperature
      | [] -> Alcotest.fail "none")

let never_unloaded =
  test "a model removed lets go of its memory and disk" (fun t ->
      answered t "One?" "First.";
      press t "Settings\u{2026}";
      press t "Remove Qwen3 0.6B";
      press t "Remove";
      installed t "gone" [];
      texts "unloaded" [ qwen ] !(t.world.unloaded))

let dropped =
  test "a conversation sent while it answers is not lost" (fun t ->
      ask t "One?";
      model t (Writes "Fir");
      let what, fields =
        Protocol.of_conversation
          [
            { role = User; text = "Late?" }; { role = Assistant; text = "No." };
          ]
      in
      Headless.receive t.screen ~from:"application/x-vnd.sente-spotty"
        ~name:what fields;
      model t (Ends (Ok ()));
      shows t "Late?")

let answers_nobody =
  test "a chat deleted as its model loads is not answered" (fun t ->
      answered t "Zero?" "Nought.";
      press t "New chat";
      press t "Settings\u{2026}";
      press t "The smallest and quickest; thinks first.";
      Headless.slide t.screen 0.;
      Headless.close t.screen "Boffin settings";
      Headless.select t.screen "Zero?";
      let held, go = Eio.Promise.create () in
      (t.world.load := fun () -> Ok (Eio.Promise.await held));
      ask t "One?";
      Headless.menu_on t.screen "Zero?";
      press t "Delete\u{2026}";
      press t "Delete";
      Eio.Promise.resolve go ();
      Headless.settle t.screen;
      model t (Writes "To nobody");
      asked t "asked nothing more" [ "user: Zero?" ])

(* As bin/window.ml has it: the window's switch is the program's, which ends
   once nothing runs on it. *)
let ends name act =
  Alcotest.test_case name `Quick (fun () ->
      in_world (fun world ->
          Eio.Switch.run (fun _sw ->
              Headless.run
                (Main_window.make ~mono_clock:world.clock ~engine:(engine world)
                   ~chats:(in_memory world) ~outside:(outside world)
                   ~folder:(models world) ~icon:"" ~now:(clock ())
                   ~tz_offset_s:0)
                (fun screen -> act { screen; world }))))

let nothing = ends "the program ends with its window" ignore

let alert_open =
  ends "the program ends with a question open" (fun t ->
      answered t "One?" "First.";
      press t "Delete chat\u{2026}";
      shows t "alert")

let downloading =
  ends "the program ends with a download under way" (fun t ->
      press t "Settings\u{2026}";
      press t "Download Gemma 3 1B")

let answering =
  ends "the program ends as it answers, and keeps what there is" (fun t ->
      ask t "One?";
      model t (Writes "Fir"))

let quit_as_it_answers =
  Alcotest.test_case "what is being answered is kept as the program ends" `Quick
    (fun () ->
      in_world (fun world ->
          open_ world (fun t ->
              ask t "One?";
              model t (Writes "Fir"));
          Alcotest.(check (list (list string)))
            "kept"
            [ [ "person: One?"; "model: Fir" ] ]
            (List.map
               (fun (c : Chats.t) -> List.map turn c.turns)
               (List.of_seq (Hashtbl.to_seq_values world.kept)))))

let () =
  Alcotest.run "screens"
    [
      ( "asking",
        [
          begins;
          goes_on;
          thinks;
          waits_its_turn;
          stops;
          fails_midway;
          no_loading;
        ] );
      ( "chats",
        [
          opens_chats;
          model_gone;
          begins_anew;
          deletes;
          not_deleted;
          deleted_as_written;
          from_elsewhere;
          from_disk;
          lost_in_silence;
          dropped;
          answers_nobody;
          quit_as_it_answers;
        ] );
      ("answers", [ follows_links; opens_no_file; copies ]);
      ( "models",
        [
          needs_a_model;
          cut_short;
          switches;
          removes;
          removed_as_it_writes;
          not_removed;
          stale_heading;
          stale_note;
          never_unloaded;
        ] );
      ("settings", [ instructs; tunes; tuned_as_it_loads ]);
      ("the end", [ nothing; alert_open; downloading; answering ]);
    ]
