(* The program: Boffin, the window that chats with a model, on this
   computer. *)

open Guitype

(* The program's file, whose icon it wears: Deskbar starts it by a link in its
   menu, which has none. *)
let program = Unix.realpath Sys.executable_name

let engine : Engine.t Boffin_screens.Main_window.engine =
  {
    load =
      (fun tuning path ->
        Engine.load ~temperature:tuning.temperature
          ~context_tokens:tuning.context path);
    respond = Engine.respond;
    stop = Engine.stop;
    unload = Engine.unload;
  }

let () =
  let home = Option.value (Sys.getenv_opt "HOME") ~default:"/boot/home" in
  let folder = Filename.concat home "config/non-packaged/data/Boffin/models" in
  let chats_folder = Filename.concat home "config/settings/Boffin/Chats" in
  let tz_offset_s =
    Option.value (Ptime_clock.current_tz_offset_s ()) ~default:0
  in
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let about =
    {
      App.name = "Boffin";
      version = Version.number;
      description =
        "Talk with a language model that runs on this computer, offline.\n\n\
         Its models are run by llama.cpp, \u{a9} the ggml authors, under the \
         MIT licence.";
      maker = "Sente";
      since = 2026;
    }
  in
  let mono_clock = Eio.Stdenv.mono_clock env in
  let web =
    Guitype_web.create ~sw ~net:(Eio.Stdenv.net env) ~mono_clock ~about
  in
  App.main ~id:"application/x-vnd.sente-boffin" ~about
    (Boffin_screens.Main_window.make ~mono_clock ~engine
       ~chats:
         {
           read_all = (fun () -> Chats.read_all chats_folder);
           write = Chats.write chats_folder;
           remove = Chats.remove chats_folder;
         }
       ~outside:
         {
           install = Models.install ~download:(Guitype_web.download web);
           open_url = Program.open_url;
           copy = Clipboard.copy;
         }
       ~folder ~icon:program ~now:Ptime_clock.now ~tz_offset_s)
