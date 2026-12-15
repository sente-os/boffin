module Tex = Tex
module Block = Cmarkit.Block
module Inline = Cmarkit.Inline

type style = { bold : bool; italic : bool; code : bool }
type run = { style : style; text : string }

type block =
  | Paragraph of run list
  | Heading of int * run list
  | Item of { depth : int; mark : string; runs : run list }
  | Code of string
  | Rule

let plain = { bold = false; italic = false; code = false }

let rec inlines style (i : Inline.t) =
  match i with
  | Inline.Inlines (all, _) -> List.concat_map (inlines style) all
  | Inline.Text (text, _) -> [ { style; text } ]
  | Inline.Emphasis (e, _) ->
      inlines { style with italic = true } (Inline.Emphasis.inline e)
  | Inline.Strong_emphasis (e, _) ->
      inlines { style with bold = true } (Inline.Emphasis.inline e)
  | Inline.Code_span (code, _) ->
      [
        {
          style = { style with code = true };
          text = Inline.Code_span.code code;
        };
      ]
  | Inline.Link (link, _) | Inline.Image (link, _) ->
      inlines style (Inline.Link.text link)
  | Inline.Autolink (link, _) ->
      [ { style; text = fst (Inline.Autolink.link link) } ]
  | Inline.Break (break, _) -> (
      match Inline.Break.type' break with
      | `Hard -> [ { style; text = "\n" } ]
      | `Soft -> [ { style; text = " " } ])
  | Inline.Ext_strikethrough (s, _) ->
      inlines style (Inline.Strikethrough.inline s)
  | Inline.Ext_math_span (math, _) ->
      [
        {
          style = { style with italic = true };
          text = Tex.to_text (Inline.Math_span.tex math);
        };
      ]
  | Inline.Raw_html _ -> []
  | _ -> []

(* Runs written alike are one, as cmarkit cuts text where a delimiter might
   have begun. *)
let rec joined = function
  | a :: b :: rest when a.style = b.style ->
      joined ({ a with text = a.text ^ b.text } :: rest)
  | a :: rest -> a :: joined rest
  | [] -> []

let runs inline = joined (inlines plain inline)

let lines_text lines =
  String.concat "\n" (List.map Cmarkit.Block_line.to_string lines)

(* A list's paragraphs at [depth], the first of each item marked; any other
   block in an item is as it would be outside. *)
let rec blocks_at depth (b : Block.t) =
  match b with
  | Block.Blocks (all, _) -> List.concat_map (blocks_at depth) all
  | Block.Paragraph (p, _) -> (
      let runs = runs (Block.Paragraph.inline p) in
      match depth with
      | None -> [ Paragraph runs ]
      | Some depth -> [ Item { depth; mark = ""; runs } ])
  | Block.Heading (h, _) ->
      [ Heading (Block.Heading.level h, runs (Block.Heading.inline h)) ]
  | Block.Code_block (code, _) ->
      [ Code (lines_text (Block.Code_block.code code)) ]
  | Block.Ext_math_block (code, _) ->
      [
        Paragraph
          [
            {
              style = { plain with italic = true };
              text = Tex.to_text (lines_text (Block.Code_block.code code));
            };
          ];
      ]
  | Block.Html_block (lines, _) -> [ Code (lines_text lines) ]
  | Block.Block_quote (quote, _) ->
      blocks_at depth (Block.Block_quote.block quote)
  | Block.Thematic_break _ -> [ Rule ]
  | Block.List (list, _) ->
      let inner = match depth with None -> 0 | Some d -> d + 1 in
      List.concat
        (List.mapi
           (fun place (item, _) ->
             let mark =
               match Block.List'.type' list with
               | `Unordered _ -> "\u{2022}"
               | `Ordered (first, _) -> Printf.sprintf "%d." (first + place)
             in
             match blocks_at (Some inner) (Block.List_item.block item) with
             | Item first :: rest when first.depth = inner && first.mark = "" ->
                 Item { first with mark } :: rest
             (* An item with nothing in it is text that only looked like
                one, as a year with a full stop after it does. *)
             | [] ->
                 let written =
                   match Block.List'.type' list with
                   | `Unordered marker -> String.make 1 marker
                   | `Ordered (first, delimiter) ->
                       Printf.sprintf "%d%c" (first + place) delimiter
                 in
                 [ Paragraph [ { style = plain; text = written } ] ]
             | rest -> Item { depth = inner; mark; runs = [] } :: rest)
           (Block.List'.items list))
  | _ -> []

(* Models write maths between \( \) and \[ \] as often as between dollars,
   and with spaces inside the dollars, which cmarkit takes for money: all
   are made dollars cmarkit reads, but in code, which is kept as written. *)
let dollared text =
  let length = String.length text in
  let out = Buffer.create length in
  let starts at prefix =
    at + String.length prefix <= length
    && String.equal (String.sub text at (String.length prefix)) prefix
  in
  let run_of c at =
    let finish = ref at in
    while !finish < length && Char.equal text.[!finish] c do
      incr finish
    done;
    !finish - at
  in
  (* Where the next [ticks] backticks are, after [at], if they are. *)
  let rec closing ticks at =
    if at >= length then None
    else if Char.equal text.[at] '`' then
      let n = run_of '`' at in
      if n = ticks then Some at else closing ticks (at + n)
    else closing ticks (at + 1)
  in
  (* A spaced maths span from the dollar at [at]: where its text starts and
     ends, if it is one, its closing dollar on the same line. *)
  let spaced at =
    if not (starts at "$ ") then None
    else
      match String.index_from_opt text (at + 1) '$' with
      | Some close
        when close > at + 2
             && Char.equal text.[close - 1] ' '
             && not (String.contains (String.sub text at (close - at)) '\n') ->
          Some close
      | Some _ | None -> None
  in
  let rec go at =
    if at < length then
      if Char.equal text.[at] '`' then
        let ticks = run_of '`' at in
        match closing ticks (at + ticks) with
        | Some close ->
            Buffer.add_string out (String.sub text at (close + ticks - at));
            go (close + ticks)
        | None -> Buffer.add_string out (String.sub text at (length - at))
      else if starts at "\\(" || starts at "\\)" then (
        Buffer.add_char out '$';
        go (at + 2))
      else if starts at "\\[" || starts at "\\]" then (
        Buffer.add_string out "$$";
        go (at + 2))
      else
        match spaced at with
        | Some close ->
            Buffer.add_char out '$';
            Buffer.add_string out
              (String.trim (String.sub text (at + 1) (close - at - 1)));
            Buffer.add_char out '$';
            go (close + 1)
        | None ->
            Buffer.add_char out text.[at];
            go (at + 1)
  in
  go 0;
  Buffer.contents out

let blocks text =
  blocks_at None
    (Cmarkit.Doc.block (Cmarkit.Doc.of_string ~strict:false (dollared text)))

let text runs = String.concat "" (List.map (fun r -> r.text) runs)
