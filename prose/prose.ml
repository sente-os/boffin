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
        { style = { style with code = true }; text = Inline.Math_span.tex math };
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
             | rest -> Item { depth = inner; mark; runs = [] } :: rest)
           (Block.List'.items list))
  | _ -> []

let blocks text =
  blocks_at None (Cmarkit.Doc.block (Cmarkit.Doc.of_string ~strict:false text))

let text runs = String.concat "" (List.map (fun r -> r.text) runs)
