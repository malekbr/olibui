open! Core

module Control = struct
  type 'a t

  external ui_control_destroy : _ t -> unit = "caml_ui_control_destroy" [@@noalloc]
  external ui_control_toplevel : _ t -> bool = "caml_ui_control_toplevel" [@@noalloc]
  external ui_control_visible : _ t -> bool = "caml_ui_control_visible" [@@noalloc]
  external ui_control_show : _ t -> unit = "caml_ui_control_show" [@@noalloc]
  external ui_control_hide : _ t -> unit = "caml_ui_control_hide" [@@noalloc]
  external ui_control_enabled : _ t -> bool = "caml_ui_control_enabled" [@@noalloc]
  external ui_control_enable : _ t -> unit = "caml_ui_control_enable" [@@noalloc]
  external ui_control_disable : _ t -> unit = "caml_ui_control_disable" [@@noalloc]

  external ui_control_enabled_to_user
    :  _ t
    -> bool
    = "caml_ui_control_enabled_to_user"
  [@@noalloc]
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

  external ui_window_title : t -> string = "caml_ui_window_title"
  external ui_window_set_title : t -> string -> unit = "caml_ui_window_set_title" [@@noalloc]
  external ui_window_position : t -> int * int = "caml_ui_window_position"
  external ui_window_set_position : t -> int -> int -> unit = "caml_ui_window_set_position" [@@noalloc]
  external ui_window_content_size : t -> int * int = "caml_ui_window_content_size"

  external ui_window_set_content_size
    :  t
    -> int
    -> int
    -> unit
    = "caml_ui_window_set_content_size"
  [@@noalloc]

  external ui_window_fullscreen : t -> bool = "caml_ui_window_fullscreen" [@@noalloc]
  external ui_window_set_fullscreen : t -> bool -> unit = "caml_ui_window_set_fullscreen" [@@noalloc]
  external ui_window_focused : t -> bool = "caml_ui_window_focused" [@@noalloc]
  external ui_window_borderless : t -> bool = "caml_ui_window_borderless" [@@noalloc]
  external ui_window_set_borderless : t -> bool -> unit = "caml_ui_window_set_borderless" [@@noalloc]
  external ui_window_set_child : t -> _ Control.t -> unit = "caml_ui_window_set_child" [@@noalloc]
  external ui_window_margined : t -> bool = "caml_ui_window_margined" [@@noalloc]
  external ui_window_set_margined : t -> bool -> unit = "caml_ui_window_set_margined" [@@noalloc]
  external ui_window_resizeable : t -> bool = "caml_ui_window_resizeable" [@@noalloc]
  external ui_window_set_resizeable : t -> bool -> unit = "caml_ui_window_set_resizeable" [@@noalloc]

  external ui_window_on_closing
    :  t
    -> (unit -> bool)
    -> unit
    = "caml_ui_window_on_closing"
end

module Button = struct
  type t = [ `Button ] Control.t

  external ui_new_button : text:string -> t or_null = "caml_ui_new_button"
  external ui_button_text : t -> string = "caml_ui_button_text"
  external ui_button_set_text : t -> string -> unit = "caml_ui_button_set_text" [@@noalloc]
  external ui_button_on_clicked : t -> (unit -> unit) -> unit = "caml_ui_button_on_clicked"
end

module Box = struct
  type t = [ `Box ] Control.t

  external ui_new_horizontal_box : unit -> t or_null = "caml_ui_new_horizontal_box"
  external ui_new_vertical_box : unit -> t or_null = "caml_ui_new_vertical_box"
  external ui_box_append : t -> _ Control.t -> bool -> unit = "caml_ui_box_append" [@@noalloc]
  external ui_box_num_children : t -> int = "caml_ui_box_num_children" [@@noalloc]
  external ui_box_delete : t -> int -> unit = "caml_ui_box_delete" [@@noalloc]
  external ui_box_padded : t -> bool = "caml_ui_box_padded" [@@noalloc]
  external ui_box_set_padded : t -> bool -> unit = "caml_ui_box_set_padded" [@@noalloc]
