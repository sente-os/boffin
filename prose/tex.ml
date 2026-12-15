let symbols =
  [
    ("alpha", "α");
    ("beta", "β");
    ("gamma", "γ");
    ("delta", "δ");
    ("epsilon", "ε");
    ("varepsilon", "ε");
    ("zeta", "ζ");
    ("eta", "η");
    ("theta", "θ");
    ("vartheta", "ϑ");
    ("iota", "ι");
    ("kappa", "κ");
    ("lambda", "λ");
    ("mu", "μ");
    ("nu", "ν");
    ("xi", "ξ");
    ("pi", "π");
    ("rho", "ρ");
    ("sigma", "σ");
    ("tau", "τ");
    ("upsilon", "υ");
    ("phi", "φ");
    ("varphi", "φ");
    ("chi", "χ");
    ("psi", "ψ");
    ("omega", "ω");
    ("Gamma", "Γ");
    ("Delta", "Δ");
    ("Theta", "Θ");
    ("Lambda", "Λ");
    ("Xi", "Ξ");
    ("Pi", "Π");
    ("Sigma", "Σ");
    ("Phi", "Φ");
    ("Psi", "Ψ");
    ("Omega", "Ω");
    ("pm", "±");
    ("mp", "∓");
    ("times", "×");
    ("cdot", "·");
    ("div", "÷");
    ("ast", "∗");
    ("circ", "∘");
    ("le", "≤");
    ("leq", "≤");
    ("ge", "≥");
    ("geq", "≥");
    ("ne", "≠");
    ("neq", "≠");
    ("approx", "≈");
    ("equiv", "≡");
    ("sim", "∼");
    ("cong", "≅");
    ("propto", "∝");
    ("ll", "≪");
    ("gg", "≫");
    ("infty", "∞");
    ("to", "→");
    ("rightarrow", "→");
    ("leftarrow", "←");
    ("leftrightarrow", "↔");
    ("Rightarrow", "⇒");
    ("Leftarrow", "⇐");
    ("Leftrightarrow", "⇔");
    ("implies", "⇒");
    ("iff", "⇔");
    ("mapsto", "↦");
    ("sum", "∑");
    ("prod", "∏");
    ("int", "∫");
    ("oint", "∮");
    ("partial", "∂");
    ("nabla", "∇");
    ("in", "∈");
    ("notin", "∉");
    ("subset", "⊂");
    ("subseteq", "⊆");
    ("supset", "⊃");
    ("supseteq", "⊇");
    ("cup", "∪");
    ("cap", "∩");
    ("setminus", "∖");
    ("emptyset", "∅");
    ("varnothing", "∅");
    ("forall", "∀");
    ("exists", "∃");
    ("neg", "¬");
    ("land", "∧");
    ("wedge", "∧");
    ("lor", "∨");
    ("vee", "∨");
    ("oplus", "⊕");
    ("otimes", "⊗");
    ("perp", "⊥");
    ("parallel", "∥");
    ("angle", "∠");
    ("degree", "°");
    ("prime", "′");
    ("ldots", "…");
    ("dots", "…");
    ("cdots", "⋯");
    ("hbar", "ℏ");
    ("ell", "ℓ");
    ("langle", "⟨");
    ("rangle", "⟩");
    ("lfloor", "⌊");
    ("rfloor", "⌋");
    ("lceil", "⌈");
    ("rceil", "⌉");
    ("mid", "∣");
    ("vert", "|");
    ("Vert", "‖");
    ("lvert", "|");
    ("rvert", "|");
    ("{", "{");
    ("}", "}");
    ("%", "%");
    ("$", "$");
    ("&", "&");
    ("#", "#");
    ("_", "_");
    ("\\", " ");
    (",", " ");
    (";", " ");
    (":", " ");
    (" ", " ");
    ("!", "");
    ("quad", " ");
    ("qquad", " ");
    ("left", "");
    ("right", "");
    ("big", "");
    ("Big", "");
    ("bigg", "");
    ("Bigg", "");
    ("displaystyle", "");
    ("limits", "");
    ("nolimits", "");
  ]

(* Named functions stay words, as TeX sets them upright. *)
let functions =
  [
    "sin";
    "cos";
    "tan";
    "cot";
    "sec";
    "csc";
    "arcsin";
    "arccos";
    "arctan";
    "sinh";
    "cosh";
    "tanh";
    "log";
    "ln";
    "lg";
    "exp";
    "lim";
    "min";
    "max";
    "sup";
    "inf";
    "det";
    "dim";
    "gcd";
    "deg";
    "arg";
    "ker";
    "mod";
    "Pr";
  ]

(* Commands that change only how their argument looks, which a line of
   text cannot show. *)
let looks =
  [
    "text";
    "textrm";
    "textit";
    "textbf";
    "mathrm";
    "mathit";
    "mathbf";
    "mathsf";
    "mathtt";
    "operatorname";
    "boldsymbol";
    "bm";
    "mbox";
    "hbox";
    "underline";
    "overline";
    "bar";
    "vec";
    "hat";
    "tilde";
    "dot";
    "ddot";
  ]

let double_struck =
  [ ("R", "ℝ"); ("N", "ℕ"); ("Z", "ℤ"); ("Q", "ℚ"); ("C", "ℂ"); ("P", "ℙ") ]

(* Unicode raises and lowers these alone, so a script of anything else is
   written after ^ or _. *)
