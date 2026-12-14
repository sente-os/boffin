module Message = Guitype.Haiku.Message

type speaker = Person | Model
type turn = { speaker : speaker; text : string }

type t = {
  id : string;
  title : string;
  started : Ptime.t;
  model : string;
  turns : turn list;
}

(* About as much as a sidebar shows of a title at its usual width. *)
let title_length = 40

let title question =
  let first =
    match String.split_on_char '\n' (String.trim question) with
    | line :: _ -> String.trim line
    | [] -> ""
  in
  if String.length first = 0 then "New chat"
  else if String.length first <= title_length then first
  else
    let cut =
      match String.rindex_from_opt first title_length ' ' with
      | Some i when i > 0 -> i
      | Some _ | None -> title_length
    in
    String.trim (String.sub first 0 cut) ^ "\u{2026}"

let id_of started =
  let (y, m, d), ((h, min, s), _) = Ptime.to_date_time started in
  let ms =
    Float.to_int (Ptime.Span.to_float_s (Ptime.frac_s started) *. 1000.)
  in
  Printf.sprintf "%04d%02d%02d-%02d%02d%02d-%03d" y m d h min s ms

let create ~started ~model ~question =
  { id = id_of started; title = title question; started; model; turns = [] }

type age = Today | Yesterday | Last_week | Last_month | Older

let day ~tz_offset_s instant =
  let date, _ = Ptime.to_date_time ~tz_offset_s instant in
  match Ptime.of_date date with
  | Some midnight -> Ptime.Span.to_int_s (Ptime.to_span midnight)
  | None -> None

let age ~now ~tz_offset_s instant =
  match (day ~tz_offset_s now, day ~tz_offset_s instant) with
  | Some today, Some then_ -> (
      match (today - then_) / 86_400 with
      | days when days <= 0 -> Today
      | 1 -> Yesterday
      | days when days < 7 -> Last_week
      | days when days < 30 -> Last_month
      | _ -> Older)
  | _ -> Older

let age_heading = function
  | Today -> "Today"
  | Yesterday -> "Yesterday"
  | Last_week -> "Previous 7 days"
  | Last_month -> "Previous 30 days"
  | Older -> "Older"

let grouped ~now ~tz_offset_s chats =
  let newest_first =
    List.sort (fun a b -> Ptime.compare b.started a.started) chats
  in
  List.filter_map
    (fun group ->
      match
        List.filter
          (fun chat ->
            match (age ~now ~tz_offset_s chat.started, group) with
            | Today, Today
            | Yesterday, Yesterday
            | Last_week, Last_week
            | Last_month, Last_month
            | Older, Older ->
                true
            | (Today | Yesterday | Last_week | Last_month | Older), _ -> false)
          newest_first
      with
      | [] -> None
      | chats -> Some (group, chats))
    [ Today; Yesterday; Last_week; Last_month; Older ]

type error = [ `Storage of string ]

let error_to_string (`Storage reason) = reason

let to_message chat =
  [
    ("title", Message.String chat.title);
    ( "started",
      Message.Float (Ptime.Span.to_float_s (Ptime.to_span chat.started)) );
    ("model", Message.String chat.model);
  ]
  @ List.map
      (fun turn ->
        ( "turn",
          Message.Message
            [
              ( "speaker",
                Message.String
                  (match turn.speaker with
                  | Person -> "person"
                  | Model -> "model") );
              ("text", Message.String turn.text);
            ] ))
      chat.turns

let string name message =
  match Message.find name message with
  | Message.String s :: _ -> Some s
  | _ -> None

let of_message id message =
  let turn = function
    | Message.Message fields -> (
        match (string "speaker" fields, string "text" fields) with
        | Some "person", Some text -> Some { speaker = Person; text }
        | Some "model", Some text -> Some { speaker = Model; text }
        | _ -> None)
    | _ -> None
  in
  match
    ( string "title" message,
      Message.find "started" message,
      string "model" message )
  with
  | Some title, Message.Float started :: _, Some model -> (
      match Ptime.of_float_s started with
      | Some started ->
          Some
            {
              id;
              title;
              started;
              model;
              turns = List.filter_map turn (Message.find "turn" message);
            }
      | None -> None)
  | _ -> None

let read_all folder =
  match Sys.readdir folder with
  | exception Sys_error _ -> []
  | names ->
      Array.to_list names
      |> List.filter_map (fun id ->
          match Message.read (Filename.concat folder id) with
          | Ok message -> of_message id message
          | Error _ -> None)

let rec make_folder folder =
  if not (Sys.file_exists folder) then begin
    make_folder (Filename.dirname folder);
    match Sys.mkdir folder 0o755 with () -> () | exception Sys_error _ -> ()
  end

let write folder chat =
  make_folder folder;
  match Message.write (Filename.concat folder chat.id) (to_message chat) with
  | Ok () -> Ok ()
  | Error (`Storage reason) -> Error (`Storage reason)

let remove folder chat =
  match Sys.remove (Filename.concat folder chat.id) with
  | () -> Ok ()
  | exception Sys_error reason -> Error (`Storage reason)
