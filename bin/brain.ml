let usage =
  "brain MODEL QUESTION: the model's answer to the question, as written"

let () =
  match Sys.argv with
  | [| _; path; question |] -> (
      Eio_main.run @@ fun _env ->
      let answer =
        match Engine.load path with
        | Error _ as error -> error
        | Ok model ->
            let answer =
              Engine.respond model
                [ { role = User; text = question } ]
                ~on_text:(fun text ->
                  print_string text;
                  flush stdout)
            in
            Engine.unload model;
            answer
      in
      match answer with
      | Ok () -> print_newline ()
      | Error error ->
          prerr_endline (Engine.error_to_string error);
          exit 1)
  | _ ->
      prerr_endline usage;
      exit 2
