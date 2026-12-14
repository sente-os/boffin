type failure =
  | Unsupported
  | Unreadable
  | Unloaded
  | No_chat_format
  | Context_full
  | Decoding of int

type error = [ `Model of failure ]

let error_to_string (`Model failure) =
  match failure with
  | Unsupported -> "llama.cpp is not built for this system."
  | Unreadable -> "The model could not be loaded."
  | Unloaded -> "The model was unloaded."
  | No_chat_format -> "The model names no chat format llama.cpp knows."
  | Context_full -> "The conversation is longer than the model can hold."
  | Decoding status -> Printf.sprintf "llama.cpp failed, with status %d." status

module Utf8 = Utf8
module Reply = Reply

type t = { mutable model : Llama.t option }

(* llama.cpp's own value for "a new seed each time". *)
let random_seed = 0xFFFF_FFFF
let initialised = Atomic.make false

let load ?(context_tokens = 4096)
    ?(threads = Domain.recommended_domain_count ()) ?(temperature = 0.7)
    ?(seed = random_seed) path =
  if not Llama.available then Error (`Model Unsupported)
  else begin
    if not (Atomic.exchange initialised true) then Llama.init ();
    match
      Eio_unix.run_in_systhread ~label:"brain.load" (fun () ->
          Llama.load path ~context_tokens ~threads ~temperature ~seed)
    with
    | Some model -> Ok { model = Some model }
    | None -> Error (`Model Unreadable)
  end

let unload t =
  match t.model with
  | Some model ->
      t.model <- None;
      Llama.unload model
  | None -> ()

type role = System | User | Assistant
type message = { role : role; text : string }

let role_name = function
  | System -> "system"
  | User -> "user"
  | Assistant -> "assistant"

let respond t messages ~on_text =
  match t.model with
  | None -> Error (`Model Unloaded)
  | Some model -> (
      let roles =
        Array.of_list (List.map (fun m -> role_name m.role) messages)
      in
      let contents = Array.of_list (List.map (fun m -> m.text) messages) in
      match Llama.format model ~roles ~contents with
      | None -> Error (`Model No_chat_format)
      | Some prompt ->
          Llama.clear model;
          let emit text = if String.length text > 0 then on_text text in
          let rec next tokens pending =
            if Llama.used model + Array.length tokens > Llama.context_size model
            then Error (`Model Context_full)
            else
              let status =
                Eio_unix.run_in_systhread ~label:"brain.decode" (fun () ->
                    Llama.decode model tokens)
              in
              if status <> 0 then Error (`Model (Decoding status))
              else
                let token =
                  Eio_unix.run_in_systhread ~label:"brain.sample" (fun () ->
                      Llama.sample model)
                in
                if Llama.is_end model token then begin
                  emit pending;
                  Ok ()
                end
                else
                  let whole, rest =
                    Utf8.split (pending ^ Llama.piece model token)
                  in
                  emit whole;
                  next [| token |] rest
          in
          next (Llama.tokenize model prompt) "")
