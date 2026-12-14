let split s =
  let length = String.length s in
  let rec whole_until i =
    if i >= length then length
    else
      let decode = String.get_utf_8_uchar s i in
      let n = Uchar.utf_decode_length decode in
      if Uchar.utf_decode_is_valid decode || i + n < length then
        whole_until (i + n)
      else i
  in
  let i = whole_until 0 in
  (String.sub s 0 i, String.sub s i (length - i))
