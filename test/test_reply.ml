module Reply = Engine.Reply

let reply =
  Alcotest.testable
    (fun f -> function
      | Reply.Answer a -> Format.fprintf f "Answer %S" a
      | Thinking t -> Format.fprintf f "Thinking %S" t
      | Thought { thinking; answer } ->
          Format.fprintf f "Thought %S %S" thinking answer)
    (fun a b ->
      match (a, b) with
      | Reply.Answer a, Reply.Answer b -> String.equal a b
      | Thinking a, Thinking b -> String.equal a b
      | Thought a, Thought b ->
          String.equal a.thinking b.thinking && String.equal a.answer b.answer
      | (Answer _ | Thinking _ | Thought _), _ -> false)

let cases =
  [
    ("nothing yet", "", Reply.Answer "");
    ("an answer", "Hello!", Answer "Hello!");
    ("the start of the tag", "<thi", Thinking "");
    ("thinking", "<think>\nLet me see", Thinking "Let me see");
    ( "thought and answered",
      "<think>\nHmm.\n</think>\n\nHello!",
      Thought { thinking = "Hmm."; answer = "Hello!" } );
    ( "no thinking at all",
      "<think>\n\n</think>\n\nReady.",
      Thought { thinking = ""; answer = "Ready." } );
    ("a tag inside an answer", "Use <think> tags", Answer "Use <think> tags");
  ]

let () =
  Alcotest.run "reply"
    [
      ( "of_text",
        List.map
          (fun (name, text, expected) ->
            Alcotest.test_case name `Quick (fun () ->
                Alcotest.check reply name expected (Reply.of_text text)))
          cases );
    ]
