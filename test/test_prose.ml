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

let maths () =
  check "inline, with spaces inside its dollars"
    [ "p The real solutions are _x = ±√3_." ]
    "The real solutions are $ x = \\pm\\sqrt{3} $.";
  check "powers and a minus" [ "p _x⁴ + x² − 42 = 0_" ] "$x^4 + x^2 - 42 = 0$";
  check "between brackets" [ "p so _y = x²_" ] "so \\(y = x^2\\)";
  check "a block of its own"
    [ "p _(a+b)/2 ≤ √(ab)_" ]
    "$$\n\\frac{a+b}{2} \\le \\sqrt{ab}\n$$";
  check "between square brackets" [ "p _∑ᵢ xᵢ_" ] "\\[\\sum_i x_i\\]";
  check "code keeps its brackets"
    [ "p `\\(x\\)`"; "code \\(y\\)" ]
    "`\\(x\\)`\n\n```\n\\(y\\)\n```";
  check "money is not maths" [ "p It costs $5 and $10." ] "It costs $5 and $10."

let tex () =
  let check name expected tex =
    Alcotest.(check string) name expected (Prose.Tex.to_text tex)
  in
  check "greek and relations" "α ≠ β" "\\alpha \\neq \\beta";
  check "a script Unicode cannot raise" "e^(πq)" "e^{\\pi q}";
  check "a cube root" "∛8 = 2" "\\sqrt[3]{8} = 2";
  check "sets" "x ∈ ℝ" "x \\in \\mathbb{R}";
  check "text stays text" "x if x > 0" "x \\text{ if } x > 0";
  check "a function's name" "sin x" "\\sin x";
  check "an unknown command" "foo" "\\foo";
  check "nothing" "" "";
  check "a lone backslash" "" "\\"

let numbers () =
  check "a year alone is not a list" [ "p 2026." ] "2026.";
  check "a bullet alone is not a list" [ "p -" ] "-";
  check "a list keeps its numbers" [ "0 1. a" ] "1. a"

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
          Alcotest.test_case "maths" `Quick maths;
          Alcotest.test_case "numbers" `Quick numbers;
          Alcotest.test_case "tex" `Quick tex;
        ] );
    ]
