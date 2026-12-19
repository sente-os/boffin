let hex s =
  String.length s = 64
  && String.for_all (function '0' .. '9' | 'a' .. 'f' -> true | _ -> false) s

let catalogue () =
  List.iter
    (fun (m : Models.t) ->
      Alcotest.(check bool) (m.name ^ ": its hash") true (hex m.sha256);
      Alcotest.(check bool)
        (m.name ^ ": its address ends in its file")
        true
        (String.starts_with ~prefix:"https://" m.url
        && String.ends_with ~suffix:("/" ^ m.file) m.url);
      Alcotest.(check bool) (m.name ^ ": its size") true (m.bytes > 100_000_000))
    Models.catalogue;
  let files = List.map (fun (m : Models.t) -> m.file) Models.catalogue in
  Alcotest.(check int)
    "no file twice" (List.length files)
    (List.length (List.sort_uniq String.compare files))

let names () =
  let check expected file =
    Alcotest.(check string) file expected (Models.name_of_file file)
  in
  check "Qwen3 1.7B" "Qwen3-1.7B-Q4_K_M.gguf";
  check "Mistral 7B Instruct" "Mistral-7B-Instruct-Q5_0.gguf";
  check "tiny" "tiny.gguf"

let sizes () =
  Alcotest.(check (list string))
    "gigabytes, then megabytes"
    [ "1.1 GB"; "2.5 GB"; "400 MB" ]
    (List.map Models.size [ 1_107_409_472; 2_497_276_032; 397_808_192 ])

let installed () =
  let folder = Filename.temp_dir "boffin" "models" in
  List.iter
    (fun name -> Out_channel.with_open_bin (Filename.concat folder name) ignore)
    [ "b.gguf"; "a.gguf"; "notes.txt"; "a.gguf.3.part" ];
  Alcotest.(check (list string))
    "GGUF files, by name" [ "a.gguf"; "b.gguf" ] (Models.installed folder);
  Alcotest.(check (list string))
    "none in a folder not there" []
    (Models.installed (Filename.concat folder "gone"))

let tunings () =
  let kept =
    [
      ("a.gguf", Models.default_tuning);
      ("b.gguf", { Models.temperature = 0.25; context = 8192; thinking = false });
    ]
  in
  let back = Models.tunings_of_string (Models.tunings_to_string kept) in
  Alcotest.(check bool) "read as written" true (back = kept);
  Alcotest.(check bool)
    "an unknown file has the default" true
    (Models.tuning back "c.gguf" = Models.default_tuning);
  Alcotest.(check int)
    "a line not understood is passed over" 1
    (List.length
       (Models.tunings_of_string
          "x.gguf\t0.5\t1000\ttrue\ny.gguf\t0.5\t2048\tfalse\nnonsense"));
  Alcotest.(check bool)
    "a thinking model is known" true
    (Option.map
       (fun (m : Models.t) -> m.thinks)
       (Models.of_file "Qwen3-1.7B-Q4_K_M.gguf")
    = Some true)

(* A model five bytes long. *)
let tiny : Models.t =
  {
    name = "Tiny";
    about = "";
    file = "tiny.gguf";
    url = "https://models.example/tiny.gguf";
    bytes = 5;
    sha256 = "9372c470eeadd5ecd9c3c74c2b3cb633f8e2f2fad799250a0f70d652b6b825e4";
    thinks = false;
  }

(* What the folder holds once the download of [model] ends so. *)
let installing ?(model = tiny) name download expected ~left =
  Eio_main.run @@ fun _env ->
  let folder =
    Filename.concat (Filename.temp_dir "boffin" "install") "models"
  in
  let result = Models.install ~download ~folder ~on_progress:ignore model in
  Alcotest.(check (result unit string))
    name expected
    (Result.map_error Models.error_to_string result);
  let files = Array.to_list (Sys.readdir folder) in
  List.iter (fun file -> Sys.remove (Filename.concat folder file)) files;
  Sys.rmdir folder;
  Sys.rmdir (Filename.dirname folder);
  Alcotest.(check (list string)) (name ^ ": the folder") left files

let comes text ?timeout:_ ?on_progress:_ ~url path =
  Alcotest.(check string) "its address" tiny.url url;
  Out_channel.with_open_bin path (fun file ->
      Out_channel.output_string file text);
  Ok Guitype_web.Fetched

let install () =
  installing "whole" (comes "model") (Ok ()) ~left:[ "tiny.gguf" ];
  installing "another file" (comes "modem")
    (Error "the file fetched is not the model; it was not kept") ~left:[];
  installing "cut short" (comes "mod")
    (Error "the file fetched is not the model; it was not kept") ~left:[];
  installing "none there"
    (fun ?timeout:_ ?on_progress:_ ~url:_ _path -> Ok Guitype_web.Not_found)
    (Error "the model is no longer offered there") ~left:[];
  installing "the network gone"
    (fun ?timeout:_ ?on_progress:_ ~url:_ _path -> Error (`Download "reset"))
    (Error "the download failed: reset") ~left:[]

(* What a disk has free is told on Haiku alone. *)
let no_room () =
  match Guitype.Files.free_space (Filename.get_temp_dir_name ()) with
  | None -> Alcotest.skip ()
  | Some _ ->
      Eio_main.run @@ fun _env ->
      let folder = Filename.temp_dir "boffin" "install" in
      let result =
        Models.install ~folder ~on_progress:ignore { tiny with bytes = max_int }
          ~download:(fun ?timeout:_ ?on_progress:_ ~url:_ _path ->
            Alcotest.fail "fetched with no room for it")
      in
      Sys.rmdir folder;
      Alcotest.(check bool)
        "says what it needs" true
        (match result with
        | Error (`Model why) -> String.starts_with ~prefix:"it needs " why
        | Ok () -> false)

let () =
  Alcotest.run "models"
    [
      ( "models",
        [
          Alcotest.test_case "catalogue" `Quick catalogue;
          Alcotest.test_case "names" `Quick names;
          Alcotest.test_case "sizes" `Quick sizes;
          Alcotest.test_case "installed" `Quick installed;
          Alcotest.test_case "tunings" `Quick tunings;
          Alcotest.test_case "installed if it is the model" `Quick install;
          Alcotest.test_case "not begun without room" `Quick no_room;
        ] );
    ]
