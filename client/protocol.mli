(** The messages programs and the Brain Kit's service send each other, as
    {!Guitype.Program.send} carries them: a program asks, and the service
    answers with the answer's text, a part at a time, then with its end. *)

val signature : string
(** The service's: [application/x-vnd.sente-brain-server]. *)

(** Who said a message. *)
type role = System | User | Assistant

type message = { role : role; text : string }

(** What a program sends the service. *)
type request =
  | Ask of { id : string; messages : message list }
      (** Asks the model to answer the conversation. [id] is the program's own
          name for the request, which each answer carries back. *)
  | Stop of string  (** Stops the request of that id, asked or answering. *)
  | Readiness of string
      (** Asks whether the service can answer: whether it has a model. *)

val of_request : request -> string * Guitype.Haiku.Message.t
(** The request's code and fields. *)

val to_request : what:string -> Guitype.Haiku.Message.t -> request option
(** The request in a message, or [None] if it is none. *)

(** {1 Brain's window} *)

val window_signature : string
(** Brain's: [application/x-vnd.sente-brain]. *)

val of_conversation : message list -> string * Guitype.Haiku.Message.t
(** A conversation to carry on in Brain's window, as a new chat: its code and
    fields. *)

val to_conversation :
  what:string -> Guitype.Haiku.Message.t -> message list option
(** The conversation in a message, or [None] if it is none. *)

(** What the service sends back. *)
type answer =
  | Text of { id : string; text : string }
      (** The next part of the answer, whole characters. *)
  | Done of string  (** The answer is whole, or was stopped. *)
  | Failed of { id : string; why : string }
      (** No answer, for the reason given, in a sentence. *)
  | Ready of { id : string; ready : bool }
      (** Whether the service can answer, to a [Readiness] of that id. *)

val of_answer : answer -> string * Guitype.Haiku.Message.t
val to_answer : what:string -> Guitype.Haiku.Message.t -> answer option
