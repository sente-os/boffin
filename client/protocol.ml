module Message = Guitype.Haiku.Message

let signature = "application/x-vnd.sente-brain-server"

(* Each code is four characters, as a BMessage's is. *)
let ask = "BKas"
let stop = "BKst"
let text = "BKtx"
let done_ = "BKdn"
let failed = "BKfl"
let readiness = "BKrq"
let ready = "BKrd"

type role = System | User | Assistant
type message = { role : role; text : string }

type request =
  | Ask of { id : string; messages : message list }
  | Stop of string
  | Readiness of string

let role_name : role -> string = function
  | System -> "system"
  | User -> "user"
  | Assistant -> "assistant"

let role_of_name : string -> role option = function
  | "system" -> Some System
  | "user" -> Some User
  | "assistant" -> Some Assistant
  | _ -> None

let said { role; text } : string * Message.value =
  ( "message",
    Message.Message [ ("role", String (role_name role)); ("text", String text) ]
  )

let of_request = function
  | Ask { id; messages } ->
      (ask, ("id", Message.String id) :: List.map said messages)
  | Stop id -> (stop, [ ("id", String id) ])
  | Readiness id -> (readiness, [ ("id", String id) ])

let string name fields =
  match Message.find name fields with String s :: _ -> Some s | _ -> None

let message : string * Message.value -> message option = function
  | "message", Message fields -> (
      match
        (Option.bind (string "role" fields) role_of_name, string "text" fields)
      with
      | Some role, Some text -> Some { role; text }
      | _ -> None)
  | _ -> None

let to_request ~what fields =
  match string "id" fields with
  | None -> None
  | Some id ->
      if String.equal what ask then
        match List.filter_map message fields with
        | [] -> None
        | messages -> Some (Ask { id; messages })
      else if String.equal what stop then Some (Stop id)
      else if String.equal what readiness then Some (Readiness id)
      else None

let window_signature = "application/x-vnd.sente-brain"
let carry_on = "BKcn"
let of_conversation messages = (carry_on, List.map (fun m -> said m) messages)

let to_conversation ~what fields =
  if not (String.equal what carry_on) then None
  else
    match List.filter_map message fields with
    | [] -> None
    | messages -> Some messages

type answer =
  | Text of { id : string; text : string }
  | Done of string
  | Failed of { id : string; why : string }
  | Ready of { id : string; ready : bool }

let of_answer = function
  | Text { id; text = t } ->
      (text, [ ("id", Message.String id); ("text", String t) ])
  | Done id -> (done_, [ ("id", String id) ])
  | Failed { id; why } -> (failed, [ ("id", String id); ("why", String why) ])
  | Ready { id; ready = r } -> (ready, [ ("id", String id); ("ready", Bool r) ])

let to_answer ~what fields =
  match string "id" fields with
  | None -> None
  | Some id ->
      if String.equal what text then
        Option.map (fun t -> Text { id; text = t }) (string "text" fields)
      else if String.equal what done_ then Some (Done id)
      else if String.equal what failed then
        Option.map (fun why -> Failed { id; why }) (string "why" fields)
      else if String.equal what ready then
        match Message.find "ready" fields with
        | Bool r :: _ -> Some (Ready { id; ready = r })
        | _ -> None
      else None
