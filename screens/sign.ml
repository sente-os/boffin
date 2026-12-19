module Drawing = Guitype.Drawing

type t = hovered:bool -> Drawing.size -> unit Drawing.t list

let drawn color lines ({ width; height; em; _ } : Drawing.size) =
  let side = em *. 0.95 in
  let at (x, y) : Drawing.point =
    {
      x = (width /. 2.) +. ((x -. 0.5) *. side);
      y = (height /. 2.) +. ((y -. 0.5) *. side);
    }
  in
  let line : _ -> Drawing.path = function
    | [] -> []
    | first :: rest ->
        Move_to (at first) :: List.map (fun p -> Drawing.Line_to (at p)) rest
  in
  [ Drawing.stroke color ~width:(em /. 9.) (List.concat_map line lines) ]

let download ~hovered:_ =
  drawn Link
    [
      [ (0.5, 0.08); (0.5, 0.64) ];
      [ (0.25, 0.41); (0.5, 0.66); (0.75, 0.41) ];
      [ (0.12, 0.92); (0.88, 0.92) ];
    ]

let remove ~hovered =
  drawn
    (Faded (Document_text, if hovered then 0.8 else 0.35))
    [
      [ (0.1, 0.22); (0.9, 0.22) ];
      [ (0.36, 0.2); (0.36, 0.06); (0.64, 0.06); (0.64, 0.2) ];
      [ (0.2, 0.24); (0.26, 0.94); (0.74, 0.94); (0.8, 0.24) ];
    ]
