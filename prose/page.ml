module Block = Cmarkit.Block
module Inline = Cmarkit.Inline

type style = {
  bold : bool;
  italic : bool;
  code : bool;
  struck : bool;
  link : string option;
}

type inline = Words of style * string | Break
type mark = Bullet | Number of int | Task of bool
type align = Left | Center | Right

type block =
  | Heading of int * inline list
  | Paragraph of inline list
  | Code of string
  | Quote of block list
  | List of item list
  | Table of {
      aligns : align list;
      heads : inline list list;
      rows : inline list list list;
    }
  | Rule

and item = { mark : mark; blocks : block list }

let plain =
  { bold = false; italic = false; code = false; struck = false; link = None }

let destination defs link =
  match Inline.Link.reference_definition defs link with
  | Some (Cmarkit.Link_definition.Def (definition, _)) ->
      Option.map fst (Cmarkit.Link_definition.dest definition)
  | Some _ | None -> None

let rec inlines defs style (i : Inline.t) =
  let into style = inlines defs style in
  match i with
  | Inline.Inlines (all, _) -> List.concat_map (into style) all
  | Inline.Text (text, _) -> [ Words (style, text) ]
  | Inline.Strong_emphasis (e, _) ->
      into { style with bold = true } (Inline.Emphasis.inline e)
  | Inline.Emphasis (e, _) ->
      into { style with italic = true } (Inline.Emphasis.inline e)
  | Inline.Ext_strikethrough (s, _) ->
      into { style with struck = true } (Inline.Strikethrough.inline s)
  | Inline.Code_span (code, _) ->
      [ Words ({ style with code = true }, Inline.Code_span.code code) ]
  | Inline.Ext_math_span (math, _) ->
      [
        Words
          ({ style with italic = true }, Tex.to_text (Inline.Math_span.tex math));
      ]
  | Inline.Autolink (link, _) ->
      let shown = fst (Inline.Autolink.link link) in
      let address =
        if Inline.Autolink.is_email link then "mailto:" ^ shown else shown
      in
      [ Words ({ style with link = Some address }, shown) ]
  (* A picture is what its description says: nothing here is fetched. *)
  | Inline.Link (link, _) | Inline.Image (link, _) ->
      into { style with link = destination defs link } (Inline.Link.text link)
  | Inline.Break (break, _) -> (
      match Inline.Break.type' break with
      | `Hard -> [ Break ]
      | `Soft -> [ Words (style, " ") ])
  (* HTML is not shown, but for the one tag Markdown has no way to say. *)
  | Inline.Raw_html (lines, _) ->
      let tag =
        String.concat "" (List.map Cmarkit.Block_line.tight_to_string lines)
      in
      if String.starts_with ~prefix:"<br" (String.lowercase_ascii tag) then
        [ Break ]
      else []
  | _ -> []

let lines_text lines =
  String.concat "\n" (List.map Cmarkit.Block_line.to_string lines)

let rec blocks defs (b : Block.t) =
  match b with
  | Block.Blocks (all, _) -> List.concat_map (blocks defs) all
  | Block.Heading (heading, _) ->
      [
        Heading
          ( Block.Heading.level heading,
            inlines defs plain (Block.Heading.inline heading) );
      ]
  | Block.Paragraph (paragraph, _) ->
      [ Paragraph (inlines defs plain (Block.Paragraph.inline paragraph)) ]
  | Block.Code_block (code, _) ->
      [ Code (lines_text (Block.Code_block.code code)) ]
  | Block.Ext_math_block (code, _) ->
      [
        Paragraph
          [
            Words
              ( { plain with italic = true },
                Tex.to_text (lines_text (Block.Code_block.code code)) );
          ];
      ]
  | Block.Html_block (lines, _) -> [ Code (lines_text lines) ]
  | Block.Block_quote (quote, _) ->
      [ Quote (blocks defs (Block.Block_quote.block quote)) ]
  | Block.List (list, _) ->
      let kind = Block.List'.type' list in
      let items =
        List.mapi
          (fun place (item, _) ->
            let mark =
              match (Block.List_item.ext_task_marker item, kind) with
              | Some (mark, _), _ -> (
                  match Block.List_item.task_status_of_task_marker mark with
                  | `Checked -> Task true
                  | `Unchecked | `Cancelled | `Other _ -> Task false)
              | None, `Unordered _ -> Bullet
              | None, `Ordered (first, _) -> Number (first + place)
            in
            { mark; blocks = blocks defs (Block.List_item.block item) })
          (Block.List'.items list)
      in
      (* A list with nothing in it is text that only looked like one, as a
         year with a full stop after it does. *)
      if List.for_all (fun item -> List.is_empty item.blocks) items then
        List.mapi
          (fun place _ ->
            let written =
              match kind with
              | `Unordered marker -> String.make 1 marker
              | `Ordered (first, delimiter) ->
                  Printf.sprintf "%d%c" (first + place) delimiter
            in
            Paragraph [ Words (plain, written) ])
          items
      else [ List items ]
  | Block.Ext_table (table, _) ->
      let columns = Block.Table.col_count table in
      (* A row may be short of cells. *)
      let padded empty cells =
        List.init columns (fun i ->
            Option.value (List.nth_opt cells i) ~default:empty)
      in
      let cells row =
        padded [] (List.map (fun (cell, _) -> inlines defs plain cell) row)
      in
      let rows = List.map (fun ((row, _), _) -> row) (Block.Table.rows table) in
      let aligns =
        Option.value ~default:[]
          (List.find_map
             (function
               | `Sep seps ->
                   Some
                     (List.map
                        (fun ((align, _), _) ->
                          match align with
                          | Some `Right -> Right
                          | Some `Center -> Center
                          | Some `Left | None -> Left)
                        seps)
               | `Header _ | `Data _ -> None)
             rows)
      in
      [
        Table
          {
            aligns = padded Left aligns;
            heads =
              Option.value ~default:[]
                (List.find_map
                   (function
                     | `Header row -> Some (cells row)
                     | `Sep _ | `Data _ -> None)
                   rows);
            rows =
              List.filter_map
                (function
                  | `Data row -> Some (cells row) | `Sep _ | `Header _ -> None)
                rows;
          };
      ]
  | Block.Thematic_break _ -> [ Rule ]
  | Block.Ext_footnote_definition (note, _) -> (
      let label =
        Words (plain, Cmarkit.Label.key (Block.Footnote.label note) ^ " ")
      in
      match blocks defs (Block.Footnote.block note) with
      | Paragraph words :: rest -> Paragraph (label :: words) :: rest
      | rest -> Paragraph [ label ] :: rest)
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

let of_string text =
  let doc = Cmarkit.Doc.of_string ~strict:false (dollared text) in
  blocks (Cmarkit.Doc.defs doc) (Cmarkit.Doc.block doc)
