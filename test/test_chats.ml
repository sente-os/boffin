let at y m d h =
  match Ptime.of_date_time ((y, m, d), ((h, 0, 0), 0)) with
  | Some t -> t
  | None -> invalid_arg "at"

let now = at 2026 12 14 17

let titles () =
  let check name expected question =
    Alcotest.(check string) name expected (Chats.title question)
  in
  check "short" "Hi there!" "  Hi there!  ";
  check "first line" "What is Haiku?" "What is Haiku?\nAnd BeOS?";
  check "cut at a word" "Explain how the Haiku kernel schedules\u{2026}"
    "Explain how the Haiku kernel schedules threads across cores";
  check "empty" "New chat" "   "

let age =
  Alcotest.testable
    (fun f a -> Format.pp_print_string f (Chats.age_heading a))
    (fun a b -> String.equal (Chats.age_heading a) (Chats.age_heading b))

let ages () =
  let check name expected instant =
    Alcotest.check age name expected (Chats.age ~now ~tz_offset_s:0 instant)
  in
  check "this morning" Today (at 2026 12 14 1);
  check "last night" Yesterday (at 2026 12 13 23);
  check "three days ago" Last_week (at 2026 12 11 12);
  check "two weeks ago" Last_month (at 2026 11 30 12);
  check "last year" Older (at 2025 12 14 12)

let time_zones () =
  let afternoon = at 2026 12 14 13 in
  Alcotest.check age "today in UTC" Today
    (Chats.age ~now ~tz_offset_s:0 afternoon);
  Alcotest.check age "yesterday ten hours east, where it is past midnight"
    Yesterday
    (Chats.age ~now ~tz_offset_s:(10 * 3600) afternoon)

let grouping () =
  let chat id started =
    { (Chats.create ~started ~model:"m.gguf" ~question:id) with id }
  in
  let chats =
    [
      chat "old" (at 2026 1 1 9);
      chat "a" (at 2026 12 14 9);
      chat "b" (at 2026 12 14 12);
      chat "y" (at 2026 12 13 9);
    ]
  in
  let groups = Chats.grouped ~now ~tz_offset_s:0 chats in
  Alcotest.(check (list (pair string (list string))))
    "newest first, under their ages"
    [ ("Today", [ "b"; "a" ]); ("Yesterday", [ "y" ]); ("Older", [ "old" ]) ]
    (List.map
       (fun (a, chats) ->
         (Chats.age_heading a, List.map (fun (c : Chats.t) -> c.id) chats))
       groups)

(* Haiku keeps a message's float in 32 bits, which is what [write] then [read]
   make of one. *)
let in_a_file =
  List.map (function
    | name, Guitype_haiku.Message.Float f ->
        ( name,
          Guitype_haiku.Message.Float Int32.(float_of_bits (bits_of_float f)) )
    | field -> field)

let kept () =
  let first = at 2026 12 14 9 in
  let later =
    Option.value ~default:first (Ptime.add_span first (Ptime.Span.of_int_s 25))
  in
  let begun started =
    let chat = Chats.create ~started ~model:"m.gguf" ~question:"Hello" in
    Option.map
      (fun (c : Chats.t) -> Ptime.to_rfc3339 c.started)
      (Chats.of_message chat.id (in_a_file (Chats.to_message chat)))
  in
  let check name expected started =
    Alcotest.(check (option string)) name (Some expected) (begun started)
  in
  check "a chat" "2026-12-14T09:00:00-00:00" first;
  check "one begun 25 seconds later" "2026-12-14T09:00:25-00:00" later

let removed () =
  let folder = Filename.temp_dir "boffin" "chats" in
  Fun.protect ~finally:(fun () -> Sys.rmdir folder) @@ fun () ->
  let chat = Chats.create ~started:now ~model:"m.gguf" ~question:"Hello" in
  let removes what =
    Alcotest.(check (result unit string))
      what (Ok ())
      (Result.map_error Chats.error_to_string (Chats.remove folder chat))
  in
  removes "one never kept";
  Out_channel.with_open_bin (Filename.concat folder chat.id) ignore;
  removes "one kept"

let () =
  Alcotest.run "chats"
    [
      ( "chats",
        [
          Alcotest.test_case "titles" `Quick titles;
          Alcotest.test_case "ages" `Quick ages;
          Alcotest.test_case "time zones" `Quick time_zones;
          Alcotest.test_case "grouping" `Quick grouping;
          Alcotest.test_case "kept" `Quick kept;
          Alcotest.test_case "removed" `Quick removed;
        ] );
    ]
