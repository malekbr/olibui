open! Core
open! Libui_ng

let value_exn = Or_null.value_exn

let () =
  let open Libui_ng.Bindings in
  let file_menu = Menu.ui_new_menu ~name:"File" |> value_exn in
  let _quit_item = Menu.ui_menu_append_quit_item file_menu |> value_exn in
  let edit_menu = Menu.ui_new_menu ~name:"Edit" |> value_exn in
  let enabled_item =
    Menu.ui_menu_append_check_item edit_menu "Controls enabled" |> value_exn
  in
  let help_menu = Menu.ui_new_menu ~name:"Help" |> value_exn in
  let about_item = Menu.ui_menu_append_about_item help_menu |> value_exn in
  ui_init ~size:0n |> Or_null.iter ~f:failwith;
  let window =
    Window.ui_new_window
      ~title:"libui_ng bindings smoke test"
      ~width:760
      ~height:560
      ~has_menubar:true
    |> value_exn
  in
  Window.ui_window_set_margined window true;
  Window.ui_window_on_closing window (fun () ->
    ui_quit ();
    true);
  Menu.ui_menu_item_set_checked enabled_item true;
  Menu.ui_menu_item_on_clicked about_item (fun () ->
    ui_msg_box
      window
      ~title:"libui_ng"
      ~description:"This window exercises a broad set of OCaml bindings.");
  let root = Box.ui_new_vertical_box () |> value_exn in
  Box.ui_box_set_padded root true;
  Window.ui_window_set_child window root;
  let title = Label.ui_new_label ~text:(Window.ui_window_title window) |> value_exn in
  Box.ui_box_append root title false;
  let tabs = Tab.ui_new_tab () |> value_exn in
  Box.ui_box_append root tabs true;
  let form_page = Box.ui_new_vertical_box () |> value_exn in
  Box.ui_box_set_padded form_page true;
  let form = Form.ui_new_form () |> value_exn in
  Form.ui_form_set_padded form true;
  Box.ui_box_append form_page form true;
  let name = Entry.ui_new_entry () |> value_exn in
  Entry.ui_entry_set_text name "Ada Lovelace";
  let password = Entry.ui_new_password_entry () |> value_exn in
  Entry.ui_entry_set_text password "not-secret";
  let search = Entry.ui_new_search_entry () |> value_exn in
  Entry.ui_entry_set_text search "bindings";
  let notes = Multiline_entry.ui_new_multiline_entry () |> value_exn in
  Multiline_entry.ui_multiline_entry_set_text
    notes
    "Edit fields, flip toggles, move sliders.";
  let readonly_notes =
    Multiline_entry.ui_new_non_wrapping_multiline_entry () |> value_exn
  in
  Multiline_entry.ui_multiline_entry_set_text readonly_notes "Readonly non-wrapping text";
  Multiline_entry.ui_multiline_entry_set_read_only readonly_notes true;
  Form.ui_form_append form "Name" name false;
  Form.ui_form_append form "Password" password false;
  Form.ui_form_append form "Search" search false;
  Form.ui_form_append form "Notes" notes true;
  Form.ui_form_append form "Readonly" readonly_notes true;
  let controls_page = Box.ui_new_vertical_box () |> value_exn in
  Box.ui_box_set_padded controls_page true;
  let group = Group.ui_new_group ~title:"Controls" |> value_exn in
  Group.ui_group_set_margined group true;
  Box.ui_box_append controls_page group true;
  let grid = Grid.ui_new_grid () |> value_exn in
  Grid.ui_grid_set_padded grid true;
  Group.ui_group_set_child group grid;
  let checkbox = Checkbox.ui_new_checkbox ~text:"Enable inputs" |> value_exn in
  Checkbox.ui_checkbox_set_checked checkbox true;
  let spinbox = Spinbox.ui_new_spinbox ~min:0 ~max:100 |> value_exn in
  Spinbox.ui_spinbox_set_value spinbox 30;
  let slider = Slider.ui_new_slider ~min:0 ~max:100 |> value_exn in
  Slider.ui_slider_set_value slider 30;
  Slider.ui_slider_set_has_tool_tip slider true;
  let progress = Progress_bar.ui_new_progress_bar () |> value_exn in
  Progress_bar.ui_progress_bar_set_value progress 30;
  let color = Color_button.ui_new_color_button () |> value_exn in
  Color_button.ui_color_button_set_color color 0.2 0.45 0.8 1.0;
  let font = Font_button.ui_new_font_button () |> value_exn in
  let action = Button.ui_new_button ~text:"Apply title" |> value_exn in
  let separator = Separator.ui_new_horizontal_separator () |> value_exn in
  Grid.ui_grid_append grid checkbox (0, 0, 2, 1, true, 0, false, 0);
  Grid.ui_grid_append grid spinbox (0, 1, 1, 1, true, 0, false, 0);
  Grid.ui_grid_append grid slider (1, 1, 1, 1, true, 0, false, 0);
  Grid.ui_grid_append grid progress (0, 2, 2, 1, true, 0, false, 0);
  Grid.ui_grid_append grid color (0, 3, 1, 1, true, 0, false, 0);
  Grid.ui_grid_append grid font (1, 3, 1, 1, true, 0, false, 0);
  Grid.ui_grid_append grid separator (0, 4, 2, 1, true, 0, false, 0);
  Grid.ui_grid_append grid action (0, 5, 2, 1, true, 0, false, 0);
  let choices_page = Box.ui_new_vertical_box () |> value_exn in
  Box.ui_box_set_padded choices_page true;
  let combo = Combobox.ui_new_combobox () |> value_exn in
  List.iter [ "One"; "Two"; "Three" ] ~f:(Combobox.ui_combobox_append combo);
  Combobox.ui_combobox_set_selected combo 1;
  let editable_combo = Editable_combobox.ui_new_editable_combobox () |> value_exn in
  List.iter
    [ "Alpha"; "Beta"; "Gamma" ]
    ~f:(Editable_combobox.ui_editable_combobox_append editable_combo);
  Editable_combobox.ui_editable_combobox_set_text editable_combo "Custom";
  let radios = Radio_buttons.ui_new_radio_buttons () |> value_exn in
  List.iter
    [ "Left"; "Center"; "Right" ]
    ~f:(Radio_buttons.ui_radio_buttons_append radios);
  Radio_buttons.ui_radio_buttons_set_selected radios 1;
  let date_time = Date_time_picker.ui_new_date_time_picker () |> value_exn in
  let today = Date_time_picker.ui_new_date_picker () |> value_exn in
  let now = Date_time_picker.ui_new_time_picker () |> value_exn in
  Box.ui_box_append choices_page combo false;
  Box.ui_box_append choices_page editable_combo false;
  Box.ui_box_append choices_page radios false;
  Box.ui_box_append choices_page date_time false;
  Box.ui_box_append choices_page today false;
  Box.ui_box_append choices_page now false;
  Tab.ui_tab_append tabs "Form" form_page;
  Tab.ui_tab_append tabs "Controls" controls_page;
  Tab.ui_tab_append tabs "Choices" choices_page;
  Tab.ui_tab_set_margined tabs 0 true;
  Tab.ui_tab_set_margined tabs 1 true;
  Tab.ui_tab_set_margined tabs 2 true;
  let sync_amount amount =
    Spinbox.ui_spinbox_set_value spinbox amount;
    Slider.ui_slider_set_value slider amount;
    Progress_bar.ui_progress_bar_set_value progress amount
  in
  Entry.ui_entry_on_changed name (fun () ->
    Label.ui_label_set_text title (Entry.ui_entry_text name));
  Checkbox.ui_checkbox_on_toggled checkbox (fun () ->
    let enabled = Checkbox.ui_checkbox_checked checkbox in
    Menu.ui_menu_item_set_checked enabled_item enabled;
    if enabled
    then (
      Control.ui_control_enable name;
      Control.ui_control_enable search;
      Control.ui_control_enable slider)
    else (
      Control.ui_control_disable name;
      Control.ui_control_disable search;
      Control.ui_control_disable slider));
  Spinbox.ui_spinbox_on_changed spinbox (fun () ->
    sync_amount (Spinbox.ui_spinbox_value spinbox));
  Slider.ui_slider_on_changed slider (fun () ->
    sync_amount (Slider.ui_slider_value slider));
  Slider.ui_slider_on_released slider (fun () ->
    Multiline_entry.ui_multiline_entry_append notes "\nSlider released.");
  Combobox.ui_combobox_on_selected combo (fun () ->
    let selected = Combobox.ui_combobox_selected combo in
    Multiline_entry.ui_multiline_entry_append
      notes
      [%string "\nCombo selected: %{selected#Int}"]);
  Editable_combobox.ui_editable_combobox_on_changed editable_combo (fun () ->
    Multiline_entry.ui_multiline_entry_append
      notes
      [%string
        "\nEditable combo: %{Editable_combobox.ui_editable_combobox_text editable_combo}"]);
  Radio_buttons.ui_radio_buttons_on_selected radios (fun () ->
    let selected = Radio_buttons.ui_radio_buttons_selected radios in
    Window.ui_window_set_title window [%string "Radio selection %{selected#Int}"]);
  Date_time_picker.ui_date_time_picker_on_changed date_time (fun () ->
    let _sec, min, hour, mday, mon, year, _wday, _yday, _isdst =
      Date_time_picker.ui_date_time_picker_time date_time
    in
    Label.ui_label_set_text
      title
      [%string "%{year + 1900#Int}-%{mon + 1#Int}-%{mday#Int} %{hour#Int}:%{min#Int}"]);
  Font_button.ui_font_button_on_changed font (fun () ->
    let family, size, _weight, _italic, _stretch = Font_button.ui_font_button_font font in
    Multiline_entry.ui_multiline_entry_append
      notes
      [%string "\nFont: %{family} %{size#Float}"]);
  Color_button.ui_color_button_on_changed color (fun () ->
    let r, g, b, a = Color_button.ui_color_button_color color in
    Multiline_entry.ui_multiline_entry_append
      notes
      [%string "\nColor: %{r#Float}, %{g#Float}, %{b#Float}, %{a#Float}"]);
  Button.ui_button_on_clicked action (fun () ->
    Window.ui_window_set_title window (Entry.ui_entry_text name);
    ignore (Window.ui_window_position window : int * int);
    ignore (Window.ui_window_content_size window : int * int));
  Tab.ui_tab_on_selected tabs (fun () ->
    Window.ui_window_set_title window [%string "Tab %{Tab.ui_tab_selected tabs#Int}"]);
  ui_queue_main (fun () ->
    Multiline_entry.ui_multiline_entry_append notes "\nQueued callback ran.");
  ui_timer ~milliseconds:1000 (fun () ->
    Progress_bar.ui_progress_bar_set_value progress 60;
    false);
  Control.ui_control_show window;
  ui_main ()
;;
