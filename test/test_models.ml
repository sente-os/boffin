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
        ] );
    ]
