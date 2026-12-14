let split = Alcotest.(pair string string)

let cases =
  [
    ("empty", "", ("", ""));
    ("ascii", "abc", ("abc", ""));
    ("a whole character", "caf\xc3\xa9", ("caf\xc3\xa9", ""));
    ("a character cut after one byte", "caf\xc3", ("caf", "\xc3"));
    ("a euro cut after two bytes", "5 \xe2\x82", ("5 ", "\xe2\x82"));
    ("an emoji cut after three bytes", "\xf0\x9f\x98", ("", "\xf0\x9f\x98"));
    ("no UTF-8 inside", "a\xffb", ("a\xffb", ""));
    ("no UTF-8 at the end", "a\xff", ("a", "\xff"));
  ]

let test_case (name, input, expected) =
  Alcotest.test_case name `Quick (fun () ->
      Alcotest.check split name expected (Engine.Utf8.split input))

let rejoins =
  QCheck.Test.make ~name:"whole and rest make the input" ~count:1000
    QCheck.string (fun s ->
      let whole, rest = Engine.Utf8.split s in
      String.equal (whole ^ rest) s)

let rest_is_short =
  QCheck.Test.make ~name:"the rest is at most three bytes" ~count:1000
    QCheck.string (fun s ->
      let _whole, rest = Engine.Utf8.split s in
      String.length rest <= 3)

let pieces_rejoin =
  QCheck.Test.make ~name:"UTF-8 cut anywhere comes out whole" ~count:500
    QCheck.nat_small (fun cut ->
      let text = "na\xc3\xafve caf\xc3\xa9 \xe2\x82\xac5 \xf0\x9f\x98\x80" in
      let cut = cut mod (String.length text + 1) in
      let first = String.sub text 0 cut in
      let second = String.sub text cut (String.length text - cut) in
      let whole, rest = Engine.Utf8.split first in
      let whole', rest' = Engine.Utf8.split (rest ^ second) in
      String.is_valid_utf_8 whole
      && String.equal (whole ^ whole') text
      && String.equal rest' "")

let () =
  Alcotest.run "utf8"
    [
      ("split", List.map test_case cases);
      ( "properties",
        List.map QCheck_alcotest.to_alcotest
          [ rejoins; rest_is_short; pieces_rejoin ] );
    ]