end

module Checkbox = struct
  type t = [ `Checkbox ] Control.t

  external ui_new_checkbox : text:string -> t or_null = "caml_ui_new_checkbox"
  external ui_checkbox_text : t -> string = "caml_ui_checkbox_text"
  external ui_checkbox_set_text : t -> string -> unit = "caml_ui_checkbox_set_text" [@@noalloc]
  external ui_checkbox_on_toggled : t -> (unit -> unit) -> unit = "caml_ui_checkbox_on_toggled"
  external ui_checkbox_checked : t -> bool = "caml_ui_checkbox_checked" [@@noalloc]
  external ui_checkbox_set_checked : t -> bool -> unit = "caml_ui_checkbox_set_checked" [@@noalloc]
end

module Entry = struct
  type t = [ `Entry ] Control.t

  external ui_new_entry : unit -> t or_null = "caml_ui_new_entry"
  external ui_new_password_entry : unit -> t or_null = "caml_ui_new_password_entry"
  external ui_new_search_entry : unit -> t or_null = "caml_ui_new_search_entry"
  external ui_entry_text : t -> string = "caml_ui_entry_text"
  external ui_entry_set_text : t -> string -> unit = "caml_ui_entry_set_text" [@@noalloc]
  external ui_entry_on_changed : t -> (unit -> unit) -> unit = "caml_ui_entry_on_changed"
  external ui_entry_read_only : t -> bool = "caml_ui_entry_read_only" [@@noalloc]
  external ui_entry_set_read_only : t -> bool -> unit = "caml_ui_entry_set_read_only" [@@noalloc]
end

module Label = struct
  type t = [ `Label ] Control.t

  external ui_new_label : text:string -> t or_null = "caml_ui_new_label"
  external ui_label_text : t -> string = "caml_ui_label_text"
  external ui_label_set_text : t -> string -> unit = "caml_ui_label_set_text" [@@noalloc]
end

module Tab = struct
  type t = [ `Tab ] Control.t

  external ui_new_tab : unit -> t or_null = "caml_ui_new_tab"
  external ui_tab_selected : t -> int = "caml_ui_tab_selected" [@@noalloc]
  external ui_tab_set_selected : t -> int -> unit = "caml_ui_tab_set_selected" [@@noalloc]
  external ui_tab_on_selected : t -> (unit -> unit) -> unit = "caml_ui_tab_on_selected"
  external ui_tab_append : t -> string -> _ Control.t -> unit = "caml_ui_tab_append" [@@noalloc]

  external ui_tab_insert_at
    :  t
    -> string
    -> int
    -> _ Control.t
    -> unit
    = "caml_ui_tab_insert_at"
  [@@noalloc]

  external ui_tab_delete : t -> int -> unit = "caml_ui_tab_delete" [@@noalloc]
  external ui_tab_num_pages : t -> int = "caml_ui_tab_num_pages" [@@noalloc]
  external ui_tab_margined : t -> int -> bool = "caml_ui_tab_margined" [@@noalloc]
  external ui_tab_set_margined : t -> int -> bool -> unit = "caml_ui_tab_set_margined" [@@noalloc]
end

