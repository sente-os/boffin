type t = |
type token = int

let available = false
let init () = ()
let load _ ~context_tokens:_ ~threads:_ ~temperature:_ ~seed:_ = None
let unload (t : t) = match t with _ -> .
let format (t : t) ~roles:_ ~contents:_ = match t with _ -> .
let tokenize (t : t) _ = match t with _ -> .
let context_size (t : t) = match t with _ -> .
let used (t : t) = match t with _ -> .
let clear (t : t) = match t with _ -> .
let stop (t : t) = match t with _ -> .
let decode (t : t) _ = match t with _ -> .
let sample (t : t) = match t with _ -> .
let is_end (t : t) _ = match t with _ -> .
let piece (t : t) _ = match t with _ -> .
