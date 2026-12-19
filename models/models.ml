type t = {
  name : string;
  about : string;
  file : string;
  url : string;
  bytes : int;
  sha256 : string;
  thinks : bool;
}

let hugging_face repo file =
  Printf.sprintf "https://huggingface.co/%s/resolve/main/%s" repo file

let model ?(thinks = false) ~name ~about ~repo ~file ~bytes ~sha256 () =
  { name; about; file; url = hugging_face repo file; bytes; sha256; thinks }

let catalogue =
  [
    model ~thinks:true ~name:"Qwen3 0.6B"
      ~about:"The smallest and quickest; thinks first."
      ~repo:"unsloth/Qwen3-0.6B-GGUF" ~file:"Qwen3-0.6B-Q4_K_M.gguf"
      ~bytes:396705472
      ~sha256:"ac2d97712095a558e31573f62f466a3f9d93990898b0ec79d7c974c1780d524a"
      ();
    model ~thinks:true ~name:"Qwen3 1.7B"
      ~about:"Small and quick; thinks first." ~repo:"unsloth/Qwen3-1.7B-GGUF"
      ~file:"Qwen3-1.7B-Q4_K_M.gguf" ~bytes:1107409472
      ~sha256:"b139949c5bd74937ad8ed8c8cf3d9ffb1e99c866c823204dc42c0d91fa181897"
      ();
    model ~thinks:true ~name:"Qwen3 4B"
      ~about:"Better answers, more slowly; thinks first."
      ~repo:"unsloth/Qwen3-4B-GGUF" ~file:"Qwen3-4B-Q4_K_M.gguf"
      ~bytes:2497281312
      ~sha256:"f6f851777709861056efcdad3af01da38b31223a3ba26e61a4f8bf3a2195813a"
      ();
    model ~name:"Gemma 3 1B" ~about:"Google's small model; answers at once."
      ~repo:"ggml-org/gemma-3-1b-it-GGUF" ~file:"gemma-3-1b-it-Q4_K_M.gguf"
      ~bytes:806058240
      ~sha256:"8ccc5cd1f1b3602548715ae25a66ed73fd5dc68a210412eea643eb20eb75a135"
      ();
    model ~name:"Gemma 3 4B" ~about:"Google's, writes well in many languages."
      ~repo:"ggml-org/gemma-3-4b-it-GGUF" ~file:"gemma-3-4b-it-Q4_K_M.gguf"
      ~bytes:2489757856
      ~sha256:"882e8d2db44dc554fb0ea5077cb7e4bc49e7342a1f0da57901c0802ea21a0863"
      ();
    model ~name:"Llama 3.2 1B" ~about:"Meta's small model; answers at once."
      ~repo:"bartowski/Llama-3.2-1B-Instruct-GGUF"
      ~file:"Llama-3.2-1B-Instruct-Q4_K_M.gguf" ~bytes:807694464
      ~sha256:"6f85a640a97cf2bf5b8e764087b1e83da0fdb51d7c9fab7d0fece9385611df83"
      ();
    model ~name:"Llama 3.2 3B" ~about:"Meta's, a good all-rounder."
      ~repo:"bartowski/Llama-3.2-3B-Instruct-GGUF"
      ~file:"Llama-3.2-3B-Instruct-Q4_K_M.gguf" ~bytes:2019377696
      ~sha256:"6c1a2b41161032677be168d354123594c0e6e67d2b9227c84f296ad037c728ff"
      ();
    model ~name:"Phi-4 mini" ~about:"Microsoft's, good at reasoning and code."
      ~repo:"unsloth/Phi-4-mini-instruct-GGUF"
      ~file:"Phi-4-mini-instruct-Q4_K_M.gguf" ~bytes:2491874272
      ~sha256:"88c00229914083cd112853aab84ed51b87bdf6b9ce42f532d8c85c7c63b1730a"
      ();
    model ~thinks:true ~name:"SmolLM3 3B"
      ~about:"Hugging Face's, open from end to end."
      ~repo:"ggml-org/SmolLM3-3B-GGUF" ~file:"SmolLM3-Q4_K_M.gguf"
      ~bytes:1915305312
      ~sha256:"8334b850b7bd46238c16b0c550df2138f0889bf433809008cc17a8b05761863e"
      ();
  ]

let of_file file = List.find_opt (fun m -> String.equal m.file file) catalogue

type tuning = { temperature : float; context : int; thinking : bool }

let default_tuning = { temperature = 0.7; context = 4096; thinking = true }
let contexts = [ 2048; 4096; 8192; 16384 ]