module Group = struct
  type t = [ `Group ] Control.t

  external ui_new_group : title:string -> t or_null = "caml_ui_new_group"
  external ui_group_title : t -> string = "caml_ui_group_title"
  external ui_group_set_title : t -> string -> unit = "caml_ui_group_set_title" [@@noalloc]
  external ui_group_set_child : t -> _ Control.t -> unit = "caml_ui_group_set_child" [@@noalloc]
  external ui_group_margined : t -> bool = "caml_ui_group_margined" [@@noalloc]
  external ui_group_set_margined : t -> bool -> unit = "caml_ui_group_set_margined" [@@noalloc]
end

module Spinbox = struct
  type t = [ `Spinbox ] Control.t

  external ui_new_spinbox : min:int -> max:int -> t or_null = "caml_ui_new_spinbox"
  external ui_spinbox_value : t -> int = "caml_ui_spinbox_value" [@@noalloc]
  external ui_spinbox_set_value : t -> int -> unit = "caml_ui_spinbox_set_value" [@@noalloc]
  external ui_spinbox_on_changed : t -> (unit -> unit) -> unit = "caml_ui_spinbox_on_changed"
end

module Slider = struct
  type t = [ `Slider ] Control.t

  external ui_new_slider : min:int -> max:int -> t or_null = "caml_ui_new_slider"
  external ui_slider_value : t -> int = "caml_ui_slider_value" [@@noalloc]
  external ui_slider_set_value : t -> int -> unit = "caml_ui_slider_set_value" [@@noalloc]
  external ui_slider_has_tool_tip : t -> bool = "caml_ui_slider_has_tool_tip" [@@noalloc]
  external ui_slider_set_has_tool_tip : t -> bool -> unit = "caml_ui_slider_set_has_tool_tip" [@@noalloc]
  external ui_slider_on_changed : t -> (unit -> unit) -> unit = "caml_ui_slider_on_changed"
  external ui_slider_on_released : t -> (unit -> unit) -> unit = "caml_ui_slider_on_released"
  external ui_slider_set_range : t -> min:int -> max:int -> unit = "caml_ui_slider_set_range" [@@noalloc]
end

module Progress_bar = struct
  type t = [ `Progress_bar ] Control.t

  external ui_new_progress_bar : unit -> t or_null = "caml_ui_new_progress_bar"
  external ui_progress_bar_value : t -> int = "caml_ui_progress_bar_value" [@@noalloc]
  external ui_progress_bar_set_value : t -> int -> unit = "caml_ui_progress_bar_set_value" [@@noalloc]
end

module Separator = struct
  type t = [ `Separator ] Control.t

  external ui_new_horizontal_separator : unit -> t or_null = "caml_ui_new_horizontal_separator"
  external ui_new_vertical_separator : unit -> t or_null = "caml_ui_new_vertical_separator"
end

module Combobox = struct
  type t = [ `Combobox ] Control.t

  external ui_new_combobox : unit -> t or_null = "caml_ui_new_combobox"
  external ui_combobox_append : t -> string -> unit = "caml_ui_combobox_append" [@@noalloc]
  external ui_combobox_insert_at : t -> int -> string -> unit = "caml_ui_combobox_insert_at" [@@noalloc]
  external ui_combobox_delete : t -> int -> unit = "caml_ui_combobox_delete" [@@noalloc]
  external ui_combobox_clear : t -> unit = "caml_ui_combobox_clear" [@@noalloc]
  external ui_combobox_num_items : t -> int = "caml_ui_combobox_num_items" [@@noalloc]
  external ui_combobox_selected : t -> int = "caml_ui_combobox_selected" [@@noalloc]
  external ui_combobox_set_selected : t -> int -> unit = "caml_ui_combobox_set_selected" [@@noalloc]
  external ui_combobox_on_selected : t -> (unit -> unit) -> unit = "caml_ui_combobox_on_selected"
end

