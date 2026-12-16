type t = { reply : Buffer.t; mutable sent : int }

let create () = { reply = Buffer.create 256; sent = 0 }

let add t text =
  Buffer.add_string t.reply text;
  match Engine.Reply.of_text (Buffer.contents t.reply) with
  | Thinking _ -> ""
  | Answer answer | Thought { answer; _ } ->
      let length = String.length answer in
      if length <= t.sent then ""
      else
        let added = String.sub answer t.sent (length - t.sent) in
        t.sent <- length;
        added