let superscripts =
  [
    ("0", "⁰");
    ("1", "¹");
    ("2", "²");
    ("3", "³");
    ("4", "⁴");
    ("5", "⁵");
    ("6", "⁶");
    ("7", "⁷");
    ("8", "⁸");
    ("9", "⁹");
    ("+", "⁺");
    ("−", "⁻");
    ("=", "⁼");
    ("(", "⁽");
    (")", "⁾");
    ("n", "ⁿ");
    ("i", "ⁱ");
    ("a", "ᵃ");
    ("b", "ᵇ");
    ("c", "ᶜ");
    ("d", "ᵈ");
    ("e", "ᵉ");
    ("f", "ᶠ");
    ("g", "ᵍ");
    ("h", "ʰ");
    ("j", "ʲ");
    ("k", "ᵏ");
    ("l", "ˡ");
    ("m", "ᵐ");
    ("o", "ᵒ");
    ("p", "ᵖ");
    ("r", "ʳ");
    ("s", "ˢ");
    ("t", "ᵗ");
    ("u", "ᵘ");
    ("v", "ᵛ");
    ("w", "ʷ");
    ("x", "ˣ");
    ("y", "ʸ");
    ("z", "ᶻ");
    ("T", "ᵀ");
    ("′", "′");
    (" ", "");
  ]

let subscripts =
  [
    ("0", "₀");
    ("1", "₁");
    ("2", "₂");
    ("3", "₃");
    ("4", "₄");
    ("5", "₅");
    ("6", "₆");
    ("7", "₇");
    ("8", "₈");
    ("9", "₉");
    ("+", "₊");
    ("−", "₋");
    ("=", "₌");
    ("(", "₍");
    (")", "₎");
    ("a", "ₐ");
    ("e", "ₑ");
    ("h", "ₕ");
    ("i", "ᵢ");
    ("j", "ⱼ");
    ("k", "ₖ");
    ("l", "ₗ");
    ("m", "ₘ");
    ("n", "ₙ");
    ("o", "ₒ");
    ("p", "ₚ");
    ("r", "ᵣ");
    ("s", "ₛ");
    ("t", "ₜ");
    ("u", "ᵤ");
    ("v", "ᵥ");
    ("x", "ₓ");
    (" ", "");
  ]

let characters text =
  let rec go at found =
    if at >= String.length text then List.rev found
    else
      let length = Uchar.utf_decode_length (String.get_utf_8_uchar text at) in
      go (at + length) (String.sub text at length :: found)
  in
  go 0 []

let shifted table text =
  let each = List.map (fun c -> List.assoc_opt c table) (characters text) in
  if List.for_all Option.is_some each then
    Some (String.concat "" (List.filter_map Fun.id each))
  else None

let bracketed text =
  match characters text with [] | [ _ ] -> text | _ -> "(" ^ text ^ ")"

let is_letter c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')

let to_text tex =
  let length = String.length tex in
  let at = ref 0 in
  let peek () = if !at < length then Some tex.[!at] else None in
  let skip_spaces () =
    while !at < length && Char.equal tex.[!at] ' ' do
      incr at
    done
  in
  let name () =
    let start = !at in
    while !at < length && is_letter tex.[!at] do
      incr at
    done;
    if !at = start && !at < length then incr at;
    String.sub tex start (!at - start)
  in
  let rec sequence ~until =
    let out = Buffer.create 16 in
    let rec go () =
      match peek () with
      | None -> ()
      | Some c when Option.equal Char.equal (Some c) until -> incr at
      | Some _ ->
          Buffer.add_string out (atom ());
          go ()
    in
    go ();
    Buffer.contents out
  and atom () =
    match peek () with
    | None -> ""
    | Some '{' ->
        incr at;
        sequence ~until:(Some '}')
    | Some '\\' ->
        incr at;
        command (name ())
    | Some '^' ->
        incr at;
        script superscripts "^"
    | Some '_' ->
        incr at;
        script subscripts "_"
    | Some '-' ->
        incr at;
        "−"
    | Some ('~' | '&' | '\n' | '\t') ->
        incr at;
        " "
    | Some _ ->
        let start = !at in
        let width =
          Uchar.utf_decode_length (String.get_utf_8_uchar tex start)
        in
        at := start + width;
        String.sub tex start width
  and argument () =
    skip_spaces ();
    String.trim (atom ())
  and script table mark =
    let raised = argument () in
    match shifted table raised with
    | Some text -> text
    | None ->
        mark
        ^ bracketed
            (String.concat ""
               (List.filter
                  (fun c -> not (String.equal c " "))
                  (characters raised)))
  and command = function
    | "frac" | "dfrac" | "tfrac" ->
        let top = argument () in
        let bottom = argument () in
        bracketed top ^ "/" ^ bracketed bottom
    | "sqrt" ->
        skip_spaces ();
        let root =
          match peek () with
          | Some '[' ->
              incr at;
              String.trim (sequence ~until:(Some ']'))
          | Some _ | None -> ""
        in
        let sign =
          match (root, shifted superscripts root) with
          | "", _ -> "√"
          | "3", _ -> "∛"
          | "4", _ -> "∜"
          | _, Some raised -> raised ^ "√"
          | _, None -> "√"
        in
        sign ^ bracketed (argument ())
    | "mathbb" ->
        let letter = argument () in
        Option.value (List.assoc_opt letter double_struck) ~default:letter
    | "begin" | "end" ->
        ignore (argument () : string);
        " "
    | name when List.mem name looks -> argument ()
    | name when List.mem name functions -> name
    | name -> Option.value (List.assoc_opt name symbols) ~default:name
  in
  let text = sequence ~until:None in
  String.concat " "
    (List.filter
       (fun word -> not (String.equal word ""))
       (String.split_on_char ' ' text))