module Editable_combobox = struct
  type t = [ `Editable_combobox ] Control.t

  external ui_new_editable_combobox : unit -> t or_null = "caml_ui_new_editable_combobox"
  external ui_editable_combobox_append : t -> string -> unit = "caml_ui_editable_combobox_append" [@@noalloc]
  external ui_editable_combobox_text : t -> string = "caml_ui_editable_combobox_text"
  external ui_editable_combobox_set_text : t -> string -> unit = "caml_ui_editable_combobox_set_text" [@@noalloc]

  external ui_editable_combobox_on_changed
    :  t
    -> (unit -> unit)
    -> unit
    = "caml_ui_editable_combobox_on_changed"
end

module Radio_buttons = struct
  type t = [ `Radio_buttons ] Control.t

  external ui_new_radio_buttons : unit -> t or_null = "caml_ui_new_radio_buttons"
  external ui_radio_buttons_append : t -> string -> unit = "caml_ui_radio_buttons_append" [@@noalloc]
  external ui_radio_buttons_selected : t -> int = "caml_ui_radio_buttons_selected" [@@noalloc]
  external ui_radio_buttons_set_selected : t -> int -> unit = "caml_ui_radio_buttons_set_selected" [@@noalloc]
  external ui_radio_buttons_on_selected : t -> (unit -> unit) -> unit = "caml_ui_radio_buttons_on_selected"
end

module Date_time_picker = struct
  type t = [ `Date_time_picker ] Control.t
  type tm = int * int * int * int * int * int * int * int * int

  external ui_new_date_time_picker : unit -> t or_null = "caml_ui_new_date_time_picker"
  external ui_new_date_picker : unit -> t or_null = "caml_ui_new_date_picker"
  external ui_new_time_picker : unit -> t or_null = "caml_ui_new_time_picker"
  external ui_date_time_picker_time : t -> tm = "caml_ui_date_time_picker_time"
  external ui_date_time_picker_set_time : t -> tm -> unit = "caml_ui_date_time_picker_set_time" [@@noalloc]

  external ui_date_time_picker_on_changed
    :  t
    -> (unit -> unit)
    -> unit
    = "caml_ui_date_time_picker_on_changed"
end

module Multiline_entry = struct
  type t = [ `Multiline_entry ] Control.t

  external ui_new_multiline_entry : unit -> t or_null = "caml_ui_new_multiline_entry"

  external ui_new_non_wrapping_multiline_entry
    :  unit
    -> t or_null
    = "caml_ui_new_non_wrapping_multiline_entry"

  external ui_multiline_entry_text : t -> string = "caml_ui_multiline_entry_text"
  external ui_multiline_entry_set_text : t -> string -> unit = "caml_ui_multiline_entry_set_text" [@@noalloc]
  external ui_multiline_entry_append : t -> string -> unit = "caml_ui_multiline_entry_append" [@@noalloc]
  external ui_multiline_entry_on_changed : t -> (unit -> unit) -> unit = "caml_ui_multiline_entry_on_changed"
  external ui_multiline_entry_read_only : t -> bool = "caml_ui_multiline_entry_read_only" [@@noalloc]
  external ui_multiline_entry_set_read_only : t -> bool -> unit = "caml_ui_multiline_entry_set_read_only" [@@noalloc]
end

module Font_button = struct
  type t = [ `Font_button ] Control.t
  type font = string * float * int * int * int

  external ui_new_font_button : unit -> t or_null = "caml_ui_new_font_button"
  external ui_font_button_font : t -> font = "caml_ui_font_button_font"
  external ui_font_button_on_changed : t -> (unit -> unit) -> unit = "caml_ui_font_button_on_changed"
end

module Color_button = struct
  type t = [ `Color_button ] Control.t
  type color = float * float * float * float

  external ui_new_color_button : unit -> t or_null = "caml_ui_new_color_button"
  external ui_color_button_color : t -> color = "caml_ui_color_button_color"

  external ui_color_button_set_color
    :  t
    -> float
    -> float
    -> float
    -> float
    -> unit
    = "caml_ui_color_button_set_color"
  [@@noalloc]

  external ui_color_button_on_changed : t -> (unit -> unit) -> unit = "caml_ui_color_button_on_changed"
end

