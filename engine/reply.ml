let opening = "<think>"
let closing = "</think>"

type t =
  | Answer of string
  | Thinking of string
  | Thought of { thinking : string; answer : string }

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.equal (String.sub s 0 (String.length prefix)) prefix

let find_from s ~from pattern =
  let n = String.length pattern in
  let rec at i =
    if i + n > String.length s then None
    else if String.equal (String.sub s i n) pattern then Some i
    else at (i + 1)
  in
  at from

let of_text text =
  let start = String.trim text in
  if String.length start > 0 && starts_with ~prefix:start opening then
    Thinking ""
  else if not (starts_with ~prefix:opening start) then Answer start
  else
    let body = String.length opening in
    match find_from start ~from:body closing with
    | None ->
        Thinking
          (String.trim (String.sub start body (String.length start - body)))
    | Some i ->
        let after = i + String.length closing in
        Thought
          {
            thinking = String.trim (String.sub start body (i - body));
            answer =
              String.trim (String.sub start after (String.length start - after));
          }
