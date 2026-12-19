let words text =
  let n =
    List.length
      (List.filter
         (fun word -> not (String.equal word ""))
         (String.split_on_char ' '
            (String.map (function '\n' | '\t' -> ' ' | c -> c) text)))
  in
  if n = 1 then "1 word" else Printf.sprintf "%d words" n

let span took =
  let seconds = Float.to_int (Mtime.Span.to_float_ns took /. 1e9) in
  if seconds < 60 then Printf.sprintf "%d s" seconds
  else Printf.sprintf "%d min %d s" (seconds / 60) (seconds mod 60)