let tunings_of_string text =
  List.filter_map
    (fun line ->
      match String.split_on_char '\t' line with
      | [ file; temperature; context; thinking ] -> (
          match
            ( Float.of_string_opt temperature,
              int_of_string_opt context,
              bool_of_string_opt thinking )
          with
          | Some temperature, Some context, Some thinking
            when file <> "" && List.mem context contexts ->
              Some
                ( file,
                  {
                    temperature = Float.min 1.5 (Float.max 0. temperature);
                    context;
                    thinking;
                  } )
          | _ -> None)
      | _ -> None)
    (String.split_on_char '\n' text)

let tunings_to_string tunings =
  String.concat "\n"
    (List.map
       (fun (file, t) ->
         Printf.sprintf "%s\t%g\t%d\t%b" file t.temperature t.context t.thinking)
       tunings)

let tuning tunings file =
  Option.value (List.assoc_opt file tunings) ~default:default_tuning

let quantisation part =
  String.length part >= 2
  && (part.[0] = 'Q' || part.[0] = 'F' || part.[0] = 'I')
  && match part.[1] with '0' .. '9' | 'Q' -> true | _ -> false

let name_of_file file =
  match of_file file with
  | Some m -> m.name
  | None -> (
      let stem = Filename.remove_extension file in
      let rec before = function
        | part :: _ when quantisation part -> []
        | part :: rest -> part :: before rest
        | [] -> []
      in
      let parts = String.split_on_char '-' stem in
      match before parts with [] -> stem | kept -> String.concat " " kept)

let size bytes =
  if bytes >= 1_000_000_000 then
    Printf.sprintf "%.1f GB" (float_of_int bytes /. 1e9)
  else
    Printf.sprintf "%d MB"
      (int_of_float (Float.round (float_of_int bytes /. 1e8)) * 100)

let installed folder =
  match Sys.readdir folder with
  | files ->
      Array.to_list files
      |> List.filter (fun f -> Filename.check_suffix f ".gguf")
      |> List.sort String.compare
  | exception Sys_error _ -> []

type error = [ `Model of string ]

let error_to_string (`Model message) = message

let sha256_of path =
  In_channel.with_open_bin path (fun channel ->
      let buffer = Bytes.create 65536 in
      let rec go ctx =
        match In_channel.input channel buffer 0 (Bytes.length buffer) with
        | 0 -> Digestif.SHA256.(to_hex (get ctx))
        | n -> go (Digestif.SHA256.feed_bytes ctx buffer ~off:0 ~len:n)
      in
      go Digestif.SHA256.empty)

let rec make_folder folder =
  if not (Sys.file_exists folder) then (
    make_folder (Filename.dirname folder);
    Sys.mkdir folder 0o755)

type download =
  ?timeout:Mtime.Span.t ->
  ?on_progress:(int -> unit) ->
  url:string ->
  string ->
  (Guitype_web.outcome, Guitype_web.error) result

(* Downloads [m] into [folder], checks it, and keeps it under its name. *)
let fetch ~(download : download) ~folder ~on_progress m =
  let path = Filename.concat folder m.file in
  let fetching = path ^ ".fetching" in
  match
    download ~timeout:Mtime.Span.(6 * hour) ~on_progress ~url:m.url fetching
  with
  | Error e -> Error (`Model (Guitype_web.error_to_string e))
  | Ok Not_found -> Error (`Model "the model is no longer offered there")
  | Ok Fetched -> (
      match
        let sum = Eio_unix.run_in_systhread (fun () -> sha256_of fetching) in
        let is_whole = String.equal sum m.sha256 in
        if is_whole then Sys.rename fetching path else Sys.remove fetching;
        is_whole
      with
      | true -> Ok ()
      | false ->
          Error (`Model "the file fetched is not the model; it was not kept")
      | exception Sys_error why -> Error (`Model why))

let install ~download ~folder ~on_progress m =
  match make_folder folder with
  | exception Sys_error message -> Error (`Model message)
  | () -> (
      match Guitype.Files.free_space folder with
      | Some free when free < m.bytes ->
          Error
            (`Model
               (Printf.sprintf "it needs %s free, and the disk has %s"
                  (size m.bytes) (size free)))
      | Some _ | None -> fetch ~download ~folder ~on_progress m)

let remove ~folder file =
  match Sys.remove (Filename.concat folder file) with
  | () -> Ok ()
  | exception Sys_error message -> Error (`Model message)
