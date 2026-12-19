module Page = Prose.Page
module Layout = Prose.Layout

let show_inline : Page.inline -> string = function
  | Break -> "/"
  | Words (style, text) ->
      let wrap mark on text = if on then mark ^ text ^ mark else text in
      let text =
        wrap "`" style.code
          (wrap "~" style.struck
             (wrap "_" style.italic (wrap "**" style.bold text)))
      in
      Option.fold style.link ~none:text ~some:(fun link ->
          Printf.sprintf "[%s](%s)" text link)

let words inlines = String.concat "" (List.map show_inline inlines)

(* A line for each block, those in another after it, a step in. *)
let rec show : Page.block -> string list = function
  | Paragraph inlines -> [ "p " ^ words inlines ]
  | Heading (level, inlines) ->
      [ Printf.sprintf "h%d %s" level (words inlines) ]
  | Code text -> [ "code " ^ text ]
  | Rule -> [ "rule" ]
  | Quote inside -> "quote" :: into inside
  | List items ->
      List.concat_map
        (fun ({ mark; blocks } : Page.item) ->
          (match mark with
          | Bullet -> "\u{2022}"
          | Number n -> Printf.sprintf "%d." n
          | Task ticked -> if ticked then "[x]" else "[ ]")
          :: into blocks)
        items
  | Table { aligns = _; heads; rows } ->
      List.map
        (fun row -> String.concat " | " (List.map words row))
        (heads :: rows)

and into blocks =
  List.map (fun line -> "  " ^ line) (List.concat_map show blocks)

let check name expected markdown =
  Alcotest.(check (list string))
    name expected
    (List.concat_map show (Page.of_string markdown))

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
  check "a list keeps its numbers" [ "1."; "  p a" ] "1. a"

let headings () =
  check "a heading and a rule"
    [ "h2 Names"; "rule"; "p End." ]
    "## Names\n\n---\n\nEnd."

let lists () =
  let bullet = "\u{2022}" in
  check "bullets" [ bullet; "  p a"; bullet; "  p b" ] "- a\n- b";
  check "numbers from where they start"
    [ "3."; "  p a"; "4."; "  p b" ]
    "3. a\n4. b";
  check "a list in a list"
    [ bullet; "  p a"; "  " ^ bullet; "    p b" ]
    "- a\n  - b";
  check "an item's second paragraph" [ bullet; "  p a"; "  p b" ] "- a\n\n  b";
  check "tasks" [ "[x]"; "  p a"; "[ ]"; "  p b" ] "- [x] a\n- [ ] b"

let others () =
  check "a quote" [ "quote"; "  p a" ] "> a";
  check "a table" [ "**A** | B"; "1 | 2" ] "| **A** | B |\n|---|---|\n| 1 | 2 |";
  check "a link"
    [ "p see [Haiku](https://haiku-os.org)" ]
    "see [Haiku](https://haiku-os.org)";
  check "a picture is its description" [ "p [a cat](cat.png)" ]
    "![a cat](cat.png)";
  check "struck out" [ "p ~a~" ] "~~a~~"

let code () =
  check "a fenced block" [ "code let x = 1" ] "```ocaml\nlet x = 1\n```"

let half_written () =
  check "bold not yet closed" [ "p 1. **Whisk" ] "1\\. **Whisk";
  check "a list half written"
    [ "1."; "  p **Whisker**"; "2."; "  p **B" ]
    "1. **Whisker**\n2. **B";
  check "a list's next number" [ "1."; "  p a"; "2." ] "1. a\n2."

(* A letter is half as wide as its size. *)
let measure ~bold:_ ~face:_ ~size text =
  Float.of_int (String.length text) *. size /. 2.

let set ?(width = 400.) text =
  Layout.set ~measure ~width ~em:10. (Page.of_string text)

let drawn ?(selected = None) layout =
  Layout.draw layout ~selected
    ~seen:{ left = 0.; right = 400.; top = 0.; bottom = 10_000. }

let copied ?width text =
  let layout = set ?width text in
  let last =
    List.fold_left
      (fun last (shape : Layout.target Guitype.Drawing.t) ->
        match shape with
        | Area (_, { word = Some i; _ }) -> Int.max last i
        | Area (_, { word = None; _ }) | Shape _ -> last)
      (-1) (drawn layout)
  in
  if last < 0 then "" else Layout.text layout (0, last)

let copies () =
  let check = Alcotest.(check string) in
  check "words" "one two, three" (copied "one **two**, *three*");
  check "paragraphs" "one\n\ntwo" (copied "one\n\ntwo");
  check "code's lines" "a\n  b\n\nc" (copied "```\na\n  b\n\nc\n```");
  check "nothing" "" (copied "");
  check "a word wider than the page is whole" (String.make 300 'a')
    (copied (String.make 300 'a'))

let heights () =
  let height ?width text = Layout.height (set ?width text) in
  let words = String.concat " " (List.init 60 (fun _ -> "word")) in
  let check = Alcotest.(check bool) in
  check "nothing" true (Float.equal 0. (height ""));
  check "narrower is taller" true
    (height ~width:150. words > height ~width:400. words);
  check "even with no room" true (height ~width:1. words > 0.);
  check "a list is closer than paragraphs" true
    (height "- a\n- b\n- c" < height "a\n\nb\n\nc")

(* Two words of code are drawn as one text, its space as wide as code's. *)
let spaces () =
  let measure ~bold ~(face : Guitype.Drawing.face) ~size text =
    let wide = match face with Fixed -> 2. | Regular | Italic -> 1. in
    wide *. measure ~bold ~face ~size text
  in
  let layout =
    Layout.set ~measure ~width:400. ~em:10. (Page.of_string "`a b` c")
  in
  let lefts =
    List.filter_map
      (fun (shape : Layout.target Guitype.Drawing.t) ->
        match shape with
        | Area (frame, { word = Some i; _ }) -> Some (i, frame.left)
        | Area (_, { word = None; _ }) | Shape _ -> None)
      (drawn layout)
  in
  Alcotest.(check (option (float 0.01)))
    "after the code and a space" (Some 35.) (List.assoc_opt 2 lefts)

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
          Alcotest.test_case "quotes, tables and links" `Quick others;
          Alcotest.test_case "copied" `Quick copies;
          Alcotest.test_case "heights" `Quick heights;
          Alcotest.test_case "spaces" `Quick spaces;
          Alcotest.test_case "maths" `Quick maths;
          Alcotest.test_case "numbers" `Quick numbers;
          Alcotest.test_case "tex" `Quick tex;
        ] );
    ]