module Form = struct
  type t = [ `Form ] Control.t

  external ui_new_form : unit -> t or_null = "caml_ui_new_form"
  external ui_form_append : t -> string -> _ Control.t -> bool -> unit = "caml_ui_form_append" [@@noalloc]
  external ui_form_num_children : t -> int = "caml_ui_form_num_children" [@@noalloc]
  external ui_form_delete : t -> int -> unit = "caml_ui_form_delete" [@@noalloc]
  external ui_form_padded : t -> bool = "caml_ui_form_padded" [@@noalloc]
  external ui_form_set_padded : t -> bool -> unit = "caml_ui_form_set_padded" [@@noalloc]
end

module Grid = struct
  type t = [ `Grid ] Control.t
  type align = int
  type at = int
  type append_params = int * int * int * int * bool * align * bool * align
  type insert_params = at * int * int * bool * align * bool * align

  external ui_new_grid : unit -> t or_null = "caml_ui_new_grid"
  external ui_grid_append : t -> _ Control.t -> append_params -> unit = "caml_ui_grid_append" [@@noalloc]

  external ui_grid_insert_at
    :  t
    -> _ Control.t
    -> _ Control.t
    -> insert_params
    -> unit
    = "caml_ui_grid_insert_at"
  [@@noalloc]

  external ui_grid_padded : t -> bool = "caml_ui_grid_padded" [@@noalloc]
  external ui_grid_set_padded : t -> bool -> unit = "caml_ui_grid_set_padded" [@@noalloc]
end

module Menu = struct
  type t
  type item

  external ui_new_menu : name:string -> t or_null = "caml_ui_new_menu"
  external ui_menu_append_item : t -> string -> item or_null = "caml_ui_menu_append_item"
  external ui_menu_append_check_item : t -> string -> item or_null = "caml_ui_menu_append_check_item"
  external ui_menu_append_quit_item : t -> item or_null = "caml_ui_menu_append_quit_item"

  external ui_menu_append_preferences_item
    :  t
    -> item or_null
    = "caml_ui_menu_append_preferences_item"

  external ui_menu_append_about_item : t -> item or_null = "caml_ui_menu_append_about_item"
  external ui_menu_append_separator : t -> unit = "caml_ui_menu_append_separator" [@@noalloc]
  external ui_menu_item_enable : item -> unit = "caml_ui_menu_item_enable" [@@noalloc]
  external ui_menu_item_disable : item -> unit = "caml_ui_menu_item_disable" [@@noalloc]
  external ui_menu_item_on_clicked : item -> (unit -> unit) -> unit = "caml_ui_menu_item_on_clicked"
  external ui_menu_item_checked : item -> bool = "caml_ui_menu_item_checked" [@@noalloc]
  external ui_menu_item_set_checked : item -> bool -> unit = "caml_ui_menu_item_set_checked" [@@noalloc]
end

external ui_init : size:Nativeint.t -> string or_null = "caml_ui_init"
external ui_uninit : unit -> unit = "uiUninit"
external ui_main : unit -> unit = "uiMain"
external ui_main_steps : unit -> unit = "uiMainSteps"
external ui_main_step : wait:bool -> bool = "caml_ui_main_step" [@@noalloc]
external ui_quit : unit -> unit = "uiQuit"
external ui_queue_main : (unit -> unit) -> unit = "caml_ui_queue_main"
external ui_timer : milliseconds:int -> (unit -> bool) -> unit = "caml_ui_timer"
external ui_on_should_quit : (unit -> bool) -> unit = "caml_ui_on_should_quit"
external ui_open_file : Window.t -> string or_null = "caml_ui_open_file"
external ui_open_folder : Window.t -> string or_null = "caml_ui_open_folder"
external ui_save_file : Window.t -> string or_null = "caml_ui_save_file"
external ui_msg_box : Window.t -> title:string -> description:string -> unit = "caml_ui_msg_box" [@@noalloc]
external ui_msg_box_error : Window.t -> title:string -> description:string -> unit = "caml_ui_msg_box_error" [@@noalloc]
