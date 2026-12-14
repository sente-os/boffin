let plain = { Prose.bold = false; italic = false; code = false }
let words text = { Prose.style = plain; text }

let show_run (r : Prose.run) =
  let wrap mark on text = if on then mark ^ text ^ mark else text in
  wrap "`" r.style.code
    (wrap "_" r.style.italic (wrap "**" r.style.bold r.text))

let show (b : Prose.block) =
  let runs rs = String.concat "" (List.map show_run rs) in
  match b with
  | Paragraph rs -> "p " ^ runs rs
  | Heading (level, rs) -> Printf.sprintf "h%d %s" level (runs rs)
  | Item { depth; mark; runs = rs } ->
      Printf.sprintf "%d%s %s" depth
        (if mark = "" then "" else " " ^ mark)
        (runs rs)
  | Code text -> "code " ^ text
  | Rule -> "rule"

let check name expected markdown =
  Alcotest.(check (list string))
    name expected
    (List.map show (Prose.blocks markdown))

let paragraphs () =
  check "words, bold, italic and code"
    [ "p A **cat** is _small_ and `fast`." ]
    "A **cat** is *small* and `fast`.";
  check "two paragraphs" [ "p One."; "p Two." ] "One.\n\nTwo.";
  check "a soft break is a space" [ "p one two" ] "one\ntwo"

let headings () =
  check "a heading and a rule"
    [ "h2 Names"; "rule"; "p End." ]
    "## Names\n\n---\n\nEnd."

let lists () =
  check "bullets" [ "0 \u{2022} a"; "0 \u{2022} b" ] "- a\n- b";
  check "numbers from where they start" [ "0 3. a"; "0 4. b" ] "3. a\n4. b";
  check "a list in a list" [ "0 \u{2022} a"; "1 \u{2022} b" ] "- a\n  - b";
  check "an item's second paragraph" [ "0 \u{2022} a"; "0 b" ] "- a\n\n  b"

let code () =
  check "a fenced block" [ "code let x = 1" ] "```ocaml\nlet x = 1\n```"

let half_written () =
  check "bold not yet closed" [ "p 1. **Whisk" ] "1\\. **Whisk";
  check "a list half written"
    [ "0 1. **Whisker**"; "0 2. **B" ]
    "1. **Whisker**\n2. **B"

let text () =
  Alcotest.(check string)
    "words" "a b"
    (Prose.text
       [ words "a "; { (words "b") with style = { plain with bold = true } } ])

let () =
  Alcotest.run "prose"
    [
      ( "prose",
        [
          Alcotest.test_case "paragraphs" `Quick paragraphs;
          Alcotest.test_case "headings" `Quick headings;
          Alcotest.test_case "lists" `Quick lists;
          Alcotest.test_case "code" `Quick code;
          Alcotest.test_case "half written" `Quick half_written;
          Alcotest.test_case "text" `Quick text;
        ] );
    ]
