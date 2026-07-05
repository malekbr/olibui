open! Core
open! Libui_ng

let () =
  let open Libui_ng.Bindings in
  ui_init ~size:0n |> Or_null.iter ~f:failwith;
  let window =
    Window.ui_new_window ~title:"Test" ~width:640 ~height:480 ~has_menubar:false
    |> Or_null.value_exn
  in
  Window.ui_window_on_closing window (fun () ->
    ui_quit ();
    true);
  Control.ui_control_show window;
  ui_main ()
;;
