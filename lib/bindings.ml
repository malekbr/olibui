open! Core

module Control = struct
  type 'a t

  external ui_control_show : _ t -> unit = "caml_ui_control_show" [@@noalloc]
end

module Window = struct
  type t = [ `Window ] Control.t

  external ui_new_window
    :  title:string
    -> width:int
    -> height:int
    -> has_menubar:bool
    -> t or_null
    = "caml_ui_new_window"

  external ui_window_on_closing
    :  t
    -> (unit -> bool)
    -> unit
    = "caml_ui_window_on_closing"
end

external ui_init : size:Nativeint.t -> string or_null = "caml_ui_init"
external ui_main : unit -> unit = "uiMain"
external ui_quit : unit -> unit = "uiQuit"
