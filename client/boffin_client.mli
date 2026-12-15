(** The Boffin Kit's client: how a program asks the model on this computer, by
    messages to the Boffin Kit's service, which answers every program from one
    model. A program never names the model, nor builds the messages itself.

    {[
    let boffin = Boffin_client.connect () in
    let session =
      Boffin_client.Session.create boffin ~instructions:"Be brief."
    in
    App.fork (fun () ->
        match
          Boffin_client.Session.respond session "Which day is it?"
            ~on_text:print_string
        with
        | Ok _answer -> ()
        | Error e -> prerr_endline (Boffin_client.error_to_string e))
    ]} *)

type role = Protocol.role = System | User | Assistant
type message = Protocol.message = { role : role; text : string }

type error = [ `Boffin of string ]
(** The service did not answer: it could not be reached, or it says why, as when
    no model is installed. *)

val error_to_string : error -> string
(** The error, in a sentence. *)

type t
(** The program's connection to the service. *)

val connect : unit -> t
(** Hears the service's answers until its owner is disposed: one for the
    program, made where its windows are, inside {!Guitype.App.run}, beside the
    program's own {!Guitype.Program.on_message}.

    @raise Invalid_argument outside {!Guitype.App.run}. *)

(** A conversation with the model. *)
module Session : sig
  type client := t
  type t

  val create : client -> ?instructions:string -> unit -> t
  (** A conversation, the model told [instructions] before it, none unless
      given. *)

  val conversation : t -> message list
  (** What was asked and answered so far, oldest first, without the
      instructions. *)

  val respond :
    t -> string -> on_text:(string -> unit) -> (string, [> error ]) result
  (** [respond t prompt ~on_text] asks [prompt] after the conversation so far,
      calls [on_text] with each part of the answer as the model writes it, and
      gives the whole of it, which joins the conversation with [prompt]. It
      waits, so it is called in a fiber, as {!Guitype.App.fork} makes;
      cancelling that fiber stops the answer, and the conversation stays as it
      was. The service starts if it is not running. *)
end

module Protocol = Protocol
(** The messages themselves, which the service reads. *)
